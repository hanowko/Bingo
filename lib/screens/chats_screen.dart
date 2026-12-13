import 'dart:async';

import 'package:flutter/material.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

import '../core/utils/animated_tap.dart';
import '../core/utils/main_tab_navigation.dart';
import '../core/utils/responsive.dart';
import '../l10n/app_localizations.dart';
import '../services/api_service.dart';
import '../services/chat_api_service.dart';
import '../widgets/bingo_background_pattern.dart';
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
  IO.Socket? _socket;

  int _currentUserId = 0;
  String _currentUserName = '';

  bool _loading = true;
  bool _socketConnected = false;

  String? _error;

  AppLocalizations get _l10n => AppLocalizations.of(context);

  String _t(String key) => _l10n.text(key);

  bool get _isDark =>
      Theme.of(context).brightness == Brightness.dark;

  Color get _background => _isDark
      ? const Color(0xFF050505)
      : const Color(0xFFF8F8FC);

  Color get _surface => _isDark
      ? const Color(0xFF202024)
      : const Color(0xFFEFEFF3);

  Color get _primaryText => _isDark
      ? const Color(0xFFF5F5F7)
      : const Color(0xFF202027);

  Color get _secondaryText => _isDark
      ? const Color(0xFF96969E)
      : const Color(0xFF777780);

  Color get _divider => _isDark
      ? const Color(0xFF29292E)
      : const Color(0xFFE5E5EA);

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
    _socket?.off('disconnect', _handleSocketDisconnect);

    _socket?.disconnect();
    _socket?.dispose();

    super.dispose();
  }

  Future<void> _loadConversations() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final current = await ApiService.getCurrentUser();
      final user = current['user'];

      if (user is! Map) {
        throw const ApiException('INVALID_SERVER_RESPONSE');
      }

      final userId = _intValue(user['id']);

      if (userId <= 0) {
        throw const ApiException('INVALID_SERVER_RESPONSE');
      }

      final username = (
        user['displayName'] ??
        user['username'] ??
        ''
      ).toString();

      final conversations =
          await ChatApiService.getConversations();

      if (!mounted) return;

      setState(() {
        _currentUserId = userId;
        _currentUserName = username;
        _conversations = conversations;
        _loading = false;
      });

      _joinAllConversations();
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = _errorText(error);
      });
    }
  }

  Future<void> _connectSocket() async {
    try {
      final socket = await ChatApiService.createSocket();

      if (!mounted) {
        socket.dispose();
        return;
      }

      _socket = socket;

      socket.onConnect(_handleSocketConnect);
      socket.onDisconnect(_handleSocketDisconnect);
      socket.on('message:new', _handleSocketMessage);

      socket.onConnectError((error) {
        if (!mounted) return;

        setState(() {
          _socketConnected = false;
        });
      });

      socket.connect();
    } catch (_) {
      // REST продолжит работать, даже если Socket.IO недоступен.
      if (mounted) {
        setState(() {
          _socketConnected = false;
        });
      }
    }
  }

  void _handleSocketConnect(dynamic _) {
    if (!mounted) return;

    setState(() {
      _socketConnected = true;
    });

    _joinAllConversations();
  }

  void _handleSocketDisconnect(dynamic _) {
    if (!mounted) return;

    setState(() {
      _socketConnected = false;
    });
  }

  void _joinAllConversations() {
    final socket = _socket;

    if (socket == null || !socket.connected) return;

    for (final conversation in _conversations) {
      socket.emit('conversation:join', {
        'conversationId': conversation.id,
      });
    }
  }

  void _handleSocketMessage(dynamic data) {
    if (data is! Map) return;

    try {
      final message = ChatMessage.fromJson(
        Map<String, dynamic>.from(data),
      );

      if (!mounted || message.id <= 0) return;

      final index = _conversations.indexWhere(
        (conversation) =>
            conversation.id == message.conversationId,
      );

      if (index < 0) {
        unawaited(_loadConversations());
        return;
      }

      final old = _conversations[index];

      final updated = ChatConversation(
        id: old.id,
        peerUserId: old.peerUserId,
        peerUsername: old.peerUsername,
        peerDisplayName: old.peerDisplayName,
        lastMessage: message.body,
        lastMessageAt: message.createdAt,
        createdAt: old.createdAt,
      );

      setState(() {
        _conversations =
            List<ChatConversation>.from(_conversations)
              ..removeAt(index)
              ..insert(0, updated);
      });
    } catch (_) {
      // Следующее обновление через REST восстановит список.
    }
  }

  List<ChatConversation> get _visibleConversations {
    final query = _searchController.text.trim().toLowerCase();

    if (query.isEmpty) return _conversations;

    return _conversations.where((conversation) {
      return conversation.peerDisplayName
              .toLowerCase()
              .contains(query) ||
          conversation.peerUsername
              .toLowerCase()
              .contains(query) ||
          conversation.lastMessage
              .toLowerCase()
              .contains(query);
    }).toList();
  }

  Future<void> _createConversation() async {
    final selectedUser = await showModalBottomSheet<ChatUser>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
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
      final conversationId =
          await ChatApiService.createConversation(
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
          lastMessage: '',
          lastMessageAt: null,
          createdAt: DateTime.now(),
        ),
      );

      await _openConversation(conversation);
    } catch (error) {
      _showNotice(_errorText(error));
    }
  }

  Future<void> _openConversation(
    ChatConversation conversation,
  ) async {
    final socket = _socket;

    if (socket != null && socket.connected) {
      socket.emit('conversation:join', {
        'conversationId': conversation.id,
      });
    }

    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => _ChatConversationScreen(
          conversation: conversation,
          currentUserId: _currentUserId,
          socket: socket,
        ),
      ),
    );

    if (mounted) {
      unawaited(_loadConversations());
    }
  }

  String _errorText(Object error) {
    if (error is ApiException) {
      return ApiService.errorMessage(
        error,
        english: _l10n.locale.languageCode == 'en',
      );
    }

    return error.toString();
  }

  void _showNotice(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  // ============================================================
  // MAIN TAB NAVIGATION
  // ============================================================

  void _openProfile() {
    unawaited(
      MainTabNavigation.switchTo(
        context,
        ProfileScreen(
          profile: ProfileData(
            nickname: _currentUserName,
          ),
        ),
      ),
    );
  }

  void _openCommunities() {
    unawaited(
      MainTabNavigation.switchTo(
        context,
        const CommunitiesScreen(),
      ),
    );
  }

  void _openHome() {
    MainTabNavigation.goHome(context);
  }

  // ============================================================
  // MAIN BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final responsive = Responsive(context);
    final conversations = _visibleConversations;

    return Scaffold(
      backgroundColor: _background,
      body: Stack(
        children: [
          Positioned.fill(
            child: BingoBackgroundPattern(
              isDark: _isDark,
            ),
          ),
          Column(
            children: [
              Container(
                color: _isDark
                    ? const Color(0xFF0D0D10)
                    : Colors.white,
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
                              onPressed: _createConversation,
                              icon: Icon(
                                Icons.edit_rounded,
                                color: _primaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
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
                            contentPadding:
                                const EdgeInsets.symmetric(
                              vertical: 10,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(
                        child: CircularProgressIndicator(),
                      )
                    : _error != null
                        ? _buildErrorState()
                        : conversations.isEmpty
                            ? _buildEmptyState()
                            : RefreshIndicator(
                                onRefresh: _loadConversations,
                                child: ListView.separated(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  padding: EdgeInsets.fromLTRB(
                                    responsive.s(12),
                                    responsive.s(8),
                                    responsive.s(12),
                                    responsive.s(18),
                                  ),
                                  itemCount: conversations.length,
                                  separatorBuilder: (_, __) =>
                                      Divider(
                                    height: 1,
                                    indent: responsive.s(76),
                                    color: _divider,
                                  ),
                                  itemBuilder: (context, index) {
                                    final conversation =
                                        conversations[index];

                                    return _buildConversationTile(
                                      conversation,
                                    );
                                  },
                                ),
                              ),
              ),
              Container(
                color: _background,
                child: SafeArea(
                  top: false,
                  child: _buildBottomNavigation(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // BOTTOM NAVIGATION
  // ============================================================

  Widget _buildBottomNavigation() {
    final responsive = Responsive(context);

    return Container(
      decoration: BoxDecoration(
        color: _background.withValues(alpha: 0.97),
        border: Border(
          top: BorderSide(
            color: _divider,
            width: 0.7,
          ),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        responsive.s(8),
        responsive.s(7),
        responsive.s(8),
        responsive.s(7),
      ),
      child: Row(
        children: [
          _navItem(
            Icons.home_rounded,
            _t('feedTabFeed'),
            false,
            _openHome,
          ),
          _navItem(
            Icons.groups_rounded,
            _t('feedTabCommunities'),
            false,
            _openCommunities,
          ),
          _navItem(
            Icons.chat_bubble_rounded,
            _t('feedTabChats'),
            true,
            () {},
          ),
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
          padding: EdgeInsets.symmetric(
            vertical: responsive.s(3),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: responsive.s(23),
                color: selected
                    ? _primaryText
                    : _secondaryText,
              ),
              SizedBox(height: responsive.s(4)),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: responsive.s(9.5),
                  fontWeight: selected
                      ? FontWeight.w700
                      : FontWeight.w500,
                  color: selected
                      ? _primaryText
                      : _secondaryText,
                ),
              ),
              SizedBox(height: responsive.s(3)),
              AnimatedContainer(
                duration: const Duration(
                  milliseconds: 180,
                ),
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

  Widget _buildConversationTile(
    ChatConversation conversation,
  ) {
    final responsive = Responsive(context);

    final name = conversation.peerDisplayName.trim().isEmpty
        ? 'Диалог #${conversation.id}'
        : conversation.peerDisplayName;

    final initials = name.trim().isEmpty
        ? '?'
        : String.fromCharCode(name.trim().runes.first)
            .toUpperCase();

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
            Container(
              width: responsive.s(54),
              height: responsive.s(54),
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFF536477),
              ),
              alignment: Alignment.center,
              child: Text(
                initials,
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: responsive.s(20),
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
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
            Text(
              _formatTime(
                conversation.lastMessageAt ??
                    conversation.createdAt,
              ),
              style: TextStyle(
                fontFamily: 'Montserrat',
                color: _secondaryText,
                fontSize: responsive.s(9),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 44,
              color: _secondaryText,
            ),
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
              style: TextStyle(
                color: _secondaryText,
                fontSize: 11,
              ),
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
              onPressed: _createConversation,
              icon: const Icon(Icons.edit_rounded),
              label: Text(_t('chatsNewChat')),
            ),
          ],
        ),
      ),
    );
  }
}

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
  State<_UserSearchSheet> createState() =>
      _UserSearchSheetState();
}

class _UserSearchSheetState extends State<_UserSearchSheet> {
  late final TextEditingController _controller;

  List<ChatUser> _users = [];

  bool _loading = false;
  bool _hasSearched = false;

  String? _error;

  Color get _primaryText => widget.isDark
      ? Colors.white
      : const Color(0xFF202027);

  Color get _secondaryText => widget.isDark
      ? const Color(0xFF96969E)
      : const Color(0xFF777780);

  Color get _surface => widget.isDark
      ? const Color(0xFF202024)
      : const Color(0xFFEFEFF3);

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

    if (query.isEmpty) return;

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

    return Container(
      height: MediaQuery.sizeOf(context).height * 0.78,
      decoration: BoxDecoration(
        color: widget.isDark
            ? const Color(0xFF19191D)
            : Colors.white,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(24),
        ),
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
                      style: TextStyle(
                        color: _primaryText,
                        fontSize: 13,
                      ),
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
                    ? const Center(
                        child: CircularProgressIndicator(),
                      )
                    : _error != null
                        ? Center(
                            child: Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: _secondaryText,
                              ),
                            ),
                          )
                        : _users.isEmpty
                            ? Center(
                                child: Text(
                                  _hasSearched
                                      ? widget.noResultsText
                                      : widget.emptyText,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: _secondaryText,
                                  ),
                                ),
                              )
                            : ListView.separated(
                                itemCount: _users.length,
                                separatorBuilder: (_, __) =>
                                    const Divider(height: 1),
                                itemBuilder: (context, index) {
                                  final user = _users[index];

                                  final initial =
                                      user.displayName.isEmpty
                                          ? '?'
                                          : String.fromCharCode(
                                              user.displayName
                                                  .runes.first,
                                            ).toUpperCase();

                                  return ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: CircleAvatar(
                                      backgroundColor:
                                          const Color(0xFF536477),
                                      child: Text(
                                        initial,
                                        style: const TextStyle(
                                          color: Colors.white,
                                        ),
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

class _ChatConversationScreen extends StatefulWidget {
  final ChatConversation conversation;
  final int currentUserId;
  final IO.Socket? socket;

  const _ChatConversationScreen({
    required this.conversation,
    required this.currentUserId,
    required this.socket,
  });

  @override
  State<_ChatConversationScreen> createState() =>
      _ChatConversationScreenState();
}

class _ChatConversationScreenState
    extends State<_ChatConversationScreen> {
  late final TextEditingController _messageController;
  late final ScrollController _scrollController;

  late final void Function(dynamic) _connectListener;
  late final void Function(dynamic) _messageListener;

  List<ChatMessage> _messages = [];

  bool _loading = true;
  bool _sending = false;

  String? _error;

  AppLocalizations get _l10n =>
      AppLocalizations.of(context);

  String _t(String key) => _l10n.text(key);

  bool get _isDark =>
      Theme.of(context).brightness == Brightness.dark;

  Color get _background => _isDark
      ? const Color(0xFF050505)
      : const Color(0xFFF8F8FC);

  Color get _surface => _isDark
      ? const Color(0xFF202024)
      : Colors.white;

  Color get _primaryText => _isDark
      ? const Color(0xFFF5F5F7)
      : const Color(0xFF202027);

  Color get _secondaryText => _isDark
      ? const Color(0xFF96969E)
      : const Color(0xFF777780);

  String _errorText(Object error) {
    if (error is ApiException) {
      return ApiService.errorMessage(
        error,
        english: _l10n.locale.languageCode == 'en',
      );
    }

    return error.toString();
  }

  String get _title =>
      widget.conversation.peerDisplayName.isEmpty
          ? 'Диалог #${widget.conversation.id}'
          : widget.conversation.peerDisplayName;

  @override
  void initState() {
    super.initState();

    _messageController = TextEditingController();
    _scrollController = ScrollController();

    _connectListener = (_) => _joinConversation();
    _messageListener = _handleSocketMessage;

    widget.socket?.onConnect(_connectListener);
    widget.socket?.on('message:new', _messageListener);

    _joinConversation();
    unawaited(_loadMessages());
  }

  @override
  void dispose() {
    widget.socket?.off('connect', _connectListener);
    widget.socket?.off('message:new', _messageListener);

    _messageController.dispose();
    _scrollController.dispose();

    super.dispose();
  }

  void _joinConversation() {
    final socket = widget.socket;

    if (socket == null || !socket.connected) return;

    socket.emit('conversation:join', {
      'conversationId': widget.conversation.id,
    });
  }

  Future<void> _loadMessages() async {
    try {
      final loaded = await ChatApiService.getMessages(
        widget.conversation.id,
      );

      if (!mounted) return;

      final byId = <int, ChatMessage>{
        for (final message in _messages)
          message.id: message,
        for (final message in loaded)
          message.id: message,
      };

      final merged = byId.values.toList()
        ..sort((a, b) => a.id.compareTo(b.id));

      setState(() {
        _messages = merged;
        _loading = false;
        _error = null;
      });

      _scrollToBottom();
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = _errorText(error);
      });
    }
  }

  void _handleSocketMessage(dynamic data) {
    if (data is! Map) return;

    try {
      final message = ChatMessage.fromJson(
        Map<String, dynamic>.from(data),
      );

      if (message.conversationId !=
              widget.conversation.id ||
          message.id <= 0) {
        return;
      }

      _insertMessage(message);
    } catch (_) {
      // Игнорируем некорректное realtime-сообщение.
    }
  }

  void _insertMessage(ChatMessage message) {
    if (!mounted ||
        _messages.any((item) => item.id == message.id)) {
      return;
    }

    setState(() {
      _messages = [..._messages, message]
        ..sort((a, b) => a.id.compareTo(b.id));
    });

    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;

      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();

    if (text.isEmpty || _sending) return;

    if (text.length > 5000) {
      _showNotice(_t('chatsMessageTooLong'));
      return;
    }

    setState(() {
      _sending = true;
    });

    try {
      final message = await ChatApiService.sendMessage(
        widget.conversation.id,
        text,
      );

      _messageController.clear();
      _insertMessage(message);
    } catch (error) {
      _showNotice(_errorText(error));
    } finally {
      if (mounted) {
        setState(() {
          _sending = false;
        });
      }
    }
  }

  void _showNotice(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final responsive = Responsive(context);

    return Scaffold(
      backgroundColor: _background,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: _isDark
            ? const Color(0xFF0D0D10)
            : Colors.white,
        foregroundColor: _primaryText,
        elevation: 0,
        titleSpacing: 0,
        title: Text(
          _title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontSize: responsive.s(15),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(),
                  )
                : _error != null && _messages.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _error!,
                              style: TextStyle(
                                color: _secondaryText,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 10),
                            TextButton(
                              onPressed: _loadMessages,
                              child: Text(_t('chatsRetry')),
                            ),
                          ],
                        ),
                      )
                    : _messages.isEmpty
                        ? Center(
                            child: Text(
                              _t('chatsStartConversation'),
                              style: TextStyle(
                                color: _secondaryText,
                              ),
                            ),
                          )
                        : ListView.builder(
                            controller: _scrollController,
                            physics:
                                const BouncingScrollPhysics(),
                            padding: EdgeInsets.all(
                              responsive.s(13),
                            ),
                            itemCount: _messages.length,
                            itemBuilder: (context, index) {
                              return _messageBubble(
                                _messages[index],
                              );
                            },
                          ),
          ),
          Container(
            color: _isDark
                ? const Color(0xFF0D0D10)
                : Colors.white,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  responsive.s(10),
                  responsive.s(8),
                  responsive.s(10),
                  responsive.s(8),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        minLines: 1,
                        maxLines: 5,
                        textCapitalization:
                            TextCapitalization.sentences,
                        style: TextStyle(
                          color: _primaryText,
                          fontSize: 13,
                        ),
                        decoration: InputDecoration(
                          hintText: _t('chatsMessageHint'),
                          filled: true,
                          fillColor: _surface,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(25),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding:
                              const EdgeInsets.symmetric(
                            horizontal: 15,
                            vertical: 12,
                          ),
                        ),
                        onSubmitted: (_) => _sendMessage(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed:
                          _sending ? null : _sendMessage,
                      icon: _sending
                          ? const SizedBox(
                              width: 17,
                              height: 17,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.send_rounded),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _messageBubble(ChatMessage message) {
    final responsive = Responsive(context);
    final outgoing =
        message.senderId == widget.currentUserId;

    final bubbleColor = outgoing
        ? (_isDark
            ? const Color(0xFF34313F)
            : const Color(0xFFE5E3F0))
        : (_isDark
            ? const Color(0xFF202024)
            : Colors.white);

    return Align(
      alignment: outgoing
          ? Alignment.centerRight
          : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth:
              MediaQuery.sizeOf(context).width * 0.78,
        ),
        margin: EdgeInsets.only(
          bottom: responsive.s(8),
        ),
        padding: EdgeInsets.fromLTRB(
          responsive.s(12),
          responsive.s(9),
          responsive.s(12),
          responsive.s(6),
        ),
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(
              outgoing ? 16 : 4,
            ),
            bottomRight: Radius.circular(
              outgoing ? 4 : 16,
            ),
          ),
          border: Border.all(
            color: _isDark
                ? const Color(0xFF303036)
                : const Color(0xFFE7E7EC),
            width: 0.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              message.body,
              style: TextStyle(
                fontFamily: 'Montserrat',
                color: _primaryText,
                fontSize: responsive.s(12),
                height: 1.4,
              ),
            ),
            SizedBox(height: responsive.s(4)),
            Text(
              TimeOfDay.fromDateTime(
                message.createdAt,
              ).format(context),
              style: TextStyle(
                fontFamily: 'Montserrat',
                color: _secondaryText,
                fontSize: responsive.s(8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

int _intValue(dynamic value) {
  if (value is int) return value;

  return int.tryParse(
        value?.toString() ?? '',
      ) ??
      0;
}

String _formatTime(DateTime? value) {
  if (value == null) return '';

  final local = value.toLocal();
  final now = DateTime.now();

  final sameDay = local.year == now.year &&
      local.month == now.month &&
      local.day == now.day;

  if (sameDay) {
    final hour = local.hour.toString().padLeft(2, '0');
    final minute =
        local.minute.toString().padLeft(2, '0');

    return '$hour:$minute';
  }

  final day = local.day.toString().padLeft(2, '0');
  final month =
      local.month.toString().padLeft(2, '0');

  return '$day.$month';
}