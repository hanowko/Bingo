import 'package:flutter/services.dart';

import '../services/chat_api_service.dart';
import '../core/theme/app_colors.dart';
import 'chat_conversation_screen.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/utils/animated_tap.dart';
import '../core/utils/main_tab_navigation.dart';
import '../core/utils/responsive.dart';
import '../l10n/app_localizations.dart';
import '../services/api_service.dart';
import '../services/profile_api_service.dart';
import '../services/session_store.dart';
import '../widgets/bingo_background_pattern.dart';

import 'chats_screen.dart';
import 'communities_screen.dart';

class ProfileData {
  final String nickname;
  final String? username;
  final String? bio;
  final String? avatarUrl;
  final String? coverUrl;
  final bool isVerified;
  final bool isDeveloper;
  final int? publicationsCount;
  final int? friendsCount;
  final int? subscriptionsCount;
  final List<ProfilePost> posts;
  final List<ProfilePost> taggedPosts;

  const ProfileData({
    required this.nickname,
    this.username,
    this.bio,
    this.avatarUrl,
    this.coverUrl,
    this.isVerified = false,
    this.isDeveloper = false,
    this.publicationsCount,
    this.friendsCount,
    this.subscriptionsCount,
    this.posts = const [],
    this.taggedPosts = const [],
  });
}

class ProfilePost {
  final String id;
  final String imageUrl;
  final String? caption;

  const ProfilePost({required this.id, required this.imageUrl, this.caption});
}

class ProfileScreen extends StatefulWidget {
  final ProfileData profile;
  final int? userId;
  final bool fromChat;

