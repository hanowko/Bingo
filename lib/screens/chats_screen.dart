import '../services/chat_drafts.dart';
import '../services/chat_folders.dart';
import '../widgets/bingo_ui.dart';
import '../widgets/bingo_filters.dart';
import '../core/theme/app_colors.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../core/utils/animated_tap.dart';

import '../core/utils/responsive.dart';
import '../l10n/app_localizations.dart';
import '../services/api_service.dart';
import '../services/chat_api_service.dart';
import '../widgets/bingo_background_pattern.dart';
import '../widgets/user_avatar.dart';

import 'chat_conversation_screen.dart';
import 'public_profile_screen.dart';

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

  bool _loading = true;

  String? _error;

  AppLocalizations get _l10n => AppLocalizations.of(context);

  String _t(String key) => _l10n.text(key);

  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  Color get _background =>
      _isDark ? AppColors.darkBackground : AppColors.lightBackground;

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
        final id = _intValue(user['id']);
        final folders = ChatFolders(id);
        try {
          await folders.restore();
        } catch (_) {
          if (mounted) {
            bingoNotice(
              context,
              context.words(
                'Не удалось загрузить папки',
                'Could not load folders',
              ),
            );
          }
        }
        if (!mounted || stamp != _revision) return;
        _currentUserId = id;
        _folders = folders;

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

  ChatFolder _folder = ChatFolder.inbox;
  ChatFolders _folders = ChatFolders(0);
  final _draftIds = <int>{};
  bool _savingFolder = false;
  List<ChatConversation> get _visibleConversations =>
      _folders.select(_conversations, _folder, _searchController.text);
  String folderName(ChatFolder f) => switch (f) {
    ChatFolder.inbox => _t('bingoAll'),
    ChatFolder.unread => _t('bingoUnread'),
    ChatFolder.favorites => context.words('Избранное', 'Favorites'),
    ChatFolder.archive => context.words('Архив', 'Archive'),
  };
  Future<void> _options(ChatConversation chat) async {
    final id = chat.id;
    final choice = await showModalBottomSheet<ChatFlag>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: UserAvatar(
                  name: chat.peerDisplayName,
                  imageUrl: chat.peerAvatarUrl,
                ),
                title: Text(chat.peerDisplayName),
                subtitle: Text(
                  c.words('Только на этом устройстве', 'On this device only'),
                ),
              ),
              const SizedBox(height: 12),
              BingoCard(
                children: [
                  for (final f in ChatFlag.values)
                    Builder(
                      builder: (c) {
                        final on = _folders.has(f, id);
                        final (icon, label) = switch (f) {
                          ChatFlag.pinned => (
                            Icons.push_pin_outlined,
                            on
                                ? c.words('Открепить', 'Unpin')
                                : c.words('Закрепить', 'Pin'),
                          ),
                          ChatFlag.favorite => (
                            on ? Icons.star_rounded : Icons.star_border_rounded,
                            on
                                ? c.words(
                                    'Убрать из избранного',
                                    'Remove from favorites',
                                  )
                                : c.words('В избранное', 'Add to favorites'),
                          ),
                          ChatFlag.archived => (
                            on
                                ? Icons.unarchive_outlined
                                : Icons.archive_outlined,
                            on
                                ? c.words('Вернуть из архива', 'Unarchive')
                                : c.words('В архив', 'Archive'),
                          ),
                        };
                        return ListTile(
                          leading: Icon(icon),
                          title: Text(label),
                          onTap: () => Navigator.pop(c, f),
                        );
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || choice == null || _savingFolder) return;
    _savingFolder = true;
    try {
      await _folders.toggle(choice, id);
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) {
        _showNotice(context.words('Не удалось сохранить', 'Could not save'));
      }
    } finally {
      _savingFolder = false;
    }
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

    if (!mounted) return;
    _refresh(null);
    final draft = await ChatDrafts(_currentUserId, conversation.id).read();
    if (mounted) {
      setState(() {
        if (draft == null) {
          _draftIds.remove(conversation.id);
        } else {
          _draftIds.add(conversation.id);
        }
      });
    }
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
    bingoNotice(context, message);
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
                    crossAxisAlignment: CrossAxisAlignment.stretch,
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
                                _t('feedTabChats'),
                                style: TextStyle(
                                  fontFamily: 'Montserrat',
                                  color: _primaryText,
                                  fontSize: 25,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),

                            IconButton(
                              tooltip: context.words(
                                'Управление чатами',
                                'Manage chats',
                              ),
                              onPressed: () => showModalBottomSheet<void>(
                                context: context,
                                showDragHandle: true,
                                useSafeArea: true,
                                builder: (c) => SafeArea(
                                  child: SingleChildScrollView(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 20,
                                            vertical: 8,
                                          ),
                                          child: Text(
                                            c.words(
                                              'Удерживай чат, чтобы закрепить его или добавить в папку. Настройки сохраняются на этом устройстве.',
                                              'Hold a chat to pin it or move it to a folder. These settings are saved on this device.',
                                            ),
                                          ),
                                        ),
                                        for (final f in ChatFolder.values)
                                          ListTile(
                                            leading: Icon(
                                              [
                                                Icons.inbox_outlined,
                                                Icons.mark_chat_unread_outlined,
                                                Icons.star_border,
                                                Icons.archive_outlined,
                                              ][f.index],
                                            ),
                                            title: Text(folderName(f)),
                                            trailing: Text(
                                              _folders
                                                  .select(_conversations, f, '')
                                                  .length
                                                  .toString(),
                                            ),
                                            onTap: () {
                                              Navigator.pop(c);
                                              setState(() => _folder = f);
                                            },
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              icon: const Icon(Icons.folder_outlined),
                            ),
                            IconButton.filled(
                              tooltip: _t('chatsNewChat'),
                              onPressed: _currentUserId == 0
                                  ? null
                                  : _createConversation,
                              icon: Icon(Icons.edit_rounded),
                            ),
                          ],
                        ),
                      ),

                      // Поиск.
                      BingoSearch(
                        hint: _t('chatsSearchHint'),
                        controller: _searchController,
                        changed: () => setState(() {}),
                      ),
                      if (!_loading &&
                          _error == null &&
                          (MediaQuery.viewInsetsOf(context).bottom == 0 ||
                              MediaQuery.sizeOf(context).height -
                                      MediaQuery.viewInsetsOf(context).bottom >
                                  360))
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                          child: LayoutBuilder(
                            builder: (c, b) {
                              final compact =
                                  MediaQuery.textScalerOf(c).scale(13) > 14 ||
                                  b.maxWidth < 320;
                              final unread = _folders
                                  .select(_conversations, ChatFolder.unread, '')
                                  .length;
                              return Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  for (final f in ChatFolder.values)
                                    SizedBox(
                                      height: compact ? 46 : 40,
                                      width:
                                          (b.maxWidth - (compact ? 6 : 18)) /
                                          (compact ? 2 : 4),
                                      child: Tooltip(
                                        message: folderName(f),
                                        child: Material(
                                          color: _folder == f
                                              ? Theme.of(c).colorScheme.primary
                                              : Theme.of(c)
                                                    .colorScheme
                                                    .surfaceContainerHigh,
                                          clipBehavior: Clip.antiAlias,
                                          shape: const StadiumBorder(),
                                          child: InkWell(
                                            onTap: () =>
                                                setState(() => _folder = f),
                                            child: Semantics(
                                              selected: _folder == f,
                                              button: true,
                                              label: folderName(f),
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 6,
                                                      vertical: 6,
                                                    ),
                                                child: FittedBox(
                                                  fit: BoxFit.scaleDown,
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Text(
                                                        f == ChatFolder.unread
                                                            ? context.words(
                                                                'Новые',
                                                                'Unread',
                                                              )
                                                            : folderName(f),
                                                        style: TextStyle(
                                                          fontSize: 13,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: _folder == f
                                                              ? Theme.of(c)
                                                                    .colorScheme
                                                                    .onPrimary
                                                              : Theme.of(c)
                                                                    .colorScheme
                                                                    .onSurface,
                                                        ),
                                                      ),
                                                      if (f ==
                                                              ChatFolder
                                                                  .unread &&
                                                          unread > 0) ...[
                                                        const SizedBox(
                                                          width: 5,
                                                        ),
                                                        Badge.count(
                                                          count: unread,
                                                          backgroundColor:
                                                              _folder == f
                                                              ? Theme.of(c)
                                                                    .colorScheme
                                                                    .onPrimary
                                                              : Theme.of(c)
                                                                    .colorScheme
                                                                    .primary,
                                                          textColor:
                                                              _folder == f
                                                              ? Theme.of(c)
                                                                    .colorScheme
                                                                    .primary
                                                              : Theme.of(c)
                                                                    .colorScheme
                                                                    .onPrimary,
                                                        ),
                                                      ],
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              );
                            },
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
                        child: CustomScrollView(
                          key: PageStorageKey(_folder),
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          physics: const AlwaysScrollableScrollPhysics(),
                          slivers: [
                            for (final pinned in [true, false])
                              ..._section(conversations, pinned),
                            const SliverToBoxAdapter(
                              child: SizedBox(height: 18),
                            ),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _section(List<ChatConversation> rows, bool pinned) {
    final items = rows
        .where((chat) => _folders.has(ChatFlag.pinned, chat.id) == pinned)
        .toList();
    if (items.isEmpty) return [];
    final c = Theme.of(context).colorScheme;
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(19, 18, 19, 10),
          child: Row(
            children: [
              if (pinned) ...[
                Icon(Icons.push_pin_rounded, color: c.primary, size: 17),
                const SizedBox(width: 5),
              ],
              Expanded(
                child: Text(
                  pinned
                      ? context.words('Закреплённые', 'Pinned')
                      : _folder == ChatFolder.inbox
                      ? context.words('Диалоги', 'Conversations')
                      : folderName(_folder),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: c.onSurface,
                  ),
                ),
              ),
              Text(
                items.length.toString(),
                style: TextStyle(color: c.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        sliver: SliverList.builder(
          itemCount: items.length,
          itemBuilder: (context, index) {
            final item = items[index];
            return Container(
              key: ValueKey(item.id),
              decoration: BoxDecoration(
                color: c.surface.withValues(alpha: .955),
                borderRadius: BorderRadius.vertical(
                  top: index == 0 ? const Radius.circular(24) : Radius.zero,
                  bottom: index == items.length - 1
                      ? const Radius.circular(24)
                      : Radius.zero,
                ),
              ),
              child: Column(
                children: [
                  if (index > 0)
                    Divider(
                      height: 1,
                      indent: 78,
                      endIndent: 14,
                      color: _divider,
                    ),
                  _buildConversationTile(item),
                ],
              ),
            );
          },
        ),
      ),
    ];
  }

  Widget _buildConversationTile(ChatConversation conversation) {
    final responsive = Responsive(context);

    final name = conversation.peerDisplayName.trim().isEmpty
        ? _dialogFallbackName(conversation.id)
        : conversation.peerDisplayName;

    return GestureDetector(
      onLongPress: () => _options(conversation),
      child: AnimatedTap(
        onTap: () => _openConversation(conversation),
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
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
                    Row(
                      children: [
                        if (_folders.has(ChatFlag.favorite, conversation.id))
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: Icon(
                              Icons.star_rounded,
                              size: 17,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        Flexible(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Montserrat',
                              color: _primaryText,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 5),

                    Text(
                      _draftIds.contains(conversation.id)
                          ? context.words('Черновик', 'Draft')
                          : conversation.lastMessage.isEmpty
                          ? _t('chatsStartConversation')
                          : conversation.lastMessage,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        color:
                            _draftIds.contains(conversation.id) ||
                                conversation.unreadCount > 0
                            ? Theme.of(context).colorScheme.primary
                            : _secondaryText,
                        fontSize: 14,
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
                      fontSize: 12,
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
    if (_folder != ChatFolder.inbox) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              switch (_folder) {
                ChatFolder.archive => Icons.archive_outlined,
                ChatFolder.favorites => Icons.star_outline_rounded,
                _ => Icons.done_all_rounded,
              },
              size: 44,
              color: _secondaryText,
            ),
            const SizedBox(height: 12),
            Text(
              _searchController.text.trim().isNotEmpty
                  ? _t('chatsNoSearchResults')
                  : switch (_folder) {
                      ChatFolder.archive => context.words(
                        'В архиве пока пусто',
                        'Archive is empty',
                      ),
                      ChatFolder.favorites => context.words(
                        'Нет избранных чатов',
                        'No favorite chats yet',
                      ),
                      _ => _t('bingoCaught'),
                    },
              textAlign: TextAlign.center,
            ),
            if (_folder != ChatFolder.unread && _searchController.text.isEmpty)
              Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  context.words(
                    'Удерживай чат, чтобы переместить его сюда',
                    'Hold a chat to move it here',
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            TextButton(
              onPressed: () => setState(() {
                _searchController.clear();
                _folder = ChatFolder.inbox;
              }),
              child: Text(_t('bingoBackChats')),
            ),
          ],
        ),
      );
    }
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
