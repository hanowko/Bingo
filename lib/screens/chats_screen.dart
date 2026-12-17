import '../core/theme/app_colors.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../core/utils/animated_tap.dart';
import '../core/utils/main_tab_navigation.dart';
import '../core/utils/responsive.dart';
import '../l10n/app_localizations.dart';
import '../services/api_service.dart';
import '../services/chat_api_service.dart';
import '../widgets/bingo_background_pattern.dart';
import '../widgets/user_avatar.dart';

import 'chat_conversation_screen.dart';
import 'public_profile_screen.dart';
import 'communities_screen.dart';
import 'profile_screen.dart';

class ChatsScreen extends StatefulWidget {
  const ChatsScreen({super.key});

  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen> {
  late final TextEditingController _searchController;

  List<ChatConversation> _conversations = [];

  io.Socket? _socket;

  int _currentUserId = 0;

  String _currentUserName = '';

  bool _loading = true;

  String? _error;

  AppLocalizations get _l10n => AppLocalizations.of(context);

  String _t(String key) => _l10n.text(key);

  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  Color get _background =>
      _isDark ? AppColors.darkBackground : AppColors.lightBackground;

  Color get _surface => _isDark ? AppColors.darkField : AppColors.lightField;

  Color get _primaryText => _isDark ? AppColors.darkText : AppColors.lightText;

  Color get _secondaryText =>
      _isDark ? AppColors.darkSecondaryText : AppColors.lightSecondaryText;

  Color get _divider => _isDark ? AppColors.darkBorder : AppColors.lightBorder;

  @override
  void initState() {
    super.initState();

    _searchController = TextEditingController();

    unawaited(_loadConversations());
    unawaited(_connectSocket());
  }

  @override
  void dispose() {
    _searchController.dispose();

    _socket?.off('message:new', _handleSocketMessage);
    _socket?.off('connect', _handleSocketConnect);

    _socket?.off('message:read', _onRead);
    _socket?.off('conversation:new', _refresh);
    _refreshTimer?.cancel();
    super.dispose();
  }

  Timer? _refreshTimer;
  int _revision = 0;
  void _onRead(dynamic data) {
    if (mounted && data is Map && data['userId'] == _currentUserId) {
      _refresh(null);
    }
  }

  void _refresh(dynamic _) {
    _refreshTimer?.cancel();
    _refreshTimer = Timer(const Duration(milliseconds: 180), () {
      if (mounted) unawaited(_loadConversations());
    });
  }

  // Загружает пользователя и его диалоги.
  Future<void> _loadConversations() async {
    if (!mounted) return;
    final stamp = ++_revision;
    if (_conversations.isEmpty) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final chats = ChatApiService.getConversations();
      if (_currentUserId == 0) {
        final (current, items) = await (
          ApiService.getCurrentUser(),
          chats,
        ).wait;
        if (!mounted || stamp != _revision) return;
        final user = current['user'];
        _currentUserId = _intValue(user['id']);
        _currentUserName = user['displayName'] ?? user['username'];
        _conversations = ChatConversation.mergeSnapshot(_conversations, items);
      } else {
        final items = await chats;
        if (!mounted || stamp != _revision) return;
        _conversations = ChatConversation.mergeSnapshot(_conversations, items);
      }
      setState(() {
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted || stamp != _revision) return;
      setState(() {
        _loading = false;
        if (_conversations.isEmpty) _error = _errorText(error);
      });
      if (_conversations.isNotEmpty) _showNotice(_errorText(error));
    }
  }

  // Подключение Socket.IO.
  Future<void> _connectSocket() async {
    try {
      final socket = await ChatApiService.socket();

      if (!mounted) {
        return;
      }

      _socket = socket;

      socket.onConnect(_handleSocketConnect);

      socket.on('message:new', _handleSocketMessage);

      socket.on('message:read', _onRead);
      socket.on('conversation:new', _refresh);
      if (socket.connected) _refresh(null);
    } catch (_) {
      // REST продолжает работать без Socket.IO.
    }
  }

  void _handleSocketConnect(dynamic _) {
    if (!mounted) return;

    _refresh(null);
  }

  // Обработка новых сообщений.
  void _handleSocketMessage(dynamic data) {
    if (data is! Map) return;

    try {
      final message = ChatMessage.fromJson(Map<String, dynamic>.from(data));

      if (!mounted || message.id <= 0) return;

      final index = _conversations.indexWhere(
        (conversation) => conversation.id == message.conversationId,
      );

      if (index < 0) {
        _refresh(null);
        return;
      }

      final old = _conversations[index];
      final updated = old.withMessage(message, _currentUserId);
      if (identical(old, updated)) return;

      setState(() {
        _conversations = List<ChatConversation>.from(_conversations)
          ..removeAt(index)
          ..insert(0, updated);
      });
    } catch (_) {
      // REST восстановит данные при следующей загрузке.
    }
  }

  // Фильтрация списка.
  List<ChatConversation> get _visibleConversations {
    final query = _searchController.text.trim().toLowerCase();

    if (query.isEmpty) return _conversations;

    return _conversations.where((conversation) {
      return conversation.peerDisplayName.toLowerCase().contains(query) ||
          conversation.peerUsername.toLowerCase().contains(query) ||
          conversation.lastMessage.toLowerCase().contains(query);
    }).toList();
  }

  // Создание нового чата.
  Future<void> _createConversation() async {
    final selectedUser = await showModalBottomSheet<ChatUser>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.clear,
      builder: (context) => _UserSearchSheet(
        currentUserId: _currentUserId,
        isDark: _isDark,
        errorText: _errorText,
        title: _t('chatsNewChat'),
        searchHint: _t('chatsNewChatHint'),
        emptyText: _t('chatsSearchUsersPrompt'),
        noResultsText: _t('chatsSearchUsersEmpty'),
      ),
    );

    if (!mounted || selectedUser == null) return;

    try {
      final conversationId = await ChatApiService.createConversation(
        selectedUser.id,
      );

      await _loadConversations();

      if (!mounted) return;

      final conversation = _conversations.firstWhere(
        (item) => item.id == conversationId,
        orElse: () => ChatConversation(
          id: conversationId,
          peerUserId: selectedUser.id,
          peerUsername: selectedUser.username,
          peerDisplayName: selectedUser.displayName,
          peerAvatarUrl: selectedUser.avatarUrl,
          lastMessage: '',
          lastMessageAt: null,
          createdAt: DateTime.now(),
        ),
      );

      await _openConversation(conversation);
    } catch (error) {
      if (mounted) _showNotice(_errorText(error));
    }
  }

