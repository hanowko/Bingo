
import 'package:flutter/material.dart';

import '../core/utils/animated_tap.dart';
import '../core/utils/responsive.dart';
import '../l10n/app_localizations.dart';
import '../widgets/bingo_background_pattern.dart';

import 'chats_screen.dart';
import 'communities_screen.dart';
import 'create_post_screen.dart';
import 'logout_screen.dart';
import 'profile_screen.dart';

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

  String _t(String key) => _l10n.text(key);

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
        likes: 4200,
        commentsCount: 8,
        shares: 557,
        imageAsset: 'assets/images/cosplay_duo.webp',
        imageAspectRatio: 0.80,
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
        imageAsset: 'assets/images/game_camp.webp',
        imageAspectRatio: 1.50,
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
        imageAsset: null,
        imageAspectRatio: 1.50,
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
                color: _isDark
                    ? const Color(0xFF0D0D10)
                    : Colors.white,
                child: SafeArea(
                  bottom: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildHeader(),
                      _buildStories(),
                      Divider(
                        height: 1,
                        color: _divider,
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: SafeArea(
                  top: false,
                  bottom: false,
                  child: _buildFeed(),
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
        responsive.s(17),
        responsive.s(7),
        responsive.s(15),
        responsive.s(8),
      ),
      child: Row(
        children: [
          Text(
            'Bingo',
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: responsive.s(26),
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
                size: responsive.s(23),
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
          SizedBox(width: responsive.s(9)),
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
    final responsive = Responsive(context);

    return Tooltip(
      message: tooltip,
      child: AnimatedTap(
        onTap: onTap,
        borderRadius: BorderRadius.circular(50),
        child: Container(
          width: responsive.s(42),
          height: responsive.s(42),
          decoration: BoxDecoration(
            color: _secondarySurface,
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            size: responsive.s(23),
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
    final responsive = Responsive(context);

    return SizedBox(
      width: responsive.s(70),
      child: AnimatedTap(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: [
            SizedBox(
              width: responsive.s(59),
              height: responsive.s(59),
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
                        style: TextStyle(
                          fontFamily: 'Montserrat',
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: responsive.s(21),
                        ),
                      ),
                    ),
                  ),
                  if (isMine)
                    Positioned(
                      right: -1,
                      bottom: -1,
                      child: Container(
                        width: responsive.s(21),
                        height: responsive.s(21),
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
                          size: responsive.s(16),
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
                fontSize: responsive.s(9.5),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // POSTS
  // ============================================================

  Widget _buildPost(_FeedPost post) {
    final responsive = Responsive(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            responsive.s(15),
            responsive.s(12),
            responsive.s(10),
            responsive.s(6),
          ),
          child: Row(
            children: [
              _avatar(
                initials: post.initials,
                color: post.avatarColor,
                size: responsive.s(38),
              ),
              SizedBox(width: responsive.s(10)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.author,
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        color: _primaryText,
                        fontSize: responsive.s(13),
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
                            fontSize: responsive.s(10.5),
                          ),
                        ),
                        const SizedBox(width: 5),
                        Tooltip(
                          message: _t('feedVisibilityPublic'),
                          child: Icon(
                            Icons.public_rounded,
                            color: _secondaryText,
                            size: responsive.s(12),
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
                    size: responsive.s(21),
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            responsive.s(16),
            responsive.s(1),
            responsive.s(16),
            responsive.s(9),
          ),
          child: Text(
            post.text,
            style: TextStyle(
              fontFamily: 'Montserrat',
              color: _primaryText,
              fontSize: responsive.s(13),
              height: 1.4,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
        if (post.imageAsset != null)
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: responsive.s(14),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(
                responsive.s(13),
              ),
              child: AspectRatio(
                aspectRatio: post.imageAspectRatio,
                child: Image.asset(
                  post.imageAsset!,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (
                    context,
                    error,
                    stackTrace,
                  ) {
                    return Container(
                      color: _secondarySurface,
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.image_not_supported_outlined,
                        size: 35,
                        color: _secondaryText,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            responsive.s(15),
            responsive.s(8),
            responsive.s(14),
            responsive.s(9),
          ),
          child: Row(
            children: [
              _postAction(
                icon: post.isLiked
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                label: _formatCount(post.likes),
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
              SizedBox(width: responsive.s(6)),
              _postAction(
                icon: Icons.mode_comment_outlined,
                label: post.commentsCount.toString(),
                onTap: () => _showComments(post),
              ),
              SizedBox(width: responsive.s(6)),
              _postAction(
                icon: Icons.shortcut_rounded,
                label: _formatCount(post.shares),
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
                  width: responsive.s(37),
                  height: responsive.s(34),
                  decoration: BoxDecoration(
                    color: _secondarySurface,
                    borderRadius: BorderRadius.circular(23),
                  ),
                  child: Icon(
                    post.isSaved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color: _primaryText,
                    size: responsive.s(18),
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
    final responsive = Responsive(context);

    return AnimatedTap(
      onTap: onTap,
      borderRadius: BorderRadius.circular(25),
      child: Container(
        height: responsive.s(34),
        padding: EdgeInsets.symmetric(
          horizontal: responsive.s(10),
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
              size: responsive.s(18),
            ),
            SizedBox(width: responsive.s(5)),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Montserrat',
                color: color ?? _primaryText,
                fontSize: responsive.s(10.5),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // BOTTOM NAVIGATION
  // ============================================================

  Widget _buildBottomNavigation() {
    final responsive = Responsive(context);

    final items = [
      _NavItem(Icons.home_rounded, _t('feedTabFeed')),
      _NavItem(Icons.groups_rounded, _t('feedTabCommunities')),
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
          final selected = index == 0;

          return Expanded(
            child: AnimatedTap(
              onTap: index == 1
                  ? _openCommunitiesScreen
                  : index == 2
                      ? _openChatsScreen
                      : index == 3
                          ? _openProfileScreen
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
  // OPEN COMMUNITIES
  // ============================================================

  Future<void> _openCommunitiesScreen() async {
    await Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(
          milliseconds: 260,
        ),
        pageBuilder: (
          context,
          animation,
          secondaryAnimation,
        ) {
          return const CommunitiesScreen();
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
  }

  // ============================================================
  // OPEN CHATS
  // ============================================================

  Future<void> _openChatsScreen() async {
    await Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(
          milliseconds: 260,
        ),
        pageBuilder: (
          context,
          animation,
          secondaryAnimation,
        ) {
          return const ChatsScreen();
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
  }

  // ============================================================
  // OPEN PROFILE
  // ============================================================

  Future<void> _openProfileScreen() async {
    await Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(
          milliseconds: 260,
        ),
        pageBuilder: (
          context,
          animation,
          secondaryAnimation,
        ) {
          return ProfileScreen(
            profile: ProfileData(
              nickname: widget.nickname,
            ),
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
      await _openLogoutScreen();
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
  // CREATE POST PAGE
  // ============================================================

  Future<void> _showCreatePost() async {
    final result = await Navigator.of(context).push<String>(
      PageRouteBuilder<String>(
        transitionDuration: const Duration(milliseconds: 260),
        pageBuilder: (
          context,
          animation,
          secondaryAnimation,
        ) {
          return const CreatePostScreen();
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
          imageAsset: null,
          imageAspectRatio: 1.5,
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
            if (!mounted) return;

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
  // LOGOUT PAGE
  // ============================================================

  Future<void> _openLogoutScreen() async {
    await Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 280),
        pageBuilder: (
          context,
          animation,
          secondaryAnimation,
        ) {
          return LogoutScreen(
            onLogout: widget.onLogout,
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

  String _formatCount(int value) {
    if (value >= 1000) {
      final formatted = (value / 1000).toStringAsFixed(
        value >= 10000 ? 0 : 1,
      );

      return '${formatted.replaceAll('.', ',')}K';
    }

    return value.toString();
  }
}

// ============================================================
// DATA
// ============================================================

class _NavItem {
  final IconData icon;
  final String label;

  const _NavItem(
    this.icon,
    this.label,
  );
}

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

class _FeedPost {
  final String author;
  final String initials;
  final String time;
  final String text;

  final String? imageAsset;
  final double imageAspectRatio;
  final Color avatarColor;

  final List<String> comments = [];

  int likes;
  int commentsCount;
  int shares;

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
    required this.imageAsset,
    required this.imageAspectRatio,
    required this.avatarColor,
  });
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
                          widget.l10n.text('feedCommentsEmpty'),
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
                      textCapitalization:
                          TextCapitalization.sentences,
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
