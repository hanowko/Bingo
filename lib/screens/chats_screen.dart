import 'package:flutter/material.dart';

import '../core/utils/animated_tap.dart';
import '../core/utils/responsive.dart';
import '../l10n/app_localizations.dart';
import '../widgets/bingo_background_pattern.dart';

class ChatsScreen extends StatefulWidget {
  const ChatsScreen({super.key});

  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen> {
  late final TextEditingController _searchController;

  late _ChatPreview _savedChat;
  late List<_ChatPreview> _chats;

  bool _initialized = false;

  AppLocalizations get _l10n =>
      AppLocalizations.of(context);

  String _t(String key) => _l10n.text(key);

  bool get _isDark =>
      Theme.of(context).brightness == Brightness.dark;

  Color get _background => _isDark
      ? const Color(0xFF050505)
      : const Color(0xFFF8F8FC);

  Color get _headerBackground => _isDark
      ? const Color(0xFF0D0D10)
      : Colors.white;

  Color get _surface => _isDark
      ? const Color(0xFF202024)
      : const Color(0xFFEFEFF3);

  Color get _primaryText => _isDark
      ? const Color(0xFFF5F5F7)
      : const Color(0xFF202027);

  Color get _secondaryText => _isDark
      ? const Color(0xFF92929A)
      : const Color(0xFF777780);

  Color get _divider => _isDark
      ? const Color(0xFF29292E)
      : const Color(0xFFE5E5EA);

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_initialized) return;
    _initialized = true;

    _savedChat = _ChatPreview(
      id: 'saved',
      localName: _t('chatsSavedMessages'),
      initial: '',
      avatarColor: const Color(0xFF526FE0),
      lastMessage: _t('chatsSavedPreview'),
      time: _t('chatsSavedTime'),
      unreadCount: 0,
      isSaved: true,
      hasPhotoPreview: true,
    );

    _chats = [
      _ChatPreview(
        id: 'mom',
        nameKey: 'chatsNameMom',
        initial: _initialOf(_t('chatsNameMom')),
        avatarColor: const Color(0xFF9B8974),
        lastMessage: _t('chatsPreviewMom'),
        time: _t('chatsTimeMom'),
        unreadCount: 0,
        isPinned: true,
        messages: [
          _ChatMessage(
            text: _t('chatsPreviewMom'),
            time: _t('chatsTimeMom'),
            isOutgoing: false,
          ),
        ],
      ),
      _ChatPreview(
        id: 'alina',
        nameKey: 'chatsNameAlina',
        initial: _initialOf(_t('chatsNameAlina')),
        avatarColor: const Color(0xFF536477),
        lastMessage: _t('chatsPreviewAlina'),
        time: _t('chatsTimeAlina'),
        unreadCount: 0,
        isOnline: true,
        isOutgoing: true,
        isRead: true,
        messages: [
          _ChatMessage(
            text: _t('chatsPreviewAlina'),
            time: _t('chatsTimeAlina'),
            isOutgoing: true,
          ),
        ],
      ),
      _ChatPreview(
        id: 'danya',
        nameKey: 'chatsNameDanya',
        initial: _initialOf(_t('chatsNameDanya')),
        avatarColor: const Color(0xFF62515F),
        lastMessage: _t('chatsPreviewDanya'),
        time: _t('chatsTimeDanya'),
        unreadCount: 2,
        messages: [
          _ChatMessage(
            text: _t('chatsPreviewDanya'),
            time: _t('chatsTimeDanya'),
            isOutgoing: false,
          ),
        ],
      ),
      _ChatPreview(
        id: 'team_spirit',
        nameKey: 'chatsNameTeamSpirit',
        initial: 'T',
        avatarColor: const Color(0xFF344A5B),
        lastMessage: _t('chatsPreviewTeamSpirit'),
        time: _t('chatsTimeTeamSpirit'),
        unreadCount: 21,
        muted: true,
        messages: [
          _ChatMessage(
            text: _t('chatsPreviewTeamSpirit'),
            time: _t('chatsTimeTeamSpirit'),
            isOutgoing: false,
          ),
        ],
      ),
      _ChatPreview(
        id: 'katya',
        nameKey: 'chatsNameKatya',
        initial: _initialOf(_t('chatsNameKatya')),
        avatarColor: const Color(0xFF796A86),
        lastMessage: _t('chatsPreviewKatya'),
        time: _t('chatsTimeKatya'),
        unreadCount: 0,
        muted: true,
        isOnline: true,
        messages: [
          _ChatMessage(
            text: _t('chatsPreviewKatya'),
            time: _t('chatsTimeKatya'),
            isOutgoing: false,
          ),
        ],
      ),
      _ChatPreview(
        id: 'linterra',
        nameKey: 'chatsNameLinterra',
        initial: 'L',
        avatarColor: const Color(0xFF315C87),
        lastMessage: _t('chatsPreviewLinterra'),
        time: _t('chatsTimeLinterra'),
        unreadCount: 1,
        muted: true,
        isOutgoing: true,
        isRead: true,
        messages: [
          _ChatMessage(
            text: _t('chatsPreviewLinterra'),
            time: _t('chatsTimeLinterra'),
            isOutgoing: true,
          ),
        ],
      ),
      _ChatPreview(
        id: 'rinat',
        nameKey: 'chatsNameRinat',
        initial: _initialOf(_t('chatsNameRinat')),
        avatarColor: const Color(0xFF62644E),
        lastMessage: _t('chatsPreviewRinat'),
        time: _t('chatsTimeRinat'),
        unreadCount: 4,
        messages: [
          _ChatMessage(
            text: _t('chatsPreviewRinat'),
            time: _t('chatsTimeRinat'),
            isOutgoing: false,
          ),
        ],
      ),
      _ChatPreview(
        id: 'stickers',
        nameKey: 'chatsNameStickers',
        initial: 'S',
        avatarColor: const Color(0xFF9B4F68),
        lastMessage: _t('chatsPreviewStickers'),
        time: _t('chatsTimeStickers'),
        unreadCount: 0,
        muted: true,
        messages: [
          _ChatMessage(
            text: _t('chatsPreviewStickers'),
            time: _t('chatsTimeStickers'),
            isOutgoing: false,
          ),
        ],
      ),
    ];
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _chatName(_ChatPreview chat) {
    return chat.localName ?? _t(chat.nameKey ?? '');
  }

