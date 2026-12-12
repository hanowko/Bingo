import 'package:flutter/material.dart';

import '../core/utils/animated_tap.dart';
import '../l10n/app_localizations.dart';

class FeedScreen extends StatefulWidget {
  final String nickname;
  final Future<void> Function() onLogout;

  const FeedScreen({
    super.key,
    required this.nickname,
    required this.onLogout,
  });

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  String _feedScope = 'home';

  late List<_FeedPost> _posts;
  bool _postsInitialized = false;

  AppLocalizations get _l10n =>
      AppLocalizations.of(context);

  bool get _isEnglish =>
      Localizations.localeOf(context).languageCode == 'en';

  bool get _isDark =>
      Theme.of(context).brightness == Brightness.dark;

  Color get _background => _isDark
      ? const Color(0xFF050505)
      : const Color(0xFFF8F8FC);

  Color get _surface => _isDark
      ? const Color(0xFF19191D)
      : Colors.white;

  Color get _secondarySurface => _isDark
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

  String _t(String key) => _l10n.text(key);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_postsInitialized) return;

    _postsInitialized = true;

    _posts = [
      _FeedPost(
        author: _t('feedPostAlinaAuthor'),
        initials: _t('feedPostAlinaInitial'),
        time: _t('feedPostAlinaTime'),
        text: _t('feedPostAlinaText'),
        likes: 24,
        commentsCount: 8,
        shares: 1,
        artwork: _PostArtwork.city,
        avatarColor: const Color(0xFF414B5A),
      ),
      _FeedPost(
        author: _t('feedPostDanyaAuthor'),
        initials: _t('feedPostDanyaInitial'),
        time: _t('feedPostDanyaTime'),
        text: _t('feedPostDanyaText'),
        likes: 128,
        commentsCount: 12,
        shares: 6,
        artwork: _PostArtwork.mountains,
        avatarColor: const Color(0xFF4A4149),
      ),
      _FeedPost(
        author: _t('feedPostRinatAuthor'),
        initials: _t('feedPostRinatInitial'),
        time: _t('feedPostRinatTime'),
        text: _t('feedPostRinatText'),
        likes: 57,
        commentsCount: 4,
        shares: 2,
        artwork: null,
        avatarColor: const Color(0xFF3D4A45),
      ),
    ];
  }

  List<_FeedPost> get _visiblePosts {
    final result = List<_FeedPost>.from(_posts);

    if (_feedScope == 'popular') {
      result.sort(
        (a, b) => b.likes.compareTo(a.likes),
      );
    }

    return result;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),

            Expanded(
              child: _buildFeed(),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // HEADER
  // ============================================================

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        17,
        7,
        15,
        8,
      ),
      child: Row(
        children: [
          Text(
            'Bingo',
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
              color: _primaryText,
            ),
          ),

          const SizedBox(width: 3),

          AnimatedTap(
            onTap: _showFeedOptions,
            borderRadius: BorderRadius.circular(30),
            child: Padding(
              padding: const EdgeInsets.all(5),
              child: Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 23,
                color: _primaryText,
              ),
            ),
          ),

          const Spacer(),

          _headerButton(
            icon: Icons.add_rounded,
            tooltip: _t('feedCreatePostTooltip'),
            onTap: _showCreatePost,
          ),

          const SizedBox(width: 9),

          _headerButton(
            icon: Icons.notifications_none_rounded,
            tooltip: _t('feedNotificationsTooltip'),
            onTap: _showNotifications,
          ),
        ],
      ),
    );
  }

  Widget _headerButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: AnimatedTap(
        onTap: onTap,
        borderRadius: BorderRadius.circular(50),
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: _secondarySurface,
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            size: 23,
            color: _primaryText,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // FEED
  // ============================================================

  Widget _buildFeed() {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 12),
      children: [
        _buildStories(),

        Divider(
          height: 1,
          color: _divider,
        ),

        for (final post in _visiblePosts)
          _buildPost(post),
      ],
    );
  }

  // ============================================================
  // STORIES
  // ============================================================

  Widget _buildStories() {
    final stories = [
      _StoryData(
        name: _t('feedStoryAlina'),
        initials: _t('feedStoryAlinaInitial'),
        color: const Color(0xFF414B5A),
      ),
      _StoryData(
        name: _t('feedStoryDanya'),
        initials: _t('feedStoryDanyaInitial'),
        color: const Color(0xFF4A4149),
      ),
      _StoryData(
        name: _t('feedStoryCat'),
        initials: _t('feedStoryCatInitial'),
        color: const Color(0xFF65584A),
      ),
      _StoryData(
        name: _t('feedStoryRinat'),
        initials: _t('feedStoryRinatInitial'),
        color: const Color(0xFF3D4A45),
      ),
      _StoryData(
        name: _t('feedStoryMaria'),
        initials: _t('feedStoryMariaInitial'),
        color: const Color(0xFF55516A),
      ),
    ];

    return SizedBox(
      height: 99,
      child: ListView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          13,
          5,
          13,
          7,
        ),
        children: [
          _buildStory(
            name: _t('feedStoryMine'),
            initials: _initialOf(widget.nickname),
            color: const Color(0xFF34343A),
            isMine: true,
            onTap: () {
              _showNotice(
                _t('feedStoryCreateUnavailable'),
              );
            },
          ),

          for (final story in stories)
            _buildStory(
              name: story.name,
              initials: story.initials,
              color: story.color,
              onTap: () {
                _showNotice(
                  _t('feedStoryPreview'),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildStory({
    required String name,
    required String initials,
    required Color color,
    required VoidCallback onTap,
    bool isMine = false,
  }) {
    return SizedBox(
      width: 70,
      child: AnimatedTap(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: [
            SizedBox(
              width: 59,
              height: 59,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isMine
                            ? _divider
                            : (_isDark
                                ? const Color(0xFFE1E1E5)
                                : const Color(0xFF777780)),
                        width: 1.5,
                      ),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: color,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        initials,
                        style: const TextStyle(
                          fontFamily: 'Montserrat',
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 21,
                        ),
                      ),
                    ),
                  ),

                  if (isMine)
                    Positioned(
                      right: -1,
                      bottom: -1,
                      child: Container(
                        width: 21,
                        height: 21,
                        decoration: BoxDecoration(
                          color: _isDark
                              ? const Color(0xFFF5F5F7)
                              : const Color(0xFF25252B),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _background,
                            width: 1.5,
                          ),
                        ),
                        child: Icon(
                          Icons.add_rounded,
                          size: 16,
                          color: _isDark
                              ? Colors.black
                              : Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 5),

            Text(
              name,
              maxLines: 1,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Montserrat',
                color: _primaryText,
                fontSize: 9.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // POST
  // ============================================================

  Widget _buildPost(_FeedPost post) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            15,
            12,
            10,
            6,
          ),
          child: Row(
            children: [
              _avatar(
                initials: post.initials,
                color: post.avatarColor,
                size: 38,
              ),

              const SizedBox(width: 10),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.author,
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        color: _primaryText,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    const SizedBox(height: 2),

                    Row(
                      children: [
                        Text(
                          post.time,
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            color: _secondaryText,
                            fontSize: 10.5,
                          ),
                        ),

                        const SizedBox(width: 5),

                        Tooltip(
                          message: _t('feedVisibilityPublic'),
                          child: Icon(
                            Icons.public_rounded,
                            color: _secondaryText,
                            size: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              AnimatedTap(
                onTap: () => _showPostOptions(post),
                borderRadius: BorderRadius.circular(30),
                child: Padding(
                  padding: const EdgeInsets.all(7),
                  child: Icon(
                    Icons.more_horiz_rounded,
                    color: _secondaryText,
                    size: 21,
                  ),
                ),
              ),
            ],
          ),
        ),

        Padding(
          padding: const EdgeInsets.fromLTRB(
            16,
            1,
            16,
            9,
          ),
          child: Text(
            post.text,
            style: TextStyle(
              fontFamily: 'Montserrat',
              color: _primaryText,
              fontSize: 13,
              height: 1.4,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),

        if (post.artwork != null)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(13),
              child: AspectRatio(
                aspectRatio: 1.58,
                child: CustomPaint(
                  painter: post.artwork == _PostArtwork.city
                      ? const _CityArtworkPainter()
                      : const _MountainArtworkPainter(),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),

        Padding(
          padding: const EdgeInsets.fromLTRB(
            15,
            8,
            14,
            9,
          ),
          child: Row(
            children: [
              _postAction(
                icon: post.isLiked
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                label: post.likes.toString(),
                color: post.isLiked
                    ? const Color(0xFFE85B70)
                    : _primaryText,
                onTap: () {
                  setState(() {
                    post.isLiked = !post.isLiked;
                    post.likes += post.isLiked ? 1 : -1;
                  });
                },
              ),

              const SizedBox(width: 6),

              _postAction(
                icon: Icons.mode_comment_outlined,
                label: post.commentsCount.toString(),
                onTap: () => _showComments(post),
              ),

              const SizedBox(width: 6),

              _postAction(
                icon: Icons.shortcut_rounded,
                label: post.shares.toString(),
                onTap: () {
                  _showNotice(
                    _t('feedShareUnavailable'),
                  );
                },
              ),

              const Spacer(),

              AnimatedTap(
                onTap: () {
                  setState(() {
                    post.isSaved = !post.isSaved;
                  });

                  _showNotice(
                    post.isSaved
                        ? _t('feedSaved')
                        : _t('feedRemovedSaved'),
                  );
                },
                borderRadius: BorderRadius.circular(25),
                child: Container(
                  width: 37,
                  height: 34,
                  decoration: BoxDecoration(
                    color: _secondarySurface,
                    borderRadius: BorderRadius.circular(23),
                  ),
                  child: Icon(
                    post.isSaved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color: _primaryText,
                    size: 18,
                  ),
                ),
              ),
            ],
          ),
        ),

        Divider(
          height: 1,
          color: _divider,
        ),
      ],
    );
  }

  Widget _avatar({
    required String initials,
    required Color color,
    required double size,
  }) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
      ),
      child: Text(
        initials,
        style: TextStyle(
          fontFamily: 'Montserrat',
          color: Colors.white,
          fontSize: size * 0.39,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _postAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color? color,
  }) {
    return AnimatedTap(
      onTap: onTap,
      borderRadius: BorderRadius.circular(25),
      child: Container(
        height: 34,
        padding: const EdgeInsets.symmetric(
          horizontal: 10,
        ),
        decoration: BoxDecoration(
          color: _secondarySurface,
          borderRadius: BorderRadius.circular(25),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: color ?? _primaryText,
              size: 18,
            ),

            const SizedBox(width: 5),

            Text(
              label,
              style: TextStyle(
                fontFamily: 'Montserrat',
                color: color ?? _primaryText,
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // FEED SELECTOR
  // ============================================================

  Future<void> _showFeedOptions() async {
    final result = await _showActionSheet(
      title: _t('feedChoose'),
      actions: [
        _SheetAction(
          value: 'home',
          label: _t('feedScopeHome'),
          icon: Icons.home_outlined,
          selected: _feedScope == 'home',
        ),
        _SheetAction(
          value: 'following',
          label: _t('feedScopeFollowing'),
          icon: Icons.people_outline_rounded,
          selected: _feedScope == 'following',
        ),
        _SheetAction(
          value: 'popular',
          label: _t('feedScopePopular'),
          icon: Icons.trending_up_rounded,
          selected: _feedScope == 'popular',
        ),
        _SheetAction(
          value: 'logout',
          label: _t('feedLogout'),
          icon: Icons.logout_rounded,
          destructive: true,
        ),
      ],
    );

    if (!mounted || result == null) return;

    if (result == 'logout') {
      await _confirmLogout();
      return;
    }

    setState(() {
      _feedScope = result;
    });
  }

  // ============================================================
  // POST OPTIONS
  // ============================================================

  Future<void> _showPostOptions(_FeedPost post) async {
    final result = await _showActionSheet(
      title: _t('feedPostOptions'),
      actions: [
        _SheetAction(
          value: 'save',
          label: post.isSaved
              ? _t('feedRemoveSaved')
              : _t('feedSave'),
          icon: post.isSaved
              ? Icons.bookmark_remove_outlined
              : Icons.bookmark_border_rounded,
        ),
        _SheetAction(
          value: 'hide',
          label: _t('feedHide'),
          icon: Icons.visibility_off_outlined,
        ),
        _SheetAction(
          value: 'report',
          label: _t('feedReport'),
          icon: Icons.flag_outlined,
          destructive: true,
        ),
      ],
    );

    if (!mounted || result == null) return;

    switch (result) {
      case 'save':
        setState(() {
          post.isSaved = !post.isSaved;
        });

        _showNotice(
          post.isSaved
              ? _t('feedSaved')
              : _t('feedRemovedSaved'),
        );
        break;

      case 'hide':
        setState(() {
          _posts.remove(post);
        });

        _showNotice(_t('feedHidden'));
        break;

      case 'report':
        _showNotice(_t('feedReportUnavailable'));
        break;
    }
  }

  Future<String?> _showActionSheet({
    required String title,
    required List<_SheetAction> actions,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
      builder: (sheetContext) {
        return _BingoActionSheet(
          title: title,
          actions: actions,
          isDark: _isDark,
        );
      },
    );
  }

  // ============================================================
  // CREATE POST
  // ============================================================

  Future<void> _showCreatePost() async {
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
      builder: (sheetContext) {
        return _CreatePostSheet(
          l10n: _l10n,
          isDark: _isDark,
          onAttachmentTap: () {
            if (!mounted) return;

            _showNotice(
              _t('feedPhotoUnavailable'),
            );
          },
        );
      },
    );

    if (!mounted || result == null) return;

    final text = result.trim();

    if (text.isEmpty) return;

    setState(() {
      _posts.insert(
        0,
        _FeedPost(
          author: widget.nickname,
          initials: _initialOf(widget.nickname),
          time: _t('feedJustNow'),
          text: text,
          likes: 0,
          commentsCount: 0,
          shares: 0,
          artwork: null,
          avatarColor: const Color(0xFF34343A),
        ),
      );

      _feedScope = 'home';
    });
  }

  // ============================================================
  // COMMENTS
  // ============================================================

  void _showComments(_FeedPost post) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
      builder: (_) {
        return _CommentsSheet(
          l10n: _l10n,
          isDark: _isDark,
          initialComments: List<String>.from(post.comments),
          onSend: (text) {
            setState(() {
              post.comments.add(
                '${widget.nickname}: $text',
              );

              post.commentsCount = post.comments.length;
            });
          },
        );
      },
    );
  }

  // ============================================================
  // NOTIFICATIONS
  // ============================================================

  void _showNotifications() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
      builder: (_) {
        return _BingoInfoSheet(
          isDark: _isDark,
          icon: Icons.notifications_none_rounded,
          title: _t('feedNotificationsEmptyTitle'),
          description: _t('feedNotificationsEmptyText'),
        );
      },
    );
  }

  // ============================================================
  // LOGOUT
  // ============================================================

  Future<void> _confirmLogout() async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
      builder: (_) {
        return _ConfirmLogoutSheet(
          l10n: _l10n,
          isDark: _isDark,
        );
      },
    );

    if (!mounted || confirmed != true) return;

    try {
      await widget.onLogout();
    } catch (_) {
      if (!mounted) return;

      _showNotice(
        _t('feedLogoutFailed'),
      );
    }
  }

  // ============================================================
  // NOTICES
  // ============================================================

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

  String _initialOf(String value) {
    final trimmed = value.trim();

    if (trimmed.isEmpty) return '?';

    return String.fromCharCode(
      trimmed.runes.first,
    ).toUpperCase();
  }
}

// ============================================================
// ACTION SHEET DATA
// ============================================================

class _SheetAction {
  final String value;
  final String label;
  final IconData icon;
  final bool selected;
  final bool destructive;

  const _SheetAction({
    required this.value,
    required this.label,
    required this.icon,
    this.selected = false,
    this.destructive = false,
  });
}

// ============================================================
// ACTION SHEET
// ============================================================

class _BingoActionSheet extends StatelessWidget {
  final String title;
  final List<_SheetAction> actions;
  final bool isDark;

  const _BingoActionSheet({
    super.key,
    required this.title,
    required this.actions,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final background = isDark
        ? const Color(0xFF19191D)
        : Colors.white;

    final rowBackground = isDark
        ? const Color(0xFF25252A)
        : const Color(0xFFF1F1F4);

    final primary = isDark
        ? const Color(0xFFF5F5F7)
        : const Color(0xFF202027);

    final secondary = isDark
        ? const Color(0xFF96969E)
        : const Color(0xFF777780);

    return Container(
      decoration: BoxDecoration(
        color: background,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(25),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            17,
            11,
            17,
            17,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 35,
                  height: 4,
                  decoration: BoxDecoration(
                    color: secondary.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),

              const SizedBox(height: 19),

              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 5,
                ),
                child: Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    color: primary,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),

              const SizedBox(height: 15),

              for (final action in actions) ...[
                AnimatedTap(
                  onTap: () {
                    Navigator.of(context).pop(
                      action.value,
                    );
                  },
                  borderRadius: BorderRadius.circular(17),
                  child: Container(
                    height: 53,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                    ),
                    decoration: BoxDecoration(
                      color: rowBackground,
                      borderRadius: BorderRadius.circular(17),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          action.icon,
                          size: 21,
                          color: action.destructive
                              ? const Color(0xFFE36A78)
                              : primary,
                        ),

                        const SizedBox(width: 13),

                        Expanded(
                          child: Text(
                            action.label,
                            style: TextStyle(
                              fontFamily: 'Montserrat',
                              color: action.destructive
                                  ? const Color(0xFFE36A78)
                                  : primary,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),

                        if (action.selected)
                          Icon(
                            Icons.check_rounded,
                            color: primary,
                            size: 20,
                          ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// CREATE POST SHEET
// ============================================================

class _CreatePostSheet extends StatefulWidget {
  final AppLocalizations l10n;
  final bool isDark;
  final VoidCallback onAttachmentTap;

  const _CreatePostSheet({
    required this.l10n,
    required this.isDark,
    required this.onAttachmentTap,
  });

  @override
  State<_CreatePostSheet> createState() =>
      _CreatePostSheetState();
}

class _CreatePostSheetState extends State<_CreatePostSheet> {
  late final TextEditingController _controller;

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

  void _publish() {
    final value = _controller.text.trim();

    if (value.isEmpty) return;

    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;

    final background = isDark
        ? const Color(0xFF19191D)
        : Colors.white;

    final fieldBackground = isDark
        ? const Color(0xFF25252A)
        : const Color(0xFFF1F1F4);

    final primary = isDark
        ? const Color(0xFFF5F5F7)
        : const Color(0xFF202027);

    final secondary = isDark
        ? const Color(0xFF96969E)
        : const Color(0xFF777780);

    return Container(
      decoration: BoxDecoration(
        color: background,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(25),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            19,
            12,
            19,
            MediaQuery.viewInsetsOf(context).bottom + 17,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 35,
                  height: 4,
                  decoration: BoxDecoration(
                    color: secondary.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),

              const SizedBox(height: 19),

              Text(
                widget.l10n.text('feedCreateTitle'),
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: primary,
                ),
              ),

              const SizedBox(height: 15),

              TextField(
                controller: _controller,
                autofocus: true,
                minLines: 4,
                maxLines: 8,
                textCapitalization: TextCapitalization.sentences,
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  color: primary,
                  fontSize: 13,
                  height: 1.45,
                ),
                decoration: InputDecoration(
                  hintText: widget.l10n.text(
                    'feedCreateHint',
                  ),
                  hintStyle: TextStyle(
                    fontFamily: 'Montserrat',
                    color: secondary,
                    fontSize: 13,
                  ),
                  filled: true,
                  fillColor: fieldBackground,
                  contentPadding: const EdgeInsets.all(15),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(17),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(17),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(17),
                    borderSide: BorderSide(
                      color: secondary.withValues(alpha: 0.5),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 13),

              Row(
                children: [
                  AnimatedTap(
                    onTap: widget.onAttachmentTap,
                    borderRadius: BorderRadius.circular(30),
                    child: Container(
                      width: 43,
                      height: 43,
                      decoration: BoxDecoration(
                        color: fieldBackground,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.image_outlined,
                        color: primary,
                        size: 21,
                      ),
                    ),
                  ),

                  const Spacer(),

                  SizedBox(
                    height: 43,
                    child: FilledButton(
                      onPressed: _publish,
                      style: FilledButton.styleFrom(
                        backgroundColor: isDark
                            ? const Color(0xFFF5F5F7)
                            : const Color(0xFF25252B),
                        foregroundColor: isDark
                            ? Colors.black
                            : Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 23,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      child: Text(
                        widget.l10n.text('feedPublish'),
                        style: const TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// COMMENTS SHEET
// ============================================================

class _CommentsSheet extends StatefulWidget {
  final AppLocalizations l10n;
  final bool isDark;
  final List<String> initialComments;
  final ValueChanged<String> onSend;

  const _CommentsSheet({
    required this.l10n,
    required this.isDark,
    required this.initialComments,
    required this.onSend,
  });

  @override
  State<_CommentsSheet> createState() =>
      _CommentsSheetState();
}

class _CommentsSheetState extends State<_CommentsSheet> {
  late final TextEditingController _controller;
  late final List<String> _comments;

  @override
  void initState() {
    super.initState();

    _controller = TextEditingController();
    _comments = List<String>.from(widget.initialComments);
  }

  @override
  void dispose() {
    _controller.dispose();

    super.dispose();
  }

  void _send() {
    final value = _controller.text.trim();

    if (value.isEmpty) return;

    widget.onSend(value);

    setState(() {
      _comments.add(value);
    });

    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final background = widget.isDark
        ? const Color(0xFF19191D)
        : Colors.white;

    final fieldBackground = widget.isDark
        ? const Color(0xFF25252A)
        : const Color(0xFFF1F1F4);

    final primary = widget.isDark
        ? const Color(0xFFF5F5F7)
        : const Color(0xFF202027);

    final secondary = widget.isDark
        ? const Color(0xFF96969E)
        : const Color(0xFF777780);

    return Container(
      height: MediaQuery.sizeOf(context).height * 0.64,
      decoration: BoxDecoration(
        color: background,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(25),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            11,
            18,
            MediaQuery.viewInsetsOf(context).bottom + 12,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 35,
                  height: 4,
                  decoration: BoxDecoration(
                    color: secondary.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),

              const SizedBox(height: 19),

              Text(
                widget.l10n.text('feedCommentsTitle'),
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: primary,
                ),
              ),

              const SizedBox(height: 15),

              Expanded(
                child: _comments.isEmpty
                    ? Center(
                        child: Text(
                          widget.l10n.text(
                            'feedCommentsEmpty',
                          ),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 12,
                            color: secondary,
                          ),
                        ),
                      )
                    : ListView.separated(
                        physics: const BouncingScrollPhysics(),
                        itemCount: _comments.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          return Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: fieldBackground,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              _comments[index],
                              style: TextStyle(
                                fontFamily: 'Montserrat',
                                color: primary,
                                fontSize: 12,
                              ),
                            ),
                          );
                        },
                      ),
              ),

              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      textCapitalization: TextCapitalization.sentences,
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 12,
                        color: primary,
                      ),
                      decoration: InputDecoration(
                        hintText: widget.l10n.text(
                          'feedCommentHint',
                        ),
                        hintStyle: TextStyle(
                          fontFamily: 'Montserrat',
                          color: secondary,
                          fontSize: 12,
                        ),
                        filled: true,
                        fillColor: fieldBackground,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(28),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onSubmitted: (_) => _send(),
                    ),
                  ),

                  const SizedBox(width: 7),

                  AnimatedTap(
                    onTap: _send,
                    borderRadius: BorderRadius.circular(40),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: fieldBackground,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.send_rounded,
                        color: primary,
                        size: 19,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// NOTIFICATIONS SHEET
// ============================================================

class _BingoInfoSheet extends StatelessWidget {
  final bool isDark;
  final IconData icon;
  final String title;
  final String description;

  const _BingoInfoSheet({
    required this.isDark,
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    final background = isDark
        ? const Color(0xFF19191D)
        : Colors.white;

    final primary = isDark
        ? const Color(0xFFF5F5F7)
        : const Color(0xFF202027);

    final secondary = isDark
        ? const Color(0xFF96969E)
        : const Color(0xFF777780);

    return Container(
      decoration: BoxDecoration(
        color: background,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(25),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            25,
            12,
            25,
            30,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 35,
                height: 4,
                decoration: BoxDecoration(
                  color: secondary.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),

              const SizedBox(height: 24),

              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF25252A)
                      : const Color(0xFFF1F1F4),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 29,
                  color: primary,
                ),
              ),

              const SizedBox(height: 17),

              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  color: primary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                description,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  color: secondary,
                  height: 1.5,
                  fontSize: 12,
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
// LOGOUT CONFIRMATION SHEET
// ============================================================

class _ConfirmLogoutSheet extends StatelessWidget {
  final AppLocalizations l10n;
  final bool isDark;

  const _ConfirmLogoutSheet({
    required this.l10n,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final background = isDark
        ? const Color(0xFF19191D)
        : Colors.white;

    final secondarySurface = isDark
        ? const Color(0xFF25252A)
        : const Color(0xFFF1F1F4);

    final primary = isDark
        ? const Color(0xFFF5F5F7)
        : const Color(0xFF202027);

    final secondary = isDark
        ? const Color(0xFF96969E)
        : const Color(0xFF777780);

    return Container(
      decoration: BoxDecoration(
        color: background,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(25),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            19,
            12,
            19,
            20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 35,
                  height: 4,
                  decoration: BoxDecoration(
                    color: secondary.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),

              const SizedBox(height: 22),

              Text(
                l10n.text('feedLogoutTitle'),
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  color: primary,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                l10n.text('feedLogoutText'),
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  color: secondary,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),

              const SizedBox(height: 20),

              Row(
                children: [
                  Expanded(
                    child: _sheetButton(
                      context: context,
                      label: l10n.text('feedCancel'),
                      background: secondarySurface,
                      foreground: primary,
                      result: false,
                    ),
                  ),

                  const SizedBox(width: 10),

                  Expanded(
                    child: _sheetButton(
                      context: context,
                      label: l10n.text('feedLogoutConfirm'),
                      background: isDark
                          ? const Color(0xFFF5F5F7)
                          : const Color(0xFF25252B),
                      foreground: isDark
                          ? Colors.black
                          : Colors.white,
                      result: true,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sheetButton({
    required BuildContext context,
    required String label,
    required Color background,
    required Color foreground,
    required bool result,
  }) {
    return AnimatedTap(
      onTap: () {
        Navigator.of(context).pop(result);
      },
      borderRadius: BorderRadius.circular(30),
      child: Container(
        height: 47,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Montserrat',
            color: foreground,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

// ============================================================
// FEED MODELS
// ============================================================

class _StoryData {
  final String name;
  final String initials;
  final Color color;

  const _StoryData({
    required this.name,
    required this.initials,
    required this.color,
  });
}

enum _PostArtwork {
  city,
  mountains,
}

class _FeedPost {
  final String author;
  final String initials;
  final String time;
  final String text;
  final int shares;
  final _PostArtwork? artwork;
  final Color avatarColor;

  final List<String> comments = [];

  int likes;
  int commentsCount;

  bool isLiked = false;
  bool isSaved = false;

  _FeedPost({
    required this.author,
    required this.initials,
    required this.time,
    required this.text,
    required this.likes,
    required this.commentsCount,
    required this.shares,
    required this.artwork,
    required this.avatarColor,
  });
}

// ============================================================
// PLACEHOLDER ARTWORK: CITY
// ============================================================

class _CityArtworkPainter extends CustomPainter {
  const _CityArtworkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF242B3B),
            Color(0xFF596071),
            Color(0xFF24252C),
          ],
          stops: [0, 0.58, 1],
        ).createShader(rect),
    );

    canvas.drawCircle(
      Offset(
        size.width * 0.78,
        size.height * 0.22,
      ),
      size.height * 0.075,
      Paint()
        ..color = const Color(0xFFB9BAC0).withValues(
          alpha: 0.8,
        ),
    );

    final distant = Paint()
      ..color = const Color(0xFF30323B);

    final near = Paint()
      ..color = const Color(0xFF17191F);

    final buildings = <Rect>[
      Rect.fromLTWH(
        size.width * 0.02,
        size.height * 0.47,
        size.width * 0.13,
        size.height * 0.53,
      ),
      Rect.fromLTWH(
        size.width * 0.17,
        size.height * 0.35,
        size.width * 0.12,
        size.height * 0.65,
      ),
      Rect.fromLTWH(
        size.width * 0.32,
        size.height * 0.43,
        size.width * 0.15,
        size.height * 0.57,
      ),
      Rect.fromLTWH(
        size.width * 0.51,
        size.height * 0.25,
        size.width * 0.14,
        size.height * 0.75,
      ),
      Rect.fromLTWH(
        size.width * 0.69,
        size.height * 0.40,
        size.width * 0.13,
        size.height * 0.60,
      ),
      Rect.fromLTWH(
        size.width * 0.85,
        size.height * 0.32,
        size.width * 0.15,
        size.height * 0.68,
      ),
    ];

    for (var i = 0; i < buildings.length; i++) {
      final building = buildings[i];

      canvas.drawRect(
        building,
        i.isEven ? distant : near,
      );

      final windowPaint = Paint()
        ..color = const Color(0xFFE5CDA0).withValues(
          alpha: 0.72,
        );

      for (var row = 0; row < 7; row++) {
        for (var column = 0; column < 3; column++) {
          if ((row + column + i) % 3 == 0) {
            continue;
          }

          final x = building.left +
              5 +
              column * (building.width - 12) / 3;

          final y = building.top + 9 + row * 13.0;

          if (y + 4 < building.bottom) {
            canvas.drawRect(
              Rect.fromLTWH(
                x,
                y,
                3.2,
                4.5,
              ),
              windowPaint,
            );
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(
    covariant _CityArtworkPainter oldDelegate,
  ) {
    return false;
  }
}

// ============================================================
// PLACEHOLDER ARTWORK: MOUNTAINS
// ============================================================

class _MountainArtworkPainter extends CustomPainter {
  const _MountainArtworkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF303B4C),
            Color(0xFF73717C),
            Color(0xFF2A3038),
          ],
        ).createShader(rect),
    );

    canvas.drawCircle(
      Offset(
        size.width * 0.76,
        size.height * 0.24,
      ),
      size.height * 0.065,
      Paint()
        ..color = const Color(0xFFD8D5D0).withValues(
          alpha: 0.8,
        ),
    );

    final farMountain = Path()
      ..moveTo(0, size.height * 0.76)
      ..lineTo(
        size.width * 0.24,
        size.height * 0.28,
      )
      ..lineTo(
        size.width * 0.42,
        size.height * 0.66,
      )
      ..lineTo(
        size.width * 0.63,
        size.height * 0.34,
      )
      ..lineTo(
        size.width,
        size.height * 0.78,
      )
      ..lineTo(
        size.width,
        size.height,
      )
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(
      farMountain,
      Paint()..color = const Color(0xFF343A43),
    );

    final nearMountain = Path()
      ..moveTo(0, size.height * 0.83)
      ..lineTo(
        size.width * 0.34,
        size.height * 0.53,
      )
      ..lineTo(
        size.width * 0.56,
        size.height * 0.88,
      )
      ..lineTo(
        size.width * 0.78,
        size.height * 0.57,
      )
      ..lineTo(
        size.width,
        size.height * 0.83,
      )
      ..lineTo(
        size.width,
        size.height,
      )
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(
      nearMountain,
      Paint()..color = const Color(0xFF1C2229),
    );
  }

  @override
  bool shouldRepaint(
    covariant _MountainArtworkPainter oldDelegate,
  ) {
    return false;
  }
}