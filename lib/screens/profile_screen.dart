import 'dart:async';

import 'package:flutter/material.dart';

import '../core/utils/animated_tap.dart';
import '../core/utils/main_tab_navigation.dart';
import '../core/utils/responsive.dart';
import '../l10n/app_localizations.dart';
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

  const ProfilePost({
    required this.id,
    required this.imageUrl,
    this.caption,
  });
}

class ProfileScreen extends StatefulWidget {
  final ProfileData profile;

  const ProfileScreen({
    super.key,
    required this.profile,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _showTagged = false;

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
      ? const Color(0xFF25252A)
      : const Color(0xFFF0F0F4);

  Color get _primaryText => _isDark
      ? const Color(0xFFF5F5F7)
      : const Color(0xFF202027);

  Color get _secondaryText => _isDark
      ? const Color(0xFF96969E)
      : const Color(0xFF777780);

  Color get _divider => _isDark
      ? const Color(0xFF29292E)
      : const Color(0xFFE5E5EA);

  List<ProfilePost> get _visiblePosts =>
      _showTagged
          ? widget.profile.taggedPosts
          : widget.profile.posts;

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
              SafeArea(
                bottom: false,
                child: _buildTopBar(),
              ),
              Expanded(
                child: _buildContent(),
              ),
              SafeArea(
                top: false,
                child: _buildBottomNavigation(),
              ),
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
    final responsive = Responsive(context);

    return Container(
      color: _isDark
          ? const Color(0xFF0D0D10)
          : Colors.white,
      padding: EdgeInsets.fromLTRB(
        responsive.s(10),
        responsive.s(4),
        responsive.s(10),
        responsive.s(5),
      ),
      child: Row(
        children: [
          AnimatedTap(
            onTap: () {
              Navigator.of(context).maybePop();
            },
            borderRadius: BorderRadius.circular(30),
            child: SizedBox(
              width: responsive.s(43),
              height: responsive.s(43),
              child: Icon(
                Icons.arrow_back_rounded,
                color: _primaryText,
                size: responsive.s(22),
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
                fontSize: responsive.s(16),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          _topAction(
            icon: Icons.ios_share_rounded,
            tooltip: _t('profileShareTooltip'),
          ),
          _topAction(
            icon: Icons.settings_outlined,
            tooltip: _t('profileSettingsTooltip'),
          ),
        ],
      ),
    );
  }

  Widget _topAction({
    required IconData icon,
    required String tooltip,
  }) {
    final responsive = Responsive(context);

    return Tooltip(
      message: tooltip,
      child: AnimatedTap(
        onTap: null,
        borderRadius: BorderRadius.circular(30),
        child: SizedBox(
          width: responsive.s(39),
          height: responsive.s(43),
          child: Icon(
            icon,
            size: responsive.s(20),
            color: _primaryText,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // CONTENT
  // ============================================================

  Widget _buildContent() {
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: _buildProfileSummary(),
        ),
        SliverToBoxAdapter(
          child: _buildTabs(),
        ),
        if (_visiblePosts.isEmpty)
          SliverToBoxAdapter(
            child: _buildEmptyState(),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              3,
              3,
              3,
              12,
            ),
            sliver: SliverGrid(
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 3,
                crossAxisSpacing: 3,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  return _buildPostTile(
                    _visiblePosts[index],
                  );
                },
                childCount: _visiblePosts.length,
              ),
            ),
          ),
        const SliverToBoxAdapter(
          child: SizedBox(height: 15),
        ),
      ],
    );
  }

  // ============================================================
  // PROFILE SUMMARY
  // ============================================================

  Widget _buildProfileSummary() {
    final responsive = Responsive(context);
    final profile = widget.profile;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: responsive.s(198),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                top: responsive.s(10),
                left: responsive.s(15),
                right: responsive.s(15),
                height: responsive.s(140),
                child: _buildCover(),
              ),
              Positioned(
                left: responsive.s(29),
                top: responsive.s(87),
                child: _buildAvatar(),
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            responsive.s(17),
            responsive.s(3),
            responsive.s(17),
            0,
          ),
          child: Align(
            alignment: Alignment.centerRight,
            child: AnimatedTap(
              onTap: _showEditorUnavailable,
              borderRadius: BorderRadius.circular(13),
              child: Container(
                height: responsive.s(39),
                padding: EdgeInsets.symmetric(
                  horizontal: responsive.s(17),
                ),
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
                    fontSize: responsive.s(11),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            responsive.s(18),
            responsive.s(12),
            responsive.s(18),
            0,
          ),
          child: Row(
            children: [
              Flexible(
                child: Text(
                  profile.nickname,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    color: _primaryText,
                    fontSize: responsive.s(19),
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
              if (profile.isVerified) ...[
                SizedBox(width: responsive.s(5)),
                Tooltip(
                  message: _t('profileVerifiedTooltip'),
                  child: Icon(
                    Icons.verified_rounded,
                    color: const Color(0xFF4798E8),
                    size: responsive.s(18),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (_hasText(profile.username))
          Padding(
            padding: EdgeInsets.fromLTRB(
              responsive.s(18),
              responsive.s(4),
              responsive.s(18),
              0,
            ),
            child: Text(
              '@${profile.username!.replaceFirst('@', '')}',
              style: TextStyle(
                fontFamily: 'Montserrat',
                color: _secondaryText,
                fontSize: responsive.s(11),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        if (_hasText(profile.bio))
          Padding(
            padding: EdgeInsets.fromLTRB(
              responsive.s(18),
              responsive.s(9),
              responsive.s(18),
              0,
            ),
            child: Text(
              profile.bio!,
              style: TextStyle(
                fontFamily: 'Montserrat',
                color: _primaryText,
                fontSize: responsive.s(12),
                height: 1.45,
              ),
            ),
          ),
        SizedBox(height: responsive.s(16)),
        _buildStatistics(),
        SizedBox(height: responsive.s(10)),
      ],
    );
  }

  bool _hasText(String? value) =>
      value != null && value.trim().isNotEmpty;

  // ============================================================
  // COVER
  // ============================================================

  Widget _buildCover() {
    final coverUrl = widget.profile.coverUrl;

    return ClipRRect(
      borderRadius: BorderRadius.circular(17),
      child: coverUrl != null && coverUrl.trim().isNotEmpty
          ? Image.network(
              coverUrl,
              fit: BoxFit.cover,
              width: double.infinity,
              errorBuilder: (context, error, stackTrace) {
                return _buildCoverFallback();
              },
              loadingBuilder: (
                context,
                child,
                loadingProgress,
              ) {
                if (loadingProgress == null) {
                  return child;
                }

                return _buildCoverFallback();
              },
            )
          : _buildCoverFallback(),
    );
  }

  Widget _buildCoverFallback() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF343744),
            Color(0xFF242630),
            Color(0xFF191B24),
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
                color: Colors.white.withValues(alpha: 0.045),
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
                color: Colors.white.withValues(alpha: 0.035),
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
    final responsive = Responsive(context);
    final avatarUrl = widget.profile.avatarUrl;

    return Container(
      width: responsive.s(105),
      height: responsive.s(105),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _surface,
        shape: BoxShape.circle,
        border: Border.all(
          color: _surface,
          width: 2,
        ),
      ),
      child: ClipOval(
        child: avatarUrl != null && avatarUrl.trim().isNotEmpty
            ? Image.network(
                avatarUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return _buildAvatarFallback();
                },
              )
            : _buildAvatarFallback(),
      ),
    );
  }

  Widget _buildAvatarFallback() {
    final responsive = Responsive(context);

    return Container(
      color: const Color(0xFF34343A),
      alignment: Alignment.center,
      child: Text(
        _initialOf(widget.profile.nickname),
        style: TextStyle(
          fontFamily: 'Montserrat',
          color: Colors.white,
          fontSize: responsive.s(36),
          fontWeight: FontWeight.w800,
        ),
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

  // ============================================================
  // STATISTICS
  // ============================================================

  Widget _buildStatistics() {
    final profile = widget.profile;

    final publications =
        profile.publicationsCount ?? profile.posts.length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: 13,
          horizontal: 5,
        ),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _divider,
            width: 0.7,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: _buildStatistic(
                value: publications.toString(),
                label: _t('profilePublications'),
              ),
            ),
            _buildStatisticDivider(),
            Expanded(
              child: _buildStatistic(
                value: profile.friendsCount?.toString() ?? '—',
                label: _t('profileFriends'),
              ),
            ),
            _buildStatisticDivider(),
            Expanded(
              child: _buildStatistic(
                value: profile.subscriptionsCount?.toString() ?? '—',
                label: _t('profileSubscriptions'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatistic({
    required String value,
    required String label,
  }) {
    final responsive = Responsive(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Montserrat',
            color: _primaryText,
            fontSize: responsive.s(17),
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
            fontSize: responsive.s(9.5),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildStatisticDivider() {
    return Container(
      width: 1,
      height: 32,
      color: _divider,
    );
  }

  // ============================================================
  // PROFILE TABS
  // ============================================================

  Widget _buildTabs() {
    final responsive = Responsive(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        responsive.s(15),
        responsive.s(12),
        responsive.s(15),
        0,
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildTab(
              label: _t('profilePostsTab'),
              selected: !_showTagged,
              onTap: () {
                setState(() {
                  _showTagged = false;
                });
              },
            ),
          ),
          Expanded(
            child: _buildTab(
              label: _t('profileTaggedTab'),
              selected: _showTagged,
              onTap: () {
                setState(() {
                  _showTagged = true;
                });
              },
            ),
          ),
          AnimatedTap(
            onTap: null,
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: responsive.s(42),
              height: responsive.s(43),
              child: Icon(
                Icons.tune_rounded,
                color: _secondaryText,
                size: responsive.s(20),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTab({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final responsive = Responsive(context);

    return AnimatedTap(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: responsive.s(43),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected
                  ? _primaryText
                  : Colors.transparent,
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
            color: selected
                ? _primaryText
                : _secondaryText,
            fontSize: responsive.s(11),
            fontWeight: selected
                ? FontWeight.w700
                : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // POSTS GRID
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
        errorBuilder: (context, error, stackTrace) {
          return _buildPostPlaceholder();
        },
        loadingBuilder: (
          context,
          child,
          loadingProgress,
        ) {
          if (loadingProgress == null) {
            return child;
          }

          return _buildPostPlaceholder(
            showLoader: true,
          );
        },
      ),
    );
  }

  Widget _buildPostPlaceholder({
    bool showLoader = false,
  }) {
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
    final responsive = Responsive(context);

    final title = _showTagged
        ? _t('profileEmptyTaggedTitle')
        : _t('profileEmptyPostsTitle');

    final description = _showTagged
        ? _t('profileEmptyTaggedText')
        : _t('profileEmptyPostsText');

    return SizedBox(
      height: responsive.s(245),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 35,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: responsive.s(59),
                height: responsive.s(59),
                decoration: BoxDecoration(
                  color: _secondarySurface,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _showTagged
                      ? Icons.person_pin_outlined
                      : Icons.photo_library_outlined,
                  color: _secondaryText,
                  size: responsive.s(25),
                ),
              ),
              SizedBox(height: responsive.s(14)),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  color: _primaryText,
                  fontSize: responsive.s(13),
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: responsive.s(6)),
              Text(
                description,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  color: _secondaryText,
                  fontSize: responsive.s(10.5),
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
  // EDIT PROFILE
  // ============================================================

  void _showEditorUnavailable() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            _t('profileEditorUnavailable'),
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

  // ============================================================
  // MAIN TAB NAVIGATION
  // ============================================================

  VoidCallback? _navigationCallback(int index) {
    switch (index) {
      case 0:
        return () {
          MainTabNavigation.goHome(context);
        };

      case 1:
        return _openCommunities;

      case 2:
        return _openChats;

      default:
        return null;
    }
  }

  void _openCommunities() {
    unawaited(
      MainTabNavigation.switchTo(
        context,
        const CommunitiesScreen(),
      ),
    );
  }

  void _openChats() {
    unawaited(
      MainTabNavigation.switchTo(
        context,
        const ChatsScreen(),
      ),
    );
  }

  // ============================================================
  // BOTTOM NAVIGATION
  // ============================================================

  Widget _buildBottomNavigation() {
    final responsive = Responsive(context);

    final items = [
      _ProfileNavItem(
        Icons.home_rounded,
        _t('feedTabFeed'),
      ),
      _ProfileNavItem(
        Icons.groups_rounded,
        _t('feedTabCommunities'),
      ),
      _ProfileNavItem(
        Icons.chat_bubble_outline_rounded,
        _t('feedTabChats'),
      ),
      _ProfileNavItem(
        Icons.person_rounded,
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
          final selected = index == 3;

          return Expanded(
            child: AnimatedTap(
              onTap: _navigationCallback(index),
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
}

class _ProfileNavItem {
  final IconData icon;
  final String label;

  const _ProfileNavItem(
    this.icon,
    this.label,
  );
}