  List<_ChatPreview> get _visibleChats {
    final query = _searchController.text.trim().toLowerCase();

    final result = _chats.where((chat) {
      if (query.isEmpty) return true;

      return _chatName(chat).toLowerCase().contains(query) ||
          chat.lastMessage.toLowerCase().contains(query);
    }).toList();

    result.sort((a, b) {
      if (a.isPinned && !b.isPinned) return -1;
      if (!a.isPinned && b.isPinned) return 1;
      return 0;
    });

    return result;
  }

  bool get _showSavedChat {
    final query = _searchController.text.trim().toLowerCase();

    return query.isEmpty ||
        _chatName(_savedChat).toLowerCase().contains(query) ||
        _savedChat.lastMessage.toLowerCase().contains(query);
  }

  // ============================================================
  // MAIN BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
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
                width: double.infinity,
                color: _headerBackground,
                child: SafeArea(
                  bottom: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildHeader(),
                      _buildSearch(),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: SafeArea(
                  top: false,
                  bottom: false,
                  child: _buildChatList(),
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
  // HEADER
  // ============================================================

  Widget _buildHeader() {
    final responsive = Responsive(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        responsive.s(18),
        responsive.s(8),
        responsive.s(12),
        responsive.s(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _t('chatsTitle'),
              style: TextStyle(
                fontFamily: 'Montserrat',
                color: _primaryText,
                fontSize: responsive.s(26),
                fontWeight: FontWeight.w800,
                letterSpacing: -1,
              ),
            ),
          ),
          PopupMenuButton<String>(
            tooltip: _t('chatsMenuTooltip'),
            icon: Icon(
              Icons.more_vert_rounded,
              color: _primaryText,
              size: responsive.s(24),
            ),
            color: _surface,
            onSelected: _handleMenuAction,
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'new',
                child: Text(
                  _t('chatsNewChat'),
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    color: _primaryText,
                    fontSize: 12,
                  ),
                ),
              ),
              PopupMenuItem(
                value: 'read',
                child: Text(
                  _t('chatsMarkAllRead'),
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    color: _primaryText,
                    fontSize: 12,
                  ),
                ),
              ),
              PopupMenuItem(
                value: 'archive',
                child: Text(
                  _t('chatsArchive'),
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    color: _primaryText,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _handleMenuAction(String action) {
    switch (action) {
      case 'new':
        _showNewChat();
        break;
      case 'read':
        setState(() {
          for (final chat in _chats) {
            chat.unreadCount = 0;
          }
        });
        break;
      case 'archive':
        _showNotice(_t('chatsArchiveUnavailable'));
        break;
    }
  }

  // ============================================================
  // SEARCH
  // ============================================================

  Widget _buildSearch() {
    final responsive = Responsive(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        responsive.s(16),
        responsive.s(3),
        responsive.s(16),
        responsive.s(12),
      ),
      child: Container(
        height: responsive.s(44),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(30),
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
            hintStyle: TextStyle(
              fontFamily: 'Montserrat',
              color: _secondaryText,
              fontSize: responsive.s(12),
            ),
            prefixIcon: Icon(
              Icons.search_rounded,
              color: _secondaryText,
              size: responsive.s(21),
            ),
            suffixIcon: _searchController.text.isEmpty
                ? null
                : IconButton(
                    tooltip: _t('chatsClearSearch'),
                    onPressed: () {
                      _searchController.clear();
                      setState(() {});
                    },
                    icon: Icon(
                      Icons.close_rounded,
                      color: _secondaryText,
                      size: responsive.s(18),
                    ),
                  ),
            contentPadding: EdgeInsets.symmetric(
              vertical: responsive.s(11),
            ),
            border: InputBorder.none,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // CHAT LIST
  // ============================================================

  Widget _buildChatList() {
    final chats = _visibleChats;

    if (!_showSavedChat && chats.isEmpty) {
      return _buildEmptyState();
    }

    final responsive = Responsive(context);

    return Stack(
      children: [
        ListView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.only(
            top: responsive.s(3),
            bottom: responsive.s(88),
          ),
          children: [
            if (_showSavedChat) ...[
              _buildChatTile(_savedChat),
              Divider(
                height: 1,
                indent: responsive.s(82),
                color: _divider,
              ),
            ],
            for (final chat in chats)
              _buildChatTile(chat),
          ],
        ),
        Positioned(
          right: responsive.s(18),
          bottom: responsive.s(18),
          child: _buildNewChatButton(),
        ),
      ],
    );
  }

  // ============================================================
  // CHAT TILE
  // ============================================================

  Widget _buildChatTile(_ChatPreview chat) {
    final responsive = Responsive(context);
    final unread = chat.unreadCount > 0;

    return AnimatedTap(
      onTap: () => _openChat(chat),
      borderRadius: BorderRadius.circular(13),
      pressedScale: 0.99,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: responsive.s(15),
          vertical: responsive.s(9),
        ),
        child: Row(
          children: [
            _buildAvatar(chat),
            SizedBox(width: responsive.s(12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                _chatName(chat),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: 'Montserrat',
                                  color: _primaryText,
                                  fontSize: responsive.s(13),
                                  fontWeight: unread
                                      ? FontWeight.w800
                                      : FontWeight.w700,
                                ),
                              ),
                            ),
                            if (chat.muted) ...[
                              SizedBox(width: responsive.s(5)),
                              Icon(
                                Icons.volume_off_rounded,
                                size: responsive.s(13),
                                color: _secondaryText,
                              ),
                            ],
                            if (chat.isVerified) ...[
                              SizedBox(width: responsive.s(4)),
                              Icon(
                                Icons.verified_rounded,
                                color: const Color(0xFF7F8FEA),
                                size: responsive.s(14),
                              ),
                            ],
                          ],
                        ),
                      ),
                      SizedBox(width: responsive.s(6)),
                      Text(
                        chat.time,
                        style: TextStyle(
                          fontFamily: 'Montserrat',
                          color: unread
                              ? const Color(0xFF8F80E8)
                              : _secondaryText,
                          fontSize: responsive.s(9.5),
                          fontWeight: unread
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: responsive.s(5)),
                  Row(
                    children: [
                      if (chat.isOutgoing)
                        Padding(
                          padding: EdgeInsets.only(
                            right: responsive.s(4),
                          ),
                          child: Icon(
                            chat.isRead
                                ? Icons.done_all_rounded
                                : Icons.done_rounded,
                            size: responsive.s(15),
                            color: chat.isRead
                                ? const Color(0xFF7795EA)
                                : _secondaryText,
                          ),
                        ),
                      if (chat.hasPhotoPreview)
                        Padding(
                          padding: EdgeInsets.only(
                            right: responsive.s(4),
                          ),
                          child: Icon(
                            Icons.image_outlined,
                            size: responsive.s(14),
                            color: _secondaryText,
                          ),
                        ),
                      Expanded(
                        child: Text(
                          chat.lastMessage,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            color: unread
                                ? _primaryText
                                : _secondaryText,
                            fontSize: responsive.s(10.5),
                            fontWeight: unread
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                      if (chat.isPinned)
                        Padding(
                          padding: EdgeInsets.only(
                            left: responsive.s(5),
                          ),
                          child: Icon(
                            Icons.push_pin_rounded,
                            size: responsive.s(13),
                            color: _secondaryText,
                          ),
                        ),
                      if (unread) ...[
                        SizedBox(width: responsive.s(6)),
                        _buildUnreadBadge(chat.unreadCount),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // AVATAR
  // ============================================================

  Widget _buildAvatar(_ChatPreview chat) {
    final responsive = Responsive(context);
    final size = responsive.s(56);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: chat.avatarColor,
              shape: BoxShape.circle,
              gradient: chat.isSaved
                  ? const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF7188F4),
                        Color(0xFF465DD0),
                      ],
                    )
                  : null,
            ),
            alignment: Alignment.center,
            child: chat.isSaved
                ? Icon(
                    Icons.bookmark_rounded,
                    color: Colors.white,
                    size: responsive.s(28),
                  )
                : Text(
                    chat.initial,
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: responsive.s(22),
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
          ),
          if (chat.isOnline && !chat.isSaved)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: responsive.s(13),
                height: responsive.s(13),
                decoration: BoxDecoration(
                  color: const Color(0xFF7296F4),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _background,
                    width: 2,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ============================================================
  // UNREAD BADGE
  // ============================================================

  Widget _buildUnreadBadge(int count) {
    final responsive = Responsive(context);

    final label = count > 999
        ? '${(count / 1000).toStringAsFixed(1)}K'
        : count.toString();

    return Container(
      constraints: BoxConstraints(
        minWidth: responsive.s(19),
        minHeight: responsive.s(19),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: responsive.s(6),
        vertical: responsive.s(2),
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF777780),
        borderRadius: BorderRadius.circular(20),
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Montserrat',
          color: Colors.white,
          fontSize: responsive.s(9),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  // ============================================================
  // NEW CHAT BUTTON
  // ============================================================

  Widget _buildNewChatButton() {
    final responsive = Responsive(context);

    return AnimatedTap(
      onTap: _showNewChat,
      borderRadius: BorderRadius.circular(40),
      child: Container(
        width: responsive.s(54),
        height: responsive.s(54),
        decoration: const BoxDecoration(
          color: Color(0xFF647EE8),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Icon(
          Icons.edit_rounded,
          color: Colors.white,
          size: responsive.s(24),
        ),
      ),
    );
  }

  // ============================================================
  // EMPTY STATE
  // ============================================================

  Widget _buildEmptyState() {
    final responsive = Responsive(context);

    return Center(
      child: Padding(
        padding: EdgeInsets.all(responsive.s(30)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.search_off_rounded,
              size: responsive.s(45),
              color: _secondaryText,
            ),
            SizedBox(height: responsive.s(14)),
            Text(
              _t('chatsEmptyTitle'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Montserrat',
                color: _primaryText,
                fontSize: responsive.s(14),
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: responsive.s(6)),
            Text(
              _t('chatsEmptyText'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Montserrat',
                color: _secondaryText,
                fontSize: responsive.s(11),
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // OPEN CHAT
  // ============================================================

  Future<void> _openChat(_ChatPreview chat) async {
    setState(() {
      chat.unreadCount = 0;
    });

    await Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 230),
        pageBuilder: (
          context,
          animation,
          secondaryAnimation,
        ) {
          return _ChatConversationScreen(
            chat: chat,
          );
        },
        transitionsBuilder: (
          context,
          animation,
          secondaryAnimation,
          child,
        ) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );

          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.035, 0),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );

    if (mounted) {
      setState(() {});
    }
  }

  // ============================================================
  // CREATE NEW CHAT
  // ============================================================

  Future<void> _showNewChat() async {
    final name = await _showNewChatSheet();

    if (!mounted || name == null || name.trim().isEmpty) {
      return;
    }

    final trimmedName = name.trim();

    final chat = _ChatPreview(
      id: 'local_${DateTime.now().microsecondsSinceEpoch}',
      localName: trimmedName,
      initial: _initialOf(trimmedName),
      avatarColor: const Color(0xFF526078),
      lastMessage: _t('chatsStartConversation'),
      time: _t('chatsTimeNow'),
      unreadCount: 0,
    );

    setState(() {
      _chats.insert(0, chat);
      _searchController.clear();
    });

    await _openChat(chat);
  }

  Future<String?> _showNewChatSheet() async {
    final controller = TextEditingController();

    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
      builder: (sheetContext) {
        final responsive = Responsive(sheetContext);

        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              decoration: BoxDecoration(
                color: _isDark
                    ? const Color(0xFF19191D)
                    : Colors.white,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(25),
                ),
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  responsive.s(20),
                  responsive.s(13),
                  responsive.s(20),
                  MediaQuery.viewInsetsOf(context).bottom +
                      responsive.s(20),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: responsive.s(35),
                        height: 4,
                        decoration: BoxDecoration(
                          color: _secondaryText.withValues(
                            alpha: 0.55,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    SizedBox(height: responsive.s(20)),
                    Text(
                      _t('chatsNewChat'),
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        color: _primaryText,
                        fontSize: responsive.s(18),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: responsive.s(14)),
                    TextField(
                      controller: controller,
                      autofocus: true,
                      onChanged: (_) => setSheetState(() {}),
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        color: _primaryText,
                        fontSize: responsive.s(12),
                      ),
                      decoration: InputDecoration(
                        hintText: _t('chatsNewChatHint'),
                        hintStyle: TextStyle(
                          fontFamily: 'Montserrat',
                          color: _secondaryText,
                          fontSize: responsive.s(11),
                        ),
                        filled: true,
                        fillColor: _surface,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: responsive.s(15),
                          vertical: responsive.s(13),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    SizedBox(height: responsive.s(17)),
                    SizedBox(
                      width: double.infinity,
                      height: responsive.s(48),
                      child: FilledButton(
                        onPressed: controller.text.trim().isEmpty
                            ? null
                            : () {
                                Navigator.of(context).pop(
                                  controller.text.trim(),
                                );
                              },
                        style: FilledButton.styleFrom(
                          backgroundColor: _isDark
                              ? const Color(0xFFF1F1F4)
                              : const Color(0xFF29292F),
                          foregroundColor: _isDark
                              ? Colors.black
                              : Colors.white,
                          disabledBackgroundColor: _surface,
                          disabledForegroundColor: _secondaryText,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                        child: Text(
                          _t('chatsStartButton'),
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: responsive.s(12),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    controller.dispose();
    return result;
  }

  // ============================================================
  // BOTTOM NAVIGATION
  // ============================================================

  Widget _buildBottomNavigation() {
    final responsive = Responsive(context);

    final items = [
      _NavItem(
        Icons.home_rounded,
        _t('feedTabFeed'),
      ),
      _NavItem(
        Icons.groups_rounded,
        _t('feedTabCommunities'),
      ),
      _NavItem(
        Icons.chat_bubble_outline_rounded,
        _t('feedTabChats'),
      ),
      _NavItem(
        Icons.person_outline_rounded,
        _t('feedTabProfile'),
      ),
    ];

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
        children: List.generate(items.length, (index) {
          final selected = index == 2;

          return Expanded(
            child: AnimatedTap(
              onTap: index == 0
                  ? () => Navigator.of(context).maybePop()
                  : null,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  vertical: responsive.s(3),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      items[index].icon,
                      size: responsive.s(23),
                      color: selected
                          ? _primaryText
                          : _secondaryText,
                    ),
                    SizedBox(height: responsive.s(4)),
                    Text(
                      items[index].label,
                      maxLines: 1,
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
        }),
      ),
    );
  }

  // ============================================================
  // HELPERS
  // ============================================================

  String _initialOf(String value) {
    final trimmed = value.trim();

    if (trimmed.isEmpty) return '?';

    return String.fromCharCode(
      trimmed.runes.first,
    ).toUpperCase();
  }

  void _showNotice(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: const TextStyle(
              fontFamily: 'Montserrat',
            ),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _isDark
              ? const Color(0xFF29292E)
              : const Color(0xFF303038),
        ),
      );
  }
}

// ============================================================
// CHAT CONVERSATION SCREEN
// ============================================================

class _ChatConversationScreen extends StatefulWidget {
  final _ChatPreview chat;

  const _ChatConversationScreen({
    required this.chat,
  });

  @override
  State<_ChatConversationScreen> createState() =>
      _ChatConversationScreenState();
}

class _ChatConversationScreenState
    extends State<_ChatConversationScreen> {
  late final TextEditingController _messageController;

  AppLocalizations get _l10n =>
      AppLocalizations.of(context);

  String _t(String key) => _l10n.text(key);

  bool get _isDark =>
      Theme.of(context).brightness == Brightness.dark;

  Color get _background => _isDark
      ? const Color(0xFF050505)
      : const Color(0xFFF8F8FC);

  Color get _headerBackground => _isDark
      ? const Color(0xFF0D0D10)
      : Colors.white;

  Color get _surface => _isDark
      ? const Color(0xFF202024)
      : const Color(0xFFEFEFF3);

  Color get _primaryText => _isDark
      ? const Color(0xFFF5F5F7)
      : const Color(0xFF202027);

  Color get _secondaryText => _isDark
      ? const Color(0xFF96969E)
      : const Color(0xFF777780);

  @override
  void initState() {
    super.initState();
    _messageController = TextEditingController();
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  void _sendMessage() {
    final text = _messageController.text.trim();

    if (text.isEmpty) return;

    final now = TimeOfDay.now().format(context);

    setState(() {
      widget.chat.messages.add(
        _ChatMessage(
          text: text,
          time: now,
          isOutgoing: true,
        ),
      );

      widget.chat.lastMessage = text;
      widget.chat.time = now;
      widget.chat.isOutgoing = true;
      widget.chat.isRead = false;
      widget.chat.hasPhotoPreview = false;
    });

    _messageController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      resizeToAvoidBottomInset: true,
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
                color: _headerBackground,
                child: SafeArea(
                  bottom: false,
                  child: _buildHeader(),
                ),
              ),
              Expanded(
                child: _buildMessages(),
              ),
              _buildComposer(),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // CONVERSATION HEADER
  // ============================================================

  Widget _buildHeader() {
    final responsive = Responsive(context);
    final chat = widget.chat;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        responsive.s(9),
        responsive.s(5),
        responsive.s(12),
        responsive.s(8),
      ),
      child: Row(
        children: [
          AnimatedTap(
            onTap: () => Navigator.of(context).maybePop(),
            borderRadius: BorderRadius.circular(30),
            child: Padding(
              padding: EdgeInsets.all(responsive.s(8)),
              child: Icon(
                Icons.arrow_back_rounded,
                color: _primaryText,
                size: responsive.s(23),
              ),
            ),
          ),
          SizedBox(width: responsive.s(5)),
          Container(
            width: responsive.s(40),
            height: responsive.s(40),
            decoration: BoxDecoration(
              color: chat.avatarColor,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: chat.isSaved
                ? Icon(
                    Icons.bookmark_rounded,
                    color: Colors.white,
                    size: responsive.s(21),
                  )
                : Text(
                    chat.initial,
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: responsive.s(16),
                    ),
                  ),
          ),
          SizedBox(width: responsive.s(10)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  chat.localName ?? _t(chat.nameKey ?? ''),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    color: _primaryText,
                    fontSize: responsive.s(13),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  chat.isOnline
                      ? _t('chatsOnline')
                      : _t('chatsLastSeen'),
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    color: chat.isOnline
                        ? const Color(0xFF7E9BEB)
                        : _secondaryText,
                    fontSize: responsive.s(9.5),
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.more_vert_rounded,
            color: _primaryText,
            size: responsive.s(22),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // MESSAGES
  // ============================================================

  Widget _buildMessages() {
    final messages = widget.chat.messages;

    if (messages.isEmpty) {
      return Center(
        child: Text(
          _t('chatsStartConversation'),
          style: TextStyle(
            fontFamily: 'Montserrat',
            color: _secondaryText,
            fontSize: 12,
          ),
        ),
      );
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        Responsive(context).s(13),
        Responsive(context).s(15),
        Responsive(context).s(13),
        Responsive(context).s(15),
      ),
      itemCount: messages.length,
      itemBuilder: (context, index) {
        return _buildMessageBubble(messages[index]);
      },
    );
  }

  Widget _buildMessageBubble(_ChatMessage message) {
    final responsive = Responsive(context);

    final outgoingColor = _isDark
        ? const Color(0xFF34313F)
        : const Color(0xFFE5E3F0);

    final incomingColor = _isDark
        ? const Color(0xFF202024)
        : Colors.white;

    return Align(
      alignment: message.isOutgoing
          ? Alignment.centerRight
          : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        margin: EdgeInsets.only(
          bottom: responsive.s(9),
        ),
        padding: EdgeInsets.fromLTRB(
          responsive.s(12),
          responsive.s(9),
          responsive.s(10),
          responsive.s(6),
        ),
        decoration: BoxDecoration(
          color: message.isOutgoing
              ? outgoingColor
              : incomingColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(
              message.isOutgoing ? 16 : 4,
            ),
            bottomRight: Radius.circular(
              message.isOutgoing ? 4 : 16,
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
              message.text,
              style: TextStyle(
                fontFamily: 'Montserrat',
                color: _primaryText,
                fontSize: responsive.s(12),
                height: 1.4,
              ),
            ),
            SizedBox(height: responsive.s(4)),
            Text(
              message.time,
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

  // ============================================================
  // MESSAGE COMPOSER
  // ============================================================

  Widget _buildComposer() {
    final responsive = Responsive(context);

    return Container(
      color: _headerBackground,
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
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: TextField(
                    controller: _messageController,
                    minLines: 1,
                    maxLines: 5,
                    textCapitalization:
                        TextCapitalization.sentences,
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      color: _primaryText,
                      fontSize: responsive.s(12),
                    ),
                    decoration: InputDecoration(
                      hintText: _t('chatsMessageHint'),
                      hintStyle: TextStyle(
                        fontFamily: 'Montserrat',
                        color: _secondaryText,
                        fontSize: responsive.s(11),
                      ),
                      prefixIcon: Icon(
                        Icons.emoji_emotions_outlined,
                        color: _secondaryText,
                        size: responsive.s(20),
                      ),
                      contentPadding: EdgeInsets.symmetric(
                        vertical: responsive.s(12),
                      ),
                      border: InputBorder.none,
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
              ),
              SizedBox(width: responsive.s(8)),
              AnimatedTap(
                onTap: _sendMessage,
                borderRadius: BorderRadius.circular(30),
                child: Container(
                  width: responsive.s(43),
                  height: responsive.s(43),
                  decoration: const BoxDecoration(
                    color: Color(0xFF647EE8),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.send_rounded,
                    color: Colors.white,
                    size: responsive.s(19),
                  ),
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
// CHAT MODELS
// ============================================================

class _ChatPreview {
  final String id;
  final String? nameKey;
  final String? localName;
  final String initial;
  final Color avatarColor;

  String lastMessage;
  String time;

  int unreadCount;

  bool muted;
  bool isOutgoing;
  bool isRead;
  bool isPinned;
  bool isOnline;
  bool isSaved;
  bool hasPhotoPreview;
  bool isVerified;

  final List<_ChatMessage> messages;

  _ChatPreview({
    required this.id,
    this.nameKey,
    this.localName,
    required this.initial,
    required this.avatarColor,
    required this.lastMessage,
    required this.time,
    this.unreadCount = 0,
    this.muted = false,
    this.isOutgoing = false,
    this.isRead = false,
    this.isPinned = false,
    this.isOnline = false,
    this.isSaved = false,
    this.hasPhotoPreview = false,
    this.isVerified = false,
    List<_ChatMessage>? messages,
  }) : messages = messages ?? [];
}

class _ChatMessage {
  final String text;
  final String time;
  final bool isOutgoing;

  const _ChatMessage({
    required this.text,
    required this.time,
    required this.isOutgoing,
  });
}

class _NavItem {
  final IconData icon;
  final String label;

  const _NavItem(this.icon, this.label);
}