  const ProfileScreen({
    super.key,
    required this.profile,
    this.userId,
    this.fromChat = false,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ImagePicker _picker = ImagePicker();

  late ProfileData _profile;

  bool _showTagged = false,
      _busy = false,
      _following = false,
      _own = false,
      _failed = false,
      _ready = false;
  bool get _public => widget.userId != null;
  List<Map<String, dynamic>> _texts = [];
  int _revision = 0;
  bool _morePosts = false, _loadingPosts = false;
  String? _author;

  Future<void> _loadMorePosts() async {
    if (_loadingPosts || !_morePosts || _texts.isEmpty || _author == null) {
      return;
    }
    final stamp = _revision;
    setState(() => _loadingPosts = true);
    try {
      final result = await ChatApiService.request(
        'GET',
        '/api/posts',
        queryParameters: {
          'author': _author!,
          'before': _texts.last['id'].toString(),
        },
      );
      if (!mounted || stamp != _revision) return;
      final rows = (result['posts'] as List).cast<Map<String, dynamic>>();
      setState(() {
        _texts = [..._texts, ...rows];
        _morePosts = rows.length == 50;
      });
    } catch (error) {
      if (mounted && stamp == _revision) _showNotice(_profileErrorText(error));
    } finally {
      if (mounted) setState(() => _loadingPosts = false);
    }
  }

  @override
  void dispose() {
    ChatApiService.socialChanges.removeListener(_loadProfile);
    super.dispose();
  }

  Future<void> _follow() async {
    if (_busy || !_ready) return;
    setState(() => _busy = true);
    try {
      final data = await ChatApiService.request(
        'PUT',
        '/api/users/${widget.userId}/follow',
        body: {'enabled': !_following},
      );
      if (!mounted) return;
      setState(() => _following = data['subscribed'] == true);
      ChatApiService.socialChanges.value++;
    } catch (e) {
      if (mounted) _showNotice(_profileErrorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _write() async {
    if (widget.fromChat) {
      Navigator.pop(context);
      return;
    }
    if (_busy || !_ready) return;
    setState(() => _busy = true);
    try {
      final (me, id, socket) = await (
        ApiService.getCurrentUser(),
        ChatApiService.createConversation(widget.userId!),
        ChatApiService.socket(),
      ).wait;
      if (!mounted) return;
      final chat = ChatConversation(
        id: id,
        peerUserId: widget.userId,
        peerDisplayName: _profile.nickname,
        peerUsername: _profile.username ?? '',
        peerAvatarUrl: _profile.avatarUrl,
        lastMessage: '',
        createdAt: null,
        lastMessageAt: null,
      );
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatConversationScreen(
            conversation: chat,
            currentUserId: me['user']['id'],
            socket: socket,
          ),
        ),
      );
    } catch (e) {
      if (mounted) _showNotice(_profileErrorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _actions() {
    if (_failed) {
      return TextButton.icon(
        onPressed: _loadProfile,
        icon: const Icon(Icons.refresh),
        label: Text(_t('chatsRetry')),
      );
    }
    if (!_ready) return const LinearProgressIndicator();
    if (_own) return const SizedBox.shrink();
    return Row(
      children: [
        for (final follow in [true, false]) ...[
          if (!follow) const SizedBox(width: 9),
          Expanded(
            child: AnimatedTap(
              onTap: _busy
                  ? null
                  : follow
                  ? _follow
                  : _write,
              borderRadius: BorderRadius.circular(15),
              child: Container(
                height: 46,
                decoration: BoxDecoration(
                  gradient: follow && !_following
                      ? AppColors.accentGradient
                      : null,
                  color: _secondarySurface,
                  borderRadius: BorderRadius.circular(15),
                ),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    children: [
                      Icon(
                        follow
                            ? (_following
                                  ? Icons.check_rounded
                                  : Icons.person_add_alt_1_rounded)
                            : Icons.chat_bubble_outline_rounded,
                        size: 17,
                        color: follow && !_following
                            ? AppColors.onAccent
                            : _primaryText,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _t(
                          follow
                              ? (_following ? 'unfollow' : 'follow')
                              : 'writeUser',
                        ),
                        style: TextStyle(
                          color: follow && !_following
                              ? AppColors.onAccent
                              : _primaryText,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  bool _uploadingAvatar = false;
  bool _uploadingCover = false;

  AppLocalizations get _l10n => AppLocalizations.of(context);

  String _t(String key) => _l10n.text(key);

  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  Color get _background =>
      _isDark ? AppColors.darkBackground : AppColors.lightBackground;

  Color get _surface =>
      _isDark ? AppColors.darkSurface : AppColors.lightSurface;

  Color get _secondarySurface =>
      _isDark ? AppColors.darkField : AppColors.lightField;

  Color get _primaryText => _isDark ? AppColors.darkText : AppColors.lightText;

  Color get _secondaryText =>
      _isDark ? AppColors.darkSecondaryText : AppColors.lightSecondaryText;

  Color get _divider => _isDark ? AppColors.darkBorder : AppColors.lightBorder;

  List<ProfilePost> get _visiblePosts =>
      _showTagged ? _profile.taggedPosts : _profile.posts;

  @override
  void initState() {
    super.initState();

    _profile = widget.profile;
    ChatApiService.socialChanges.addListener(_loadProfile);

    unawaited(_loadProfile());
  }

  Future<void> _loadProfile() async {
    final stamp = ++_revision;
    try {
      final user = _public
          ? await ChatApiService.getUserProfile(widget.userId!)
          : await ProfileApiService.getCurrentProfile();
      if (!mounted || stamp != _revision) return;
      setState(() {
        _profile = _profileFromUser(user);
        _own = user['own'] == true;
        _following = user['subscribed'] == true;
        _failed = false;
        _ready = true;
      });
      if (!_public) await _syncSessionName(user);
      if (!mounted || stamp != _revision) return;
      final data = await ChatApiService.request(
        'GET',
        '/api/posts',
        queryParameters: {'author': user['id'].toString()},
      );
      if (mounted && stamp == _revision) {
        setState(() {
          _texts = (data['posts'] as List).cast<Map<String, dynamic>>();
          _author = user['id'].toString();
          _morePosts = _texts.length == 50;
        });
      }
    } catch (error) {
      if (mounted && stamp == _revision) {
        setState(() => _failed = true);
        _showNotice(_profileErrorText(error));
      }
    }
  }

  Future<void> _syncSessionName(Map<String, dynamic> user) async {
    final value = user['displayName'] ?? user['display_name'];

    if (value is! String || value.trim().isEmpty) return;

    try {
      await SessionStore.saveNickname(value.trim());
    } catch (_) {
      // Локальное имя не должно отменять уже сохранённый серверный профиль.
    }
  }

  ProfileData _profileFromUser(Map<String, dynamic> user) {
    final displayName = user['displayName'] ?? user['display_name'];
    final username = user['username'];
    final bio = user['bio'];

    return ProfileData(
      nickname: displayName is String && displayName.trim().isNotEmpty
          ? displayName.trim()
          : _profile.nickname,
      username: username is String && username.trim().isNotEmpty
          ? username.trim()
          : _profile.username,
      bio: bio is String && bio.trim().isNotEmpty ? bio.trim() : null,
      avatarUrl: ProfileApiService.resolveMediaUrl(
        user['avatarUrl'] ?? user['avatar_url'],
      ),
      coverUrl: ProfileApiService.resolveMediaUrl(
        user['coverUrl'] ?? user['cover_url'],
      ),
      isVerified: user['isVerified'] == true,
      isDeveloper: user['isDeveloper'] == true,
      publicationsCount: user['publications'] ?? _profile.publicationsCount,
      friendsCount: user['followers'] ?? _profile.friendsCount,
      subscriptionsCount: user['following'] ?? _profile.subscriptionsCount,
      posts: _profile.posts,
      taggedPosts: _profile.taggedPosts,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: Stack(
        children: [
          Positioned.fill(child: BingoBackgroundPattern(isDark: _isDark)),
          Column(
            children: [
              SafeArea(bottom: false, child: _buildTopBar()),
              Expanded(child: _buildContent()),
              if (!_public)
                SafeArea(top: false, child: _buildBottomNavigation()),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // TOP BAR
  // ============================================================

  Widget _buildTopBar() {
    final r = Responsive(context);

    return Container(
      color: _isDark ? AppColors.darkBar : AppColors.lightSurface,
      padding: EdgeInsets.fromLTRB(r.s(10), r.s(4), r.s(10), r.s(5)),
      child: Row(
        children: [
          AnimatedTap(
            onTap: () {
              if (_public) {
                Navigator.of(context).maybePop();
              } else {
                MainTabNavigation.goHome(context);
              }
            },
            borderRadius: BorderRadius.circular(30),
            child: SizedBox(
              width: r.s(43),
              height: r.s(43),
              child: Icon(
                Icons.arrow_back_rounded,
                color: _primaryText,
                size: r.s(22),
              ),
            ),
          ),
          Expanded(
            child: Text(
              _t('profileTitle'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Montserrat',
                color: _primaryText,
                fontSize: r.s(16),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          IconButton(
            onPressed: !_ready
                ? null
                : () async {
                    await Clipboard.setData(
                      ClipboardData(text: '@${_profile.username}'),
                    );
                    if (mounted) _showNotice(_t('copied'));
                  },
            icon: const Icon(Icons.copy_rounded),
            tooltip: _t('copyName'),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(child: _buildProfileSummary()),
        SliverToBoxAdapter(child: _buildTabs()),
        if (!_showTagged && _texts.isNotEmpty)
          SliverList.builder(
            itemCount: _texts.length,
            itemBuilder: (_, i) {
              final post = _texts[i];
              final date = DateTime.parse(post['created']).toLocal();
              return Container(
                margin: const EdgeInsets.fromLTRB(15, 9, 15, 0),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _surface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      MaterialLocalizations.of(context).formatMediumDate(date),
                      style: TextStyle(color: _secondaryText, fontSize: 11),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      post['body'],
                      style: TextStyle(color: _primaryText, fontSize: 14),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '♡  ${post['likes']}     ·     ${_t('postReplies')}  ${post['comments']}',
                      style: TextStyle(color: _secondaryText, fontSize: 12),
                    ),
                  ],
                ),
              );
            },
          )
        else if (_visiblePosts.isEmpty)
          SliverToBoxAdapter(child: _buildEmptyState())
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(3, 3, 3, 12),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 3,
                crossAxisSpacing: 3,
              ),
              delegate: SliverChildBuilderDelegate((context, index) {
                return _buildPostTile(_visiblePosts[index]);
              }, childCount: _visiblePosts.length),
            ),
          ),
        if (!_showTagged && _morePosts)
          SliverToBoxAdapter(
            child: TextButton(
              onPressed: _loadingPosts ? null : _loadMorePosts,
              child: Text(_t('morePosts')),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 15)),
      ],
    );
  }

  // ============================================================
  // PROFILE SUMMARY
  // ============================================================

  Widget _buildProfileSummary() {
    final r = Responsive(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: r.s(198),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                top: r.s(10),
                left: r.s(15),
                right: r.s(15),
                height: r.s(140),
                child: _buildCover(),
              ),
              Positioned(left: r.s(29), top: r.s(87), child: _buildAvatar()),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(r.s(17), r.s(3), r.s(17), 0),
          child: _public
              ? _actions()
              : Align(
                  alignment: Alignment.centerRight,
                  child: AnimatedTap(
                    onTap: _showProfileEditor,
                    borderRadius: BorderRadius.circular(13),
                    child: Container(
                      height: r.s(39),
                      padding: EdgeInsets.symmetric(horizontal: r.s(17)),
                      decoration: BoxDecoration(
                        color: _secondarySurface,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _t('profileEditButton'),
                        style: TextStyle(
                          fontFamily: 'Montserrat',
                          color: _primaryText,
                          fontSize: r.s(11),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(r.s(18), r.s(12), r.s(18), 0),
          child: Row(
            children: [
              Flexible(
                child: Text(
                  _profile.nickname,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    color: _primaryText,
                    fontSize: r.s(19),
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
              if (_profile.isVerified) ...[
                SizedBox(width: r.s(5)),
                Tooltip(
                  message: _t('profileVerifiedTooltip'),
                  child: Icon(
                    Icons.verified_rounded,
                    color: _secondaryText,
                    size: r.s(18),
                  ),
                ),
              ],
              if (_profile.isDeveloper) ...[
                SizedBox(width: r.s(5)),
                Tooltip(
                  message: _t('profileDeveloperTooltip'),
                  child: Icon(
                    Icons.verified_rounded,
                    color: _secondaryText,
                    size: r.s(18),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (_hasText(_profile.username))
          Padding(
            padding: EdgeInsets.fromLTRB(r.s(18), r.s(4), r.s(18), 0),
            child: Text(
              '@${_profile.username!.replaceFirst('@', '')}',
              style: TextStyle(
                fontFamily: 'Montserrat',
                color: _secondaryText,
                fontSize: r.s(11),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        if (_hasText(_profile.bio))
          Padding(
            padding: EdgeInsets.fromLTRB(r.s(18), r.s(9), r.s(18), 0),
            child: Text(
              _profile.bio!,
              style: TextStyle(
                fontFamily: 'Montserrat',
                color: _primaryText,
                fontSize: r.s(12),
                height: 1.45,
              ),
            ),
          ),
        SizedBox(height: r.s(16)),
        _buildStatistics(),
        SizedBox(height: r.s(10)),
      ],
    );
  }

  bool _hasText(String? value) {
    return value != null && value.trim().isNotEmpty;
  }

  // ============================================================
  // COVER
  // ============================================================

  Widget _buildCover() {
    return GestureDetector(
      onTap: _public || _uploadingCover
          ? null
          : () => _pickAndUploadImage('cover'),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_hasText(_profile.coverUrl))
              Image.network(
                _profile.coverUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _buildCoverFallback(),
                loadingBuilder: (_, child, progress) {
                  return progress == null ? child : _buildCoverFallback();
                },
              )
            else
              _buildCoverFallback(),
            if (!_public)
              Positioned(
                right: 10,
                top: 10,
                child: _imageEditControl(_uploadingCover),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCoverFallback() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.darkRaised,
            AppColors.darkField,
            AppColors.darkSurface,
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -25,
            top: -50,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.lightSurface.withValues(alpha: 0.045),
              ),
            ),
          ),
          Positioned(
            right: 65,
            bottom: -70,
            child: Container(
              width: 145,
              height: 145,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.lightSurface.withValues(alpha: 0.035),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // AVATAR
  // ============================================================

  Widget _buildAvatar() {
    final r = Responsive(context);

    return GestureDetector(
      onTap: _public || _uploadingAvatar
          ? null
          : () => _pickAndUploadImage('avatar'),
      child: Container(
        width: r.s(105),
        height: r.s(105),
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: _surface,
          shape: BoxShape.circle,
          border: Border.all(color: _surface, width: 2),
        ),
        child: ClipOval(
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_hasText(_profile.avatarUrl))
                Image.network(
                  _profile.avatarUrl!,
                  cacheWidth: 320,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) {
                      return child;
                    }

                    return _buildAvatarFallback();
                  },
                  errorBuilder: (_, _, _) => _buildAvatarFallback(),
                )
              else
                _buildAvatarFallback(),
              if (!_public)
                Align(
                  alignment: Alignment.bottomRight,
                  child: Padding(
                    padding: const EdgeInsets.all(3),
                    child: _imageEditControl(_uploadingAvatar, compact: true),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _imageEditControl(bool loading, {bool compact = false}) {
    return Container(
      width: compact ? 25 : 31,
      height: compact ? 25 : 31,
      decoration: BoxDecoration(
        color: AppColors.shadow.withValues(alpha: 0.58),
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.lightSurface.withValues(alpha: 0.3),
          width: 0.8,
        ),
      ),
      alignment: Alignment.center,
      child: loading
          ? const SizedBox(
              width: 13,
              height: 13,
              child: CircularProgressIndicator(
                strokeWidth: 1.7,
                color: AppColors.lightSurface,
              ),
            )
          : Icon(
              Icons.edit_rounded,
              size: compact ? 12 : 15,
              color: AppColors.lightSurface,
            ),
    );
  }

  Widget _buildAvatarFallback() {
    final r = Responsive(context);
    final value = _profile.nickname.trim();

    final initial = value.isEmpty
        ? '?'
        : String.fromCharCode(value.runes.first).toUpperCase();

    return Container(
      color: AppColors.darkRaised,
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          fontFamily: 'Montserrat',
          color: AppColors.lightSurface,
          fontSize: r.s(36),
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  // ============================================================
  // STATISTICS
  // ============================================================

  Widget _buildStatistics() {
    final publications = _profile.publicationsCount ?? _profile.posts.length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 5),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _divider, width: 0.7),
        ),
        child: Row(
          children: [
            Expanded(
              child: _buildStatistic(
                publications.toString(),
                _t('profilePublications'),
              ),
            ),
            _buildStatisticDivider(),
            Expanded(
              child: _buildStatistic(
                _profile.friendsCount?.toString() ?? '—',
                _t('followers'),
              ),
            ),
            _buildStatisticDivider(),
            Expanded(
              child: _buildStatistic(
                _profile.subscriptionsCount?.toString() ?? '—',
                _t('profileSubscriptions'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatistic(String value, String label) {
    final r = Responsive(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Montserrat',
            color: _primaryText,
            fontSize: r.s(17),
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Montserrat',
            color: _secondaryText,
            fontSize: r.s(11),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildStatisticDivider() {
    return Container(width: 1, height: 32, color: _divider);
  }

  // ============================================================
  // PROFILE TABS
  // ============================================================

  Widget _buildTabs() {
    final r = Responsive(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(r.s(15), r.s(12), r.s(15), 0),
      child: Row(
        children: [
          Expanded(
            child: _buildTab(_t('profilePostsTab'), !_showTagged, () {
              setState(() {
                _showTagged = false;
              });
            }),
          ),
          Expanded(
            child: _buildTab(_t('profileTaggedTab'), _showTagged, () {
              setState(() {
                _showTagged = true;
              });
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildTab(String label, bool selected, VoidCallback onTap) {
    final r = Responsive(context);

    return AnimatedTap(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: r.s(43),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? _primaryText : AppColors.clear,
              width: 2,
            ),
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'Montserrat',
            color: selected ? _primaryText : _secondaryText,
            fontSize: r.s(11),
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // POSTS
  // ============================================================

  Widget _buildPostTile(ProfilePost post) {
    if (post.imageUrl.trim().isEmpty) {
      return _buildPostPlaceholder();
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: Image.network(
        post.imageUrl,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, _, _) => _buildPostPlaceholder(),
        loadingBuilder: (_, child, progress) {
          return progress == null
              ? child
              : _buildPostPlaceholder(showLoader: true);
        },
      ),
    );
  }

  Widget _buildPostPlaceholder({bool showLoader = false}) {
    return Container(
      color: _secondarySurface,
      alignment: Alignment.center,
      child: showLoader
          ? SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: _secondaryText,
              ),
            )
          : Icon(
              Icons.image_not_supported_outlined,
              size: 25,
              color: _secondaryText,
            ),
    );
  }

  // ============================================================
  // EMPTY STATE
  // ============================================================

  Widget _buildEmptyState() {
    final r = Responsive(context);

    final title = _showTagged
        ? _t('profileEmptyTaggedTitle')
        : _t('profileEmptyPostsTitle');

    final description = _public
        ? _t('publicEmpty')
        : _showTagged
        ? _t('profileEmptyTaggedText')
        : _t('profileEmptyPostsText');

    return SizedBox(
      height: r.s(245),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 35),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: r.s(59),
                height: r.s(59),
                decoration: BoxDecoration(
                  color: _secondarySurface,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _showTagged
                      ? Icons.person_pin_outlined
                      : Icons.photo_library_outlined,
                  color: _secondaryText,
                  size: r.s(25),
                ),
              ),
              SizedBox(height: r.s(14)),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  color: _primaryText,
                  fontSize: r.s(13),
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: r.s(6)),
              Text(
                description,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  color: _secondaryText,
                  fontSize: r.s(10.5),
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // PROFILE EDITOR
  // ============================================================

  Future<void> _showProfileEditor() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.clear,
      builder: (_) => _ProfileEditorSheet(
        l10n: _l10n,
        isDark: _isDark,
        displayName: _profile.nickname,
        username: _profile.username ?? '',
        bio: _profile.bio ?? '',
        onPickAvatar: () => _pickAndUploadImage('avatar'),
        onPickCover: () => _pickAndUploadImage('cover'),
        onSave: _saveProfile,
      ),
    );
  }

  Future<bool> _saveProfile({
    required String displayName,
    required String username,
    required String bio,
  }) async {
    try {
      final user = await ProfileApiService.updateProfile(
        displayName: displayName,
        username: username,
        bio: bio,
      );

      if (!mounted) return false;
      await _syncSessionName(user);

      if (!mounted) return false;

      setState(() {
        _profile = _profileFromUser(user);
      });

      _showNotice(_t('profileSaved'));

      return true;
    } catch (error) {
      if (mounted) {
        _showNotice(_profileErrorText(error));
      }

      return false;
    }
  }

  // ============================================================
  // IMAGE UPLOAD
  // ============================================================

  Future<void> _pickAndUploadImage(String kind) async {
    final avatar = kind == 'avatar';

    if (_public || _uploadingAvatar || _uploadingCover) {
      return;
    }

    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: avatar ? 1400 : 2200,
        maxHeight: 1400,
      );

      if (picked == null || !mounted) return;

      final Uint8List bytes = await picked.readAsBytes();

      if (!mounted) return;
      if (bytes.length > 4 * 1024 * 1024) {
        _showNotice(_t('profileImageTooLarge'));
        return;
      }

      final mimeType = _mimeTypeFor(picked);

      if (mimeType == null) {
        _showNotice(_t('profileUnsupportedImage'));
        return;
      }

      if (mounted) {
        setState(() {
          if (avatar) {
            _uploadingAvatar = true;
          } else {
            _uploadingCover = true;
          }
        });
      }

      final user = await ProfileApiService.uploadImage(
        kind: kind,
        bytes: bytes,
        mimeType: mimeType,
      );

      if (!mounted) return;

      setState(() {
        _profile = _profileFromUser(user);
      });

      _showNotice(
        avatar ? _t('profileAvatarUpdated') : _t('profileCoverUpdated'),
      );
    } catch (error) {
      if (mounted) {
        _showNotice(_profileErrorText(error));
      }
    } finally {
      if (mounted) {
        setState(() {
          _uploadingAvatar = false;
          _uploadingCover = false;
        });
      }
    }
  }

  String? _mimeTypeFor(XFile file) {
    final provided = file.mimeType?.toLowerCase();

    if (provided == 'image/jpeg' ||
        provided == 'image/png' ||
        provided == 'image/webp') {
      return provided;
    }

    final name = file.name.toLowerCase();

    if (name.endsWith('.jpg') || name.endsWith('.jpeg')) {
      return 'image/jpeg';
    }

    if (name.endsWith('.png')) {
      return 'image/png';
    }

    if (name.endsWith('.webp')) {
      return 'image/webp';
    }

    return null;
  }

  // ============================================================
  // ERROR LOCALIZATION
  // ============================================================

  String _profileErrorText(Object error) {
    if (error is ApiException) {
      switch (error.code) {
        case 'USERNAME_TAKEN':
          return _t('profileUsernameTaken');

        case 'INVALID_NICKNAME':
          return _t('profileInvalidUsername');

        case 'INVALID_DISPLAY_NAME':
          return _t('profileInvalidDisplayName');

        case 'BIO_TOO_LONG':
          return _t('profileBioTooLong');

        case 'UNSUPPORTED_IMAGE_TYPE':
          return _t('profileUnsupportedImage');

        case 'IMAGE_TOO_LARGE':
          return _t('profileImageTooLarge');

        case 'INVALID_IMAGE':
          return _t('profileImageUnreadable');

        case 'REQUEST_TIMEOUT':
          return _t('profileRequestTimeout');

        case 'NETWORK_ERROR':
          return _t('profileNetworkError');

        default:
          return ApiService.errorMessage(
            error,
            english: _l10n.locale.languageCode == 'en',
          );
      }
    }

    return _t('profileUnexpectedError');
  }

  // ============================================================
  // MAIN TAB NAVIGATION
  // ============================================================

  VoidCallback? _navigationCallback(int index) {
    switch (index) {
      case 0:
        return () => MainTabNavigation.goHome(context);

      case 1:
        return _openCommunities;

      case 2:
        return _openChats;

      default:
        return null;
    }
  }

  void _openCommunities() {
    unawaited(MainTabNavigation.switchTo(context, const CommunitiesScreen()));
  }

  void _openChats() {
    unawaited(MainTabNavigation.switchTo(context, const ChatsScreen()));
  }

  // ============================================================
  // BOTTOM NAVIGATION
  // ============================================================

  Widget _buildBottomNavigation() {
    final r = Responsive(context);

    final items = [
      _ProfileNavItem(Icons.home_rounded, _t('feedTabFeed')),
      _ProfileNavItem(Icons.groups_rounded, _t('feedTabCommunities')),
      _ProfileNavItem(Icons.chat_bubble_outline_rounded, _t('feedTabChats')),
      _ProfileNavItem(Icons.person_rounded, _t('feedTabProfile')),
    ];

    return Container(
      decoration: BoxDecoration(
        color: _background.withValues(alpha: 0.97),
        border: Border(top: BorderSide(color: _divider, width: 0.7)),
      ),
      padding: EdgeInsets.fromLTRB(r.s(8), r.s(7), r.s(8), r.s(7)),
      child: Row(
        children: List.generate(items.length, (index) {
          final selected = index == 3;

          return Expanded(
            child: AnimatedTap(
              onTap: _navigationCallback(index),
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: r.s(3)),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      items[index].icon,
                      size: r.s(23),
                      color: selected ? _primaryText : _secondaryText,
                    ),
                    SizedBox(height: r.s(4)),
                    Text(
                      items[index].label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: r.s(11.5),
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: selected ? _primaryText : _secondaryText,
                      ),
                    ),
                    SizedBox(height: r.s(3)),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: selected ? r.s(27) : 0,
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
  // NOTICE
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
}

class _ProfileNavItem {
  final IconData icon;
  final String label;

  const _ProfileNavItem(this.icon, this.label);
}

// ============================================================
// PROFILE EDITOR SHEET
// ============================================================

class _ProfileEditorSheet extends StatefulWidget {
  final AppLocalizations l10n;
  final bool isDark;
  final String displayName;
  final String username;
  final String bio;

  final Future<void> Function() onPickAvatar;
  final Future<void> Function() onPickCover;

  final Future<bool> Function({
    required String displayName,
    required String username,
    required String bio,
  })
  onSave;

  const _ProfileEditorSheet({
    required this.l10n,
    required this.isDark,
    required this.displayName,
    required this.username,
    required this.bio,
    required this.onPickAvatar,
    required this.onPickCover,
    required this.onSave,
  });

  @override
  State<_ProfileEditorSheet> createState() => _ProfileEditorSheetState();
}

class _ProfileEditorSheetState extends State<_ProfileEditorSheet> {
  late final TextEditingController _name;
  late final TextEditingController _username;
  late final TextEditingController _bio;

  bool _saving = false;

  String? _validationError;

  String _t(String key) => widget.l10n.text(key);

  Color get _background =>
      widget.isDark ? AppColors.darkSurface : AppColors.lightSurface;

  Color get _fieldColor =>
      widget.isDark ? AppColors.darkField : AppColors.lightField;

  Color get _primary =>
      widget.isDark ? AppColors.darkText : AppColors.lightText;

  Color get _secondary => widget.isDark
      ? AppColors.darkSecondaryText
      : AppColors.lightSecondaryText;

  @override
  void initState() {
    super.initState();

    _name = TextEditingController(text: widget.displayName);

    _username = TextEditingController(text: widget.username);

    _bio = TextEditingController(text: widget.bio);
  }

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _bio.dispose();

    super.dispose();
  }

  void _clearValidationError() {
    if (_validationError == null) return;

    setState(() {
      _validationError = null;
    });
  }

  void _setValidationError(String key) {
    setState(() {
      _validationError = _t(key);
    });
  }

  Future<void> _save() async {
    final displayName = _name.text.trim();
    final username = _username.text.trim().replaceFirst('@', '');
    final bio = _bio.text.trim();

    if (displayName.isEmpty) {
      _setValidationError('profileNameRequired');
      return;
    }

    if (displayName.length > 64) {
      _setValidationError('profileNameLengthInvalid');
      return;
    }

    if (!RegExp(r'^[a-zA-Z0-9_]{3,32}$').hasMatch(username)) {
      _setValidationError('profileUsernameInvalid');
      return;
    }

    if (bio.length > 500) {
      _setValidationError('profileBioLengthInvalid');
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _saving = true;
      _validationError = null;
    });

    final saved = await widget.onSave(
      displayName: displayName,
      username: username,
      bio: bio,
    );

    if (!mounted) return;

    if (saved) {
      Navigator.of(context).pop();
      return;
    }

    setState(() {
      _saving = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          18,
          12,
          18,
          MediaQuery.viewInsetsOf(context).bottom + 18,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 35,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _secondary.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                _t('profileEditorTitle'),
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  color: _primary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),

              _field(_name, _t('profileDisplayNameLabel'), 64),
              const SizedBox(height: 10),

              _field(_username, _t('profileUsernameLabel'), 32, prefix: '@'),
              const SizedBox(height: 10),

              _field(_bio, _t('profileBioLabel'), 500, lines: 4),

              if (_validationError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _validationError!,
                  style: const TextStyle(
                    fontFamily: 'Montserrat',
                    color: AppColors.error,
                    fontSize: 11,
                  ),
                ),
              ],

              const SizedBox(height: 14),

              Row(
                children: [
                  Expanded(
                    child: _imageButton(
                      Icons.person_outline_rounded,
                      _t('profileAvatarButton'),
                      widget.onPickAvatar,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: _imageButton(
                      Icons.panorama_outlined,
                      _t('profileCoverButton'),
                      widget.onPickCover,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: _saving ? null : () => Navigator.pop(context),
                      child: Text(
                        _t('profileCancel'),
                        style: TextStyle(
                          fontFamily: 'Montserrat',
                          color: _secondary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _saving ? null : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primary,
                        foregroundColor: widget.isDark
                            ? AppColors.darkBar
                            : AppColors.lightSurface,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                      child: _saving
                          ? const SizedBox(
                              width: 17,
                              height: 17,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              _t('profileSave'),
                              style: const TextStyle(
                                fontFamily: 'Montserrat',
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

  Widget _field(
    TextEditingController controller,
    String label,
    int maxLength, {
    String? prefix,
    int lines = 1,
  }) {
    return TextField(
      controller: controller,
      maxLength: maxLength,
      maxLines: lines,
      minLines: lines == 1 ? 1 : 3,
      textCapitalization: TextCapitalization.sentences,
      onChanged: (_) => _clearValidationError(),
      style: TextStyle(fontFamily: 'Montserrat', color: _primary, fontSize: 12),
      decoration: InputDecoration(
        labelText: label,
        prefixText: prefix,
        labelStyle: TextStyle(
          fontFamily: 'Montserrat',
          color: _secondary,
          fontSize: 12,
        ),
        counterStyle: TextStyle(
          fontFamily: 'Montserrat',
          color: _secondary,
          fontSize: 9,
        ),
        filled: true,
        fillColor: _fieldColor,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _imageButton(
    IconData icon,
    String label,
    Future<void> Function() onTap,
  ) {
    return OutlinedButton.icon(
      onPressed: _saving ? null : () => onTap(),
      icon: Icon(icon, size: 17),
      label: Text(
        label,
        style: const TextStyle(fontFamily: 'Montserrat', fontSize: 11),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: _primary,
        side: BorderSide(
          color: widget.isDark ? AppColors.darkRaised : AppColors.lightBorder,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      ),
    );
  }
}
