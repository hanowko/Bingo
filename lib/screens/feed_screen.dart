import '../widgets/bingo_actions.dart';
import '../widgets/post_card.dart';
import '../widgets/bingo_ui.dart';
import '../services/session_store.dart';
import '../core/theme/app_colors.dart';
import '../services/chat_api_service.dart';
import '../widgets/user_avatar.dart';

import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

import '../core/utils/animated_tap.dart';

import '../core/utils/responsive.dart';
import '../l10n/app_localizations.dart';
import '../widgets/bingo_background_pattern.dart';

import 'create_post_screen.dart';

import 'settings_screen.dart';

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
  bool _loading = true,
      _more = false,
      _loadFailed = false,
      _loadingOlder = false;
  int? _beforeId, _beforeLikes;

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
    if (older && (_loadingOlder || !_more)) return;
    setState(() => _loadingOlder = older);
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
      final posts = rows.map((p) => BingoPost.fromRow(context, p)).toList();
      setState(() {
        _loading = false;
        _loadFailed = false;
        _loadingOlder = false;
        _more = rows.length == 50;
        if (!older) _posts.clear();
        _beforeId = posts.isEmpty ? null : posts.last.id;
        _beforeLikes = posts.isEmpty ? null : posts.last.likes;
        final ids = _posts.map((post) => post.id).toSet();
        _posts.addAll(posts.where((post) => ids.add(post.id)));
      });
    } catch (_) {
      if (mounted && version == _revision) {
        setState(() {
          _loading = false;
          _loadingOlder = false;
          _loadFailed = true;
        });
        _showNotice(_t('profileNetworkError'));
      }
    }
  }

  final List<BingoPost> _posts = [];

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

  List<BingoPost> get _visiblePosts {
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
    final title = switch (_feedScope) {
      'popular' => _t('feedScopePopular'),
      'following' => _t('feedScopeFollowing'),
      'saved' => _t('feedScopeSaved'),
      _ => 'Bingo',
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(17, 8, 14, 9),
      child: Row(
        children: [
          Expanded(
            child: AnimatedTap(
              onTap: _showFeedOptions,
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: _feedScope == 'home' ? 28 : 21,
                        letterSpacing: -.8,
                        color: _primaryText,
                      ),
                    ),
                  ),
                  const Icon(Icons.keyboard_arrow_down_rounded),
                ],
              ),
            ),
          ),
          _headerButton(
            icon: Icons.notifications_none_rounded,
            tooltip: _t('feedNotificationsTooltip'),
            onTap: _showNotifications,
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            onPressed: _showCreatePost,
            tooltip: _t('feedCreatePostTooltip'),
            icon: const Icon(Icons.add_rounded),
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
        if (index < posts.length) {
          return PostCard(posts[index], key: ValueKey(posts[index].id));
        }
        return Column(
          children: [
            if (posts.isEmpty && _loadFailed)
              Padding(
                padding: const EdgeInsets.only(top: 60),
                child: FilledButton.tonalIcon(
                  onPressed: _reload,
                  icon: const Icon(Icons.refresh),
                  label: Text(_t('chatsRetry')),
                ),
              )
            else if (posts.isEmpty)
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
                      _t(
                        _feedScope == 'saved'
                            ? 'bingoSavedTitle'
                            : _feedScope == 'following'
                            ? 'bingoFollowsTitle'
                            : 'feedEmptyTitle',
                      ),
                      style: TextStyle(
                        color: _primaryText,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      _t(
                        _feedScope == 'saved'
                            ? 'bingoSavedHelp'
                            : _feedScope == 'following'
                            ? 'bingoFollowsHelp'
                            : 'feedEmptyText',
                      ),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: _secondaryText),
                    ),
                  ],
                ),
              ),
            if (_more)
              TextButton(
                onPressed: _loadingOlder ? null : () => _reload(older: true),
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

            isMine: true,
            onTap: () {
              unavailable(context);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStory({
    required String name,

    required VoidCallback onTap,
    bool isMine = false,
  }) {
    final responsive = Responsive(context);

    return SizedBox(
      width: responsive.s(105),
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
                    child: ValueListenableBuilder<String?>(
                      valueListenable: SessionStore.avatar,
                      builder: (_, url, _) => UserAvatar(
                        name: widget.nickname,
                        imageUrl: url,
                        size: responsive.s(51),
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
                          color: Theme.of(context).colorScheme.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: _background, width: 1.5),
                        ),
                        child: Icon(
                          Icons.add_rounded,
                          size: responsive.s(16),
                          color: Theme.of(context).colorScheme.onPrimary,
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
                fontSize: 12,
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

  // ============================================================
  // FEED SELECTOR
  // ============================================================

  Future<void> _showFeedOptions() async {
    final result = await _showActionSheet(
      title: _t('feedChoose'),
      actions: [
        BingoAction(
          value: 'home',
          label: _t('feedScopeHome'),
          icon: Icons.home_outlined,
          selected: _feedScope == 'home',
        ),
        BingoAction(
          value: 'following',
          label: _t('feedScopeFollowing'),
          icon: Icons.people_outline_rounded,
          selected: _feedScope == 'following',
        ),
        BingoAction(
          value: 'popular',
          label: _t('feedScopePopular'),
          icon: Icons.trending_up_rounded,
          selected: _feedScope == 'popular',
        ),
        BingoAction(
          value: 'saved',
          label: _t('feedScopeSaved'),
          icon: Icons.bookmark_outline_rounded,
          selected: _feedScope == 'saved',
        ),
        BingoAction(
          value: 'settings',
          label: _t('bingoSettings'),
          icon: Icons.settings_outlined,
        ),
      ],
    );

    if (!mounted || result == null) return;
    if (result == 'settings') {
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => SettingsHub(onLogout: widget.onLogout),
        ),
      );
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

  Future<String?> _showActionSheet({
    required String title,
    required List<BingoAction> actions,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.clear,
      barrierColor: AppColors.scrim,
      builder: (sheetContext) {
        return BingoActionSheet(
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

  void _showNotifications() => unavailable(context);

  // ============================================================
  // NOTICES
  // ============================================================

  void _showNotice(String message) {
    bingoNotice(context, message);
  }
}