  // Открытие отдельного окна переписки.
  Future<void> _openConversation(ChatConversation conversation) async {
    final socket = _socket;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ChatConversationScreen(
          conversation: conversation,
          currentUserId: _currentUserId,
          socket: socket,
        ),
      ),
    );

    if (mounted) _refresh(null);
  }

  // Открытие чужого профиля.
  void _openPublicProfile(ChatConversation conversation) {
    final userId = conversation.peerUserId;

    if (userId == null || userId <= 0) return;

    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => PublicProfileScreen(
          userId: userId,
          fallbackName: conversation.peerDisplayName,
          fallbackUsername: conversation.peerUsername,
        ),
      ),
    );
  }

  String _errorText(Object error) {
    if (error is ApiException) {
      return ApiService.errorMessage(
        error,
        english: _l10n.locale.languageCode == 'en',
      );
    }

    return _t('commonUnexpectedError');
  }

  String _dialogFallbackName(int id) {
    return _t('chatsDialogFallback').replaceAll('{id}', id.toString());
  }

  void _showNotice(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  // Переход к своему профилю.
  void _openProfile() {
    unawaited(
      MainTabNavigation.switchTo(
        context,
        ProfileScreen(profile: ProfileData(nickname: _currentUserName)),
      ),
    );
  }

  void _openCommunities() {
    unawaited(MainTabNavigation.switchTo(context, const CommunitiesScreen()));
  }

  void _openHome() {
    MainTabNavigation.goHome(context);
  }

  // Основной экран.
  @override
  Widget build(BuildContext context) {
    final responsive = Responsive(context);

    final conversations = _visibleConversations;

    return Scaffold(
      backgroundColor: _background,

      body: Stack(
        children: [
          Positioned.fill(child: BingoBackgroundPattern(isDark: _isDark)),

          Column(
            children: [
              // Верхняя панель.
              Container(
                color: _isDark ? AppColors.darkBar : AppColors.lightSurface,
                child: SafeArea(
                  bottom: false,
                  child: Column(
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          responsive.s(18),
                          responsive.s(8),
                          responsive.s(13),
                          responsive.s(10),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _t('chatsTitle'),
                                style: TextStyle(
                                  fontFamily: 'Montserrat',
                                  color: _primaryText,
                                  fontSize: responsive.s(25),
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),

                            IconButton(
                              tooltip: _t('chatsNewChat'),
                              onPressed: _currentUserId == 0
                                  ? null
                                  : _createConversation,
                              icon: Icon(
                                Icons.edit_rounded,
                                color: _primaryText,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Поиск.
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          responsive.s(16),
                          0,
                          responsive.s(16),
                          responsive.s(13),
                        ),
                        child: TextField(
                          controller: _searchController,
                          onChanged: (_) => setState(() {}),
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            color: _primaryText,
                            fontSize: responsive.s(12),
                          ),
                          decoration: InputDecoration(
                            hintText: _t('chatsSearchHint'),
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              color: _secondaryText,
                            ),
                            suffixIcon: _searchController.text.isEmpty
                                ? null
                                : IconButton(
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() {});
                                    },
                                    icon: Icon(
                                      Icons.close_rounded,
                                      color: _secondaryText,
                                    ),
                                  ),
                            filled: true,
                            fillColor: _surface,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(25),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 10,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Список чатов.
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? _buildErrorState()
                    : conversations.isEmpty
                    ? RefreshIndicator(
                        onRefresh: _loadConversations,
                        child: CustomScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          slivers: [
                            SliverFillRemaining(
                              hasScrollBody: false,
                              child: _buildEmptyState(),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadConversations,
                        child: ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.fromLTRB(
                            responsive.s(12),
                            responsive.s(8),
                            responsive.s(12),
                            responsive.s(18),
                          ),
                          itemCount: conversations.length,
                          separatorBuilder: (_, _) => Divider(
                            height: 1,
                            indent: responsive.s(76),
                            color: _divider,
                          ),
                          itemBuilder: (context, index) {
                            return _buildConversationTile(conversations[index]);
                          },
                        ),
                      ),
              ),

              // Нижняя навигация.
              Container(
                color: _background,
                child: SafeArea(top: false, child: _buildBottomNavigation()),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Элемент списка чатов.
  Widget _buildConversationTile(ChatConversation conversation) {
    final responsive = Responsive(context);

    final name = conversation.peerDisplayName.trim().isEmpty
        ? _dialogFallbackName(conversation.id)
        : conversation.peerDisplayName;

    return AnimatedTap(
      onTap: () => _openConversation(conversation),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: responsive.s(5),
          vertical: responsive.s(10),
        ),
        child: Row(
          children: [
            GestureDetector(
              onTap: () => _openPublicProfile(conversation),
              child: UserAvatar(
                imageUrl: conversation.peerAvatarUrl,
                name: name,
                size: responsive.s(54),
              ),
            ),

            SizedBox(width: responsive.s(12)),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      color: _primaryText,
                      fontSize: responsive.s(13),
                      fontWeight: FontWeight.w700,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    conversation.lastMessage.isEmpty
                        ? _t('chatsStartConversation')
                        : conversation.lastMessage,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      color: _secondaryText,
                      fontSize: responsive.s(10.5),
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(width: responsive.s(8)),

            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _formatTime(
                    conversation.lastMessageAt ?? conversation.createdAt,
                  ),
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    color: _secondaryText,
                    fontSize: responsive.s(9),
                  ),
                ),
                if (conversation.unreadCount > 0) ...[
                  const SizedBox(height: 5),
                  Badge.count(
                    count: conversation.unreadCount,
                    maxCount: 99,
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    textColor: Theme.of(context).colorScheme.onPrimary,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Ошибка загрузки.
  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 44, color: _secondaryText),

            const SizedBox(height: 12),

            Text(
              _t('chatsLoadError'),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _primaryText,
                fontWeight: FontWeight.w700,
              ),
            ),

            const SizedBox(height: 6),

            Text(
              _error ?? '',
              textAlign: TextAlign.center,
              style: TextStyle(color: _secondaryText, fontSize: 11),
            ),

            const SizedBox(height: 14),

            FilledButton(
              onPressed: _loadConversations,
              child: Text(_t('chatsRetry')),
            ),
          ],
        ),
      ),
    );
  }

  // Пустой список.
  Widget _buildEmptyState() {
    final responsive = Responsive(context);

    return Center(
      child: Padding(
        padding: EdgeInsets.all(responsive.s(26)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.chat_bubble_outline_rounded,
              size: responsive.s(46),
              color: _secondaryText,
            ),

            SizedBox(height: responsive.s(13)),

            Text(
              _searchController.text.isEmpty
                  ? _t('chatsEmptyTitle')
                  : _t('chatsNoSearchResults'),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _primaryText,
                fontWeight: FontWeight.w700,
                fontSize: responsive.s(14),
              ),
            ),

            SizedBox(height: responsive.s(6)),

            Text(
              _t('chatsEmptyText'),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _secondaryText,
                fontSize: responsive.s(11),
              ),
            ),

            SizedBox(height: responsive.s(13)),

            FilledButton.icon(
              onPressed: _currentUserId == 0 ? null : _createConversation,
              icon: const Icon(Icons.edit_rounded),
              label: Text(_t('chatsNewChat')),
            ),
          ],
        ),
      ),
    );
  }

  // Нижняя навигация.
  Widget _buildBottomNavigation() {
    final responsive = Responsive(context);

    return Container(
      decoration: BoxDecoration(
        color: _background.withValues(alpha: 0.97),
        border: Border(top: BorderSide(color: _divider, width: 0.7)),
      ),
      padding: EdgeInsets.fromLTRB(
        responsive.s(8),
        responsive.s(7),
        responsive.s(8),
        responsive.s(7),
      ),
      child: Row(
        children: [
          _navItem(Icons.home_rounded, _t('feedTabFeed'), false, _openHome),

          _navItem(
            Icons.groups_rounded,
            _t('feedTabCommunities'),
            false,
            _openCommunities,
          ),

          _navItem(Icons.chat_bubble_rounded, _t('feedTabChats'), true, () {}),

          _navItem(
            Icons.person_outline_rounded,
            _t('feedTabProfile'),
            false,
            _openProfile,
          ),
        ],
      ),
    );
  }

  Widget _navItem(
    IconData icon,
    String label,
    bool selected,
    VoidCallback onTap,
  ) {
    final responsive = Responsive(context);

    return Expanded(
      child: AnimatedTap(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: responsive.s(3)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: responsive.s(23),
                color: selected ? _primaryText : _secondaryText,
              ),

              SizedBox(height: responsive.s(4)),

              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: responsive.s(11.5),
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? _primaryText : _secondaryText,
                ),
              ),

              SizedBox(height: responsive.s(3)),

              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: selected ? responsive.s(27) : 0,
                height: 2,
                decoration: BoxDecoration(
                  color: _primaryText,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// USER SEARCH SHEET
// ============================================================

class _UserSearchSheet extends StatefulWidget {
  final int currentUserId;
  final bool isDark;
  final String Function(Object error) errorText;
  final String title;
  final String searchHint;
  final String emptyText;
  final String noResultsText;

  const _UserSearchSheet({
    required this.currentUserId,
    required this.isDark,
    required this.errorText,
    required this.title,
    required this.searchHint,
    required this.emptyText,
    required this.noResultsText,
  });

  @override
  State<_UserSearchSheet> createState() => _UserSearchSheetState();
}

class _UserSearchSheetState extends State<_UserSearchSheet> {
  late final TextEditingController _controller;

  List<ChatUser> _users = [];

  bool _loading = false;
  bool _hasSearched = false;

  String? _error;

  Color get _primaryText =>
      widget.isDark ? AppColors.lightSurface : AppColors.lightText;

  Color get _secondaryText => widget.isDark
      ? AppColors.darkSecondaryText
      : AppColors.lightSecondaryText;

  Color get _surface =>
      widget.isDark ? AppColors.darkField : AppColors.lightField;

  @override
  void initState() {
    super.initState();

    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final query = _controller.text.trim();

    if (query.isEmpty || _loading) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final users = await ChatApiService.searchUsers(query);

      if (!mounted) return;

      setState(() {
        _users = users
            .where((user) => user.id != widget.currentUserId)
            .toList();

        _loading = false;
        _hasSearched = true;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = widget.errorText(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final responsive = Responsive(context);

    final media = MediaQuery.of(context);

    final availableHeight =
        (media.size.height - media.viewInsets.bottom - media.viewPadding.top)
            .clamp(0.0, media.size.height)
            .toDouble();

    return Container(
      height: availableHeight * 0.9,
      constraints: BoxConstraints(maxHeight: availableHeight * 0.92),
      decoration: BoxDecoration(
        color: widget.isDark ? AppColors.darkSurface : AppColors.lightSurface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            responsive.s(18),
            responsive.s(16),
            responsive.s(18),
            responsive.s(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _secondaryText.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),

              SizedBox(height: responsive.s(18)),

              Text(
                widget.title,
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  color: _primaryText,
                  fontSize: responsive.s(18),
                  fontWeight: FontWeight.w700,
                ),
              ),

              SizedBox(height: responsive.s(13)),

              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      autofocus: true,
                      onSubmitted: (_) => _search(),
                      style: TextStyle(color: _primaryText, fontSize: 13),
                      decoration: InputDecoration(
                        hintText: widget.searchHint,
                        filled: true,
                        fillColor: _surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 8),

                  IconButton.filled(
                    onPressed: _loading ? null : _search,
                    icon: const Icon(Icons.search_rounded),
                  ),
                ],
              ),

              SizedBox(height: responsive.s(12)),

              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? Center(
                        child: Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: _secondaryText),
                        ),
                      )
                    : _users.isEmpty
                    ? Center(
                        child: Text(
                          _hasSearched
                              ? widget.noResultsText
                              : widget.emptyText,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: _secondaryText),
                        ),
                      )
                    : ListView.separated(
                        itemCount: _users.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final user = _users[index];

                          return ListTile(
                            contentPadding: EdgeInsets.zero,

                            leading: GestureDetector(
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => PublicProfileScreen(
                                    userId: user.id,
                                    fallbackName: user.displayName,
                                    fallbackUsername: user.username,
                                  ),
                                ),
                              ),
                              child: UserAvatar(
                                imageUrl: user.avatarUrl,
                                name: user.displayName,
                                size: 45,
                              ),
                            ),

                            title: Text(
                              user.displayName,
                              style: TextStyle(
                                color: _primaryText,
                                fontWeight: FontWeight.w600,
                              ),
                            ),

                            subtitle: Text(
                              '@${user.username}',
                              style: TextStyle(
                                color: _secondaryText,
                                fontSize: 11,
                              ),
                            ),

                            onTap: () {
                              Navigator.of(context).pop(user);
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// HELPERS
// ============================================================

int _intValue(dynamic value) {
  if (value is int) return value;

  return int.tryParse(value?.toString() ?? '') ?? 0;
}

String _formatTime(DateTime? value) {
  if (value == null) return '';

  final local = value.toLocal();

  final now = DateTime.now();

  final sameDay =
      local.year == now.year &&
      local.month == now.month &&
      local.day == now.day;

  if (sameDay) {
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');

    return '$hour:$minute';
  }

  final day = local.day.toString().padLeft(2, '0');

  final month = local.month.toString().padLeft(2, '0');

  return '$day.$month';
}
