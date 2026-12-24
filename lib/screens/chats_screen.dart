import '../services/mobile_reads.dart';
import '../widgets/bingo_states.dart';
import '../widgets/chat_list_tools.dart';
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
import 'communities_screen.dart';
import 'contacts_screen.dart';
import '../widgets/people_picker.dart';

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
  String _username = '';
  bool _opening = false;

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
    MobileReads.refresh.addListener(_loadConversations);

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
    MobileReads.refresh.removeListener(_loadConversations);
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
      final data = await ChatApiService.request(
        'GET',
        '/api/conversations',
        snapshot: 'chats',
        cached: (snapshot) {
          if (!mounted || stamp != _revision || _currentUserId != 0) return;
          final id = _intValue(snapshot['viewer']?['id']);
          if (id < 1) return;
          final items = ChatApiService.parseConversations(snapshot);
          if (items.isEmpty) return;
          final folders = ChatFolders(id);
          unawaited(
            folders
                .restore()
                .then((_) {
                  if (!mounted ||
                      stamp != _revision ||
                      !_loading ||
                      _currentUserId != 0) {
                    return;
                  }
                  setState(() {
                    _folders = folders;
                    _username = snapshot['viewer']['username'] ?? '';
                    _currentUserId = id;
                    _conversations = items;
                    _loading = false;
                  });
                })
                .catchError((Object _) {}),
          );
        },
      );
      if (!mounted || stamp != _revision) return;
      final items = ChatApiService.parseConversations(data);
      if (_currentUserId == 0) {
        final user =
            data['viewer'] ?? (await ApiService.getCurrentUser())['user'];
        if (!mounted || stamp != _revision) return;
        final id = _intValue(user['id']);
        if (id <= 0) throw const ApiException('INVALID_SERVER_RESPONSE');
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
        _username = (user['username'] ?? '').toString();
        _folders = folders;

        _conversations = ChatConversation.mergeSnapshot(_conversations, items);
      } else {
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
      if (socket.connected && !_loading) _refresh(null);
    } catch (_) {
      // REST продолжает работать без Socket.IO.
    }
  }

  void _handleSocketConnect(dynamic _) {
    if (!mounted || _loading) return;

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
  final _draftVersions = <int, int>{};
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
    await _toggle(choice, id);
  }

  Future<void> _toggle(ChatFlag choice, int id, {bool undo = false}) async {
    if (_savingFolder) return;
    _savingFolder = true;
    try {
      await _folders.toggle(choice, id);
      if (!mounted) return;
      setState(() {});
      if (!undo) {
        final active = _folders.has(choice, id);
        final label = switch (choice) {
          ChatFlag.archived =>
            active
                ? context.words('Чат в архиве', 'Chat archived')
                : context.words('Чат возвращён', 'Chat unarchived'),
          ChatFlag.pinned =>
            active
                ? context.words('Чат закреплён', 'Chat pinned')
                : context.words('Чат откреплён', 'Chat unpinned'),
          ChatFlag.favorite =>
            active
                ? context.words('Добавлено в избранное', 'Added to favorites')
                : context.words(
                    'Удалено из избранного',
                    'Removed from favorites',
                  ),
        };
        ScaffoldMessenger.of(context)
          ..removeCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(label),
              action: SnackBarAction(
                label: context.words('Отменить', 'Undo'),
                onPressed: () {
                  if (mounted && _folders.has(choice, id) == active) {
                    _toggle(choice, id, undo: true);
                  }
                },
              ),
            ),
          );
      }
    } catch (_) {
      if (mounted) {
        _showNotice(context.words('Не удалось сохранить', 'Could not save'));
      }
    } finally {
      _savingFolder = false;
    }
  }

  List<ChatUser> get _recent => [
    for (final chat in _conversations)
      if ((chat.peerUserId ?? 0) > 0 &&
          !_folders.has(ChatFlag.archived, chat.id))
        ChatUser(
          id: chat.peerUserId!,
          username: chat.peerUsername,
          displayName: chat.peerDisplayName,
          avatarUrl: chat.peerAvatarUrl,
        ),
  ].take(12).toList();

  Future<void> _contacts() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => ContactsScreen(
          me: _currentUserId,
          username: _username,
          recent: _recent,
          write: _write,
        ),
      ),
    );
    if (mounted) _refresh(null);
  }

  Future<void> _createConversation() async {
    final choice = await pickPerson(
      context,
      me: _currentUserId,
      recent: _recent,
    );
    if (!mounted || choice == null) return;
    if (choice is ChatUser) {
      await _write(choice);
    } else if (choice == ComposeChoice.contacts) {
      await _contacts();
    } else if (choice == ComposeChoice.group ||
        choice == ComposeChoice.channel) {
      final name = await createCommunity(
        context,
        channel: choice == ComposeChoice.channel,
      );
      if (mounted && name != null) {
        _showNotice(
          context.words(
            '«$name» теперь в разделе «Сообщества»',
            '“$name” is now in Communities',
          ),
        );
      }
    }
  }

  Future<void> _write(ChatUser selectedUser) async {
    if (!mounted || _opening) return;
    _opening = true;
    try {
      for (final chat in _conversations) {
        if (chat.peerUserId == selectedUser.id) {
          await _openConversation(chat);
          return;
        }
      }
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
    } finally {
      _opening = false;
    }
  }

  // Открытие отдельного окна переписки.
  Future<void> _openConversation(ChatConversation conversation) async {
    final socket = _socket;
    final route = MaterialPageRoute<void>(
      builder: (_) => ChatConversationScreen(
        conversation: conversation,
        currentUserId: _currentUserId,
        socket: socket,
      ),
    );
    await Navigator.of(context).push(route);
    await route.completed;
    if (!mounted) return;
    _refresh(null);
    setState(
      () => _draftVersions.update(
        conversation.id,
        (v) => v + 1,
        ifAbsent: () => 1,
      ),
    );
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
                              tooltip: context.words('Контакты', 'Contacts'),
                              onPressed: _currentUserId == 0 ? null : _contacts,
                              icon: const Icon(Icons.contacts_outlined),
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
                                              'Смахни вправо для закрепления, влево для архива. Удерживай чат для других действий. Папки хранятся на устройстве.',
                                              'Swipe right to pin or left to archive. Hold for more actions. Folders stay on this device.',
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
                        FolderStrip(
                          current: _folder,
                          label: folderName,
                          unread: _folders
                              .select(_conversations, ChatFolder.unread, '')
                              .length,
                          onChanged: (f) => setState(() => _folder = f),
                        ),
                    ],
                  ),
                ),
              ),

              // Список чатов.
              Expanded(
                child: _loading
                    ? const BingoSkeleton()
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
      if (!pinned) const SliverToBoxAdapter(child: SizedBox(height: 10)),
      if (pinned)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(19, 18, 19, 10),
            child: Row(
              children: [
                Icon(Icons.push_pin_rounded, color: c.primary, size: 17),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    context.words('Закреплённые', 'Pinned'),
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
                  ChatSwipe(
                    id: item.id,
                    pinned: pinned,
                    archived: _folders.has(ChatFlag.archived, item.id),
                    onChange: (flag) => _toggle(flag, item.id),
                    child: _buildConversationTile(item),
                  ),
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
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 11),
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

                    DraftPreview(
                      key: ValueKey((
                        _currentUserId,
                        conversation.id,
                        _draftVersions[conversation.id],
                      )),
                      user: _currentUserId,
                      chat: conversation.id,
                      fallback: Text(
                        conversation.lastMessage.isEmpty
                            ? _t('chatsStartConversation')
                            : conversation.lastMessage,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: conversation.unreadCount > 0
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: conversation.unreadCount > 0
                              ? _primaryText
                              : _secondaryText,
                        ),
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
    if (_searchController.text.trim().isNotEmpty) {
      return BingoEmpty(
        title: _t('chatsNoSearchResults'),
        action: context.words('Сбросить поиск', 'Clear search'),
        onPressed: () {
          FocusScope.of(context).unfocus();
          setState(_searchController.clear);
        },
      );
    }
    if (_folder == ChatFolder.inbox) {
      return BingoEmpty(
        title: _t('chatsEmptyTitle'),
        action: _t('chatsNewChat'),
        onPressed: _currentUserId == 0 ? null : _createConversation,
      );
    }
    return BingoEmpty(
      title: switch (_folder) {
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
    );
  }
}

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
