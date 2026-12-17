import '../core/theme/app_colors.dart';
import '../services/chat_api_service.dart';
import '../widgets/user_avatar.dart';
import 'public_profile_screen.dart';

import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

import '../core/utils/animated_tap.dart';
import '../core/utils/main_tab_navigation.dart';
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

  const FeedScreen({super.key, required this.nickname, required this.onLogout});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  String _feedScope = 'home';

  int _revision = 0;
  bool _loading = true, _more = false;
  int? _beforeId, _beforeLikes;
  final _pending = <int>{};
  @override
  void initState() {
    super.initState();
    ChatApiService.socialChanges.addListener(_reload);
    _reload();
  }

  @override
  void dispose() {
    ChatApiService.socialChanges.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload({bool older = false}) async {
    final version = ++_revision;
    try {
      final data = await ChatApiService.request(
        'GET',
        '/api/posts',
        queryParameters: {
          'scope': _feedScope,
          if (older && _beforeId != null) 'before': '$_beforeId',
          if (older && _feedScope == 'popular' && _beforeLikes != null)
            'beforeLikes': '$_beforeLikes',
        },
      );
      if (!mounted || version != _revision) return;
      final rows = data['posts'] as List;
      final posts = rows.map((p) {
        final date = DateTime.parse(p['created']).toLocal();
        final dateText = MaterialLocalizations.of(context)
            .formatShortDate(date);
        final time = TimeOfDay.fromDateTime(date).format(context);
        return _FeedPost(
            id: p['id'],
            userId: p['author'],
            avatar: p['avatar'],
            author: p['name'],
            time: '$dateText · $time',
            text: p['body'],
            likes: p['likes'],
            commentsCount: p['comments'],
            shares: 0,
            imageUrl: null,
            imageAspectRatio: 1.5,
            isFromFollowing: p['subscribed'] == 1,
          )
          ..isLiked = p['liked'] == 1
          ..isSaved = p['saved'] == 1;
      }).toList();
      setState(() {
        _loading = false;
        _more = rows.length == 50;
        if (!older) _posts.clear();
        _beforeId = posts.isEmpty ? null : posts.last.id;
        _beforeLikes = posts.isEmpty ? null : posts.last.likes;
        final ids = _posts.map((post) => post.id).toSet();
        _posts.addAll(posts.where((post) => ids.add(post.id)));
      });
    } catch (_) {
      if (mounted && version == _revision) {
        setState(() => _loading = false);
        _showNotice(_t('profileNetworkError'));
      }
    }
  }

  Future<void> _react(_FeedPost post, String kind) async {
    if (!_pending.add(post.id)) return;
    final enabled = kind == 'like'
        ? !post.isLiked
        : kind == 'save'
        ? !post.isSaved
        : true;
    try {
      await ChatApiService.request(
        'PUT',
        '/api/posts/${post.id}/$kind',
        body: {'enabled': enabled},
      );
      if (!mounted) return;
      setState(() {
        if (kind == 'like') {
          post.isLiked = enabled;
          post.likes += enabled ? 1 : -1;
        }
        if (kind == 'save') {
          post.isSaved = enabled;
          if (!enabled && _feedScope == 'saved') {
            _posts.removeWhere((item) => item.id == post.id);
          }
        }
        if (kind == 'hide') _posts.remove(post);
      });
      if (kind != 'like') {
        _showNotice(
          _t(
            kind == 'hide'
                ? 'feedHidden'
                : enabled
                ? 'feedSaved'
                : 'feedRemovedSaved',
          ),
        );
      }
    } catch (_) {
      if (mounted) _showNotice(_t('profileNetworkError'));
    } finally {
      _pending.remove(post.id);
    }
  }

  final List<_FeedPost> _posts = [];

  AppLocalizations get _l10n => AppLocalizations.of(context);

  String _t(String key) => _l10n.text(key);

  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  Color get _background =>
      _isDark ? AppColors.darkBackground : AppColors.lightBackground;

  Color get _secondarySurface =>
      _isDark ? AppColors.darkField : AppColors.lightField;

  Color get _primaryText => _isDark ? AppColors.darkText : AppColors.lightText;

  Color get _secondaryText =>
      _isDark ? AppColors.darkSecondaryText : AppColors.lightSecondaryText;

  Color get _divider => _isDark ? AppColors.darkBorder : AppColors.lightBorder;

  List<_FeedPost> get _visiblePosts {
    final result = _posts.where((post) {
      if (_feedScope == 'saved') return post.isSaved;
      if (_feedScope == 'following') {
        return post.isFromFollowing;
      }

      return true;
    }).toList();

    if (_feedScope == 'popular') {
      result.sort((a, b) => b.likes.compareTo(a.likes));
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
          Positioned.fill(child: BingoBackgroundPattern(isDark: _isDark)),
          Column(
            children: [
              Container(
                width: double.infinity,
                color: _isDark ? AppColors.darkBar : AppColors.lightSurface,
                child: SafeArea(
                  bottom: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildHeader(),
                      _buildStories(),
                      Divider(height: 1, color: _divider),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: SafeArea(
                  top: false,
                  bottom: false,
                  child: RefreshIndicator(
                    onRefresh: _reload,
                    child: _buildFeed(),
                  ),
                ),
              ),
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
          child: Icon(icon, size: responsive.s(23), color: _primaryText),
        ),
      ),
    );
  }

  // ============================================================
  // FEED
  // ============================================================

  Widget _buildFeed() {
    final posts = _visiblePosts;

    if (_loading) return const Center(child: CircularProgressIndicator());
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: posts.length + 1,
      padding: const EdgeInsets.only(bottom: 16),
      itemBuilder: (_, index) {
        if (index < posts.length) return _buildPost(posts[index]);
        return Column(
          children: [
            if (posts.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 50,
                  horizontal: 20,
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.dynamic_feed_outlined,
                      size: 40,
                      color: _secondaryText,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _t('feedEmptyTitle'),
                      style: TextStyle(
                        color: _primaryText,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      _t('feedEmptyText'),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: _secondaryText),
                    ),
                  ],
                ),
              ),
            if (_more)
              TextButton(
                onPressed: () => _reload(older: true),
                child: Text(_t('morePosts')),
              ),
          ],
        );
      },
    );
  }

  // STORIES
  // ============================================================

  Widget _buildStories() {
    return SizedBox(
      height:
          Responsive(context).s(65) +
          MediaQuery.textScalerOf(context).scale(23) +
          18,
      child: ListView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(13, 5, 13, 7),
        children: [
          _buildStory(
            name: _t('feedStoryMine'),
            initials: _initialOf(widget.nickname),
            color: _isDark
                ? AppColors.darkRaised
                : AppColors.lightSecondaryText,
            isMine: true,
            onTap: () {
              _showNotice(_t('feedStoryCreateUnavailable'));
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
                                  ? AppColors.lightBorder
                                  : AppColors.lightSecondaryText),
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
                          color: AppColors.lightSurface,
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
                              ? AppColors.darkText
                              : AppColors.darkField,
                          shape: BoxShape.circle,
                          border: Border.all(color: _background, width: 1.5),
                        ),
                        child: Icon(
                          Icons.add_rounded,
                          size: responsive.s(16),
                          color: _isDark
                              ? AppColors.shadow
                              : AppColors.lightSurface,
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
              AnimatedTap(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PublicProfileScreen(
                      userId: post.userId,
                      fallbackName: post.author,
                    ),
                  ),
                ),
                child: UserAvatar(
                  name: post.author,
                  imageUrl: post.avatar,
                  size: responsive.s(38),
                ),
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
        if (post.imageUrl != null && post.imageUrl!.isNotEmpty)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: responsive.s(14)),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(responsive.s(13)),
              child: AspectRatio(
                aspectRatio: post.imageAspectRatio,
                child: Image.network(
                  post.imageUrl!,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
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
                color: _primaryText,
                onTap: () => _react(post, 'like'),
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
                  Clipboard.setData(ClipboardData(text: post.text));
                  _showNotice(_t('copied'));
                },
              ),
              const Spacer(),
              AnimatedTap(
                onTap: () => _react(post, 'save'),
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
        Divider(height: 1, color: _divider),
      ],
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
        padding: EdgeInsets.symmetric(horizontal: responsive.s(10)),
        decoration: BoxDecoration(
          color: _secondarySurface,
          borderRadius: BorderRadius.circular(25),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color ?? _primaryText, size: responsive.s(18)),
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
      _NavItem(Icons.chat_bubble_outline_rounded, _t('feedTabChats')),
      _NavItem(Icons.person_outline_rounded, _t('feedTabProfile')),
    ];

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
                padding: EdgeInsets.symmetric(vertical: responsive.s(3)),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      items[index].icon,
                      size: responsive.s(23),
                      color: selected ? _primaryText : _secondaryText,
                    ),
                    SizedBox(height: responsive.s(4)),
                    Text(
                      items[index].label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: responsive.s(11.5),
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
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
        }),
      ),
    );
  }

  // ============================================================
  // MAIN TAB NAVIGATION
  // ============================================================

  Future<void> _openCommunitiesScreen() {
    return MainTabNavigation.switchTo(context, const CommunitiesScreen());
  }

  Future<void> _openChatsScreen() {
    return MainTabNavigation.switchTo(context, const ChatsScreen());
  }

  Future<void> _openProfileScreen() {
    return MainTabNavigation.switchTo(
      context,
      ProfileScreen(profile: ProfileData(nickname: widget.nickname)),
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
          value: 'saved',
          label: _t('feedScopeSaved'),
          icon: Icons.bookmark_outline_rounded,
          selected: _feedScope == 'saved',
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

    if (result == _feedScope) return;
    setState(() {
      _feedScope = result;
      _loading = true;
      _more = false;
      _posts.clear();
    });
    await _reload();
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
          label: post.isSaved ? _t('feedRemoveSaved') : _t('feedSave'),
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
        await _react(post, 'save');
        break;
      case 'hide':
        await _react(post, 'hide');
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
      backgroundColor: AppColors.clear,
      barrierColor: AppColors.scrim,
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
        pageBuilder: (context, animation, secondaryAnimation) {
          return const CreatePostScreen();
        },
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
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

    try {
      await ChatApiService.request('POST', '/api/posts', body: {'body': text});
      if (!mounted) return;
      setState(() => _feedScope = 'home');
      ChatApiService.socialChanges.value++;
    } catch (_) {
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(_t('publishFailed')),
          content: SingleChildScrollView(child: SelectableText(text)),
          actions: [
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: text));
                Navigator.pop(c);
              },
              child: Text(_t('copyText')),
            ),
          ],
        ),
      );
    }
  }

  // COMMENTS
  // ============================================================

  Future<void> _showComments(_FeedPost post) async {
    try {
      final response = await ChatApiService.request(
        'GET',
        '/api/posts/${post.id}/comments',
      );
      if (!mounted) return;
      post.comments
        ..clear()
        ..addAll(
          (response['comments'] as List).map(
            (e) => "${e['name']} · ${e['body']}",
          ),
        );
    } catch (_) {
      if (mounted) _showNotice(_t('profileNetworkError'));
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.clear,
      barrierColor: AppColors.scrim,
      builder: (_) {
        return _CommentsSheet(
          l10n: _l10n,
          isDark: _isDark,
          initialComments: List<String>.from(post.comments),
          onSend: (text) async {
            await ChatApiService.request(
              'POST',
              '/api/posts/${post.id}/comments',
              body: {'body': text},
            );
            if (!mounted) return;

            setState(() {
              post.comments.add('${widget.nickname}: $text');

              post.commentsCount += 1;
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
      backgroundColor: AppColors.clear,
      barrierColor: AppColors.scrim,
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
        pageBuilder: (context, animation, secondaryAnimation) {
          return LogoutScreen(onLogout: widget.onLogout);
        },
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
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
            style: const TextStyle(fontFamily: 'Montserrat'),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _isDark
              ? AppColors.darkBorder
              : AppColors.lightPrimary,
        ),
      );
  }

  String _initialOf(String value) {
    final trimmed = value.trim();

    if (trimmed.isEmpty) return '?';

    return String.fromCharCode(trimmed.runes.first).toUpperCase();
  }

  String _formatCount(int value) {
    if (value >= 1000) {
      final formatted = (value / 1000).toStringAsFixed(value >= 10000 ? 0 : 1);

      final decimalSeparator = _l10n.locale.languageCode == 'en' ? '.' : ',';

      return '${formatted.replaceAll('.', decimalSeparator)}K';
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

  const _NavItem(this.icon, this.label);
}

class _FeedPost {
  final String author;
  final int id, userId;
  final String? avatar;
  final String time;
  final String text;

  final String? imageUrl;
  final double imageAspectRatio;

  final List<String> comments = [];

  final bool isFromFollowing;

  int likes;
  int commentsCount;
  int shares;

  bool isLiked = false;
  bool isSaved = false;

  _FeedPost({
    required this.author,
    required this.id,
    required this.userId,
    required this.avatar,
    required this.time,
    required this.text,
    required this.likes,
    required this.commentsCount,
    required this.shares,
    required this.imageUrl,
    required this.imageAspectRatio,

    required this.isFromFollowing,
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
    required this.title,
    required this.actions,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final background = isDark ? AppColors.darkSurface : AppColors.lightSurface;

    final rowBackground = isDark ? AppColors.darkField : AppColors.lightField;

    final primary = isDark ? AppColors.darkText : AppColors.lightText;

    final secondary = isDark
        ? AppColors.darkSecondaryText
        : AppColors.lightSecondaryText;

    return Container(
      decoration: BoxDecoration(
        color: background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(17, 11, 17, 17),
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
                padding: const EdgeInsets.symmetric(horizontal: 5),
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
                    Navigator.of(context).pop(action.value);
                  },
                  borderRadius: BorderRadius.circular(17),
                  child: Container(
                    height: 53,
                    padding: const EdgeInsets.symmetric(horizontal: 15),
                    decoration: BoxDecoration(
                      color: rowBackground,
                      borderRadius: BorderRadius.circular(17),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          action.icon,
                          size: 21,
                          color: action.destructive ? AppColors.error : primary,
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Text(
                            action.label,
                            style: TextStyle(
                              fontFamily: 'Montserrat',
                              color: action.destructive
                                  ? AppColors.error
                                  : primary,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        if (action.selected)
                          Icon(Icons.check_rounded, color: primary, size: 20),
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
  final Future<void> Function(String) onSend;

  const _CommentsSheet({
    required this.l10n,
    required this.isDark,
    required this.initialComments,
    required this.onSend,
  });

  @override
  State<_CommentsSheet> createState() => _CommentsSheetState();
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

  bool _pending = false;
  Future<void> _send() async {
    final draft = _controller.text, value = draft.trim();
    if (value.isEmpty || _pending) return;
    if (value.length > 5000) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.l10n.text('commentTooLong'))),
      );
      return;
    }
    _pending = true;
    try {
      await widget.onSend(value);
      if (!mounted) return;
      setState(() => _comments.add(value));
      if (_controller.text == draft) _controller.clear();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(widget.l10n.text('profileNetworkError'))),
        );
      }
    } finally {
      _pending = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final background = widget.isDark
        ? AppColors.darkSurface
        : AppColors.lightSurface;

    final fieldBackground = widget.isDark
        ? AppColors.darkField
        : AppColors.lightField;

    final primary = widget.isDark ? AppColors.darkText : AppColors.lightText;

    final secondary = widget.isDark
        ? AppColors.darkSecondaryText
        : AppColors.lightSecondaryText;

    return Container(
      height: MediaQuery.sizeOf(context).height * 0.64,
      decoration: BoxDecoration(
        color: background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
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
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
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
                      maxLength: 5000,
                      textCapitalization: TextCapitalization.sentences,
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 12,
                        color: primary,
                      ),
                      decoration: InputDecoration(
                        hintText: widget.l10n.text('feedCommentHint'),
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
                      child: Icon(Icons.send_rounded, color: primary, size: 19),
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
    final background = isDark ? AppColors.darkSurface : AppColors.lightSurface;

    final primary = isDark ? AppColors.darkText : AppColors.lightText;

    final secondary = isDark
        ? AppColors.darkSecondaryText
        : AppColors.lightSecondaryText;

    return Container(
      decoration: BoxDecoration(
        color: background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(25, 12, 25, 30),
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
                  color: isDark ? AppColors.darkField : AppColors.lightField,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 29, color: primary),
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
