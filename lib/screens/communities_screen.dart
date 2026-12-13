
import 'dart:async';

import 'package:flutter/material.dart';

import '../core/utils/animated_tap.dart';
import '../core/utils/main_tab_navigation.dart';
import '../core/utils/responsive.dart';
import '../l10n/app_localizations.dart';
import '../services/session_store.dart';
import '../widgets/bingo_background_pattern.dart';

import 'chats_screen.dart';
import 'profile_screen.dart';

class CommunitiesScreen extends StatefulWidget {
  const CommunitiesScreen({super.key});

  @override
  State<CommunitiesScreen> createState() => _CommunitiesScreenState();
}

class _CommunitiesScreenState extends State<CommunitiesScreen> {
  late final TextEditingController _searchController;

  String _selectedCategory = 'forYou';

  late final List<_Community> _communities;

  AppLocalizations get _l10n => AppLocalizations.of(context);

  String _t(String key) => _l10n.text(key);

  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  Color get _background =>
      _isDark ? const Color(0xFF050505) : const Color(0xFFF8F8F8);

  Color get _surface => _isDark ? const Color(0xFF19191D) : Colors.white;

  Color get _secondarySurface =>
      _isDark ? const Color(0xFF202024) : const Color(0xFFEFEFF3);

  Color get _primaryText =>
      _isDark ? const Color(0xFFF5F5F7) : const Color(0xFF202027);

  Color get _secondaryText =>
      _isDark ? const Color(0xFF96969E) : const Color(0xFF777780);

  Color get _divider =>
      _isDark ? const Color(0xFF29292E) : const Color(0xFFE5E5EA);

  @override
  void initState() {
    super.initState();

    _searchController = TextEditingController();

    _communities = [
      _Community(
        id: 'bingo_news',
        nameKey: 'communityNameBingo',
        descriptionKey: 'communityDescriptionBingo',
        kind: _CommunityKind.channel,
        icon: Icons.campaign_outlined,
        color: const Color(0xFF55555C),
        members: 12400,
        isJoined: true,
        isVerified: true,
      ),
      _Community(
        id: 'gaming',
        nameKey: 'communityNameGaming',
        descriptionKey: 'communityDescriptionGaming',
        kind: _CommunityKind.group,
        icon: Icons.sports_esports_outlined,
        color: const Color(0xFF48484F),
        members: 12400,
        isJoined: true,
      ),
      _Community(
        id: 'art',
        nameKey: 'communityNameArt',
        descriptionKey: 'communityDescriptionArt',
        kind: _CommunityKind.group,
        icon: Icons.palette_outlined,
        color: const Color(0xFF68686F),
        members: 8700,
      ),
      _Community(
        id: 'music',
        nameKey: 'communityNameMusic',
        descriptionKey: 'communityDescriptionMusic',
        kind: _CommunityKind.channel,
        icon: Icons.headphones_outlined,
        color: const Color(0xFF55555C),
        members: 6200,
      ),
      _Community(
        id: 'technology',
        nameKey: 'communityNameTechnology',
        descriptionKey: 'communityDescriptionTechnology',
        kind: _CommunityKind.channel,
        icon: Icons.devices_outlined,
        color: const Color(0xFF45454C),
        members: 4800,
      ),
      _Community(
        id: 'anime',
        nameKey: 'communityNameAnime',
        descriptionKey: 'communityDescriptionAnime',
        kind: _CommunityKind.group,
        icon: Icons.auto_awesome_outlined,
        color: const Color(0xFF626269),
        members: 3900,
      ),
    ];
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _communityName(_Community community) {
    return community.localName ?? _t(community.nameKey ?? '');
  }

  String _communityDescription(_Community community) {
    return community.localDescription ?? _t(community.descriptionKey ?? '');
  }

  List<_Community> get _joinedCommunities {
    return _communities.where((community) => community.isJoined).toList();
  }

  List<_Community> get _visibleCommunities {
    Iterable<_Community> result = _communities;

    switch (_selectedCategory) {
      case 'subscriptions':
        result = result.where((community) => community.isJoined);
        break;

      case 'channels':
        result = result.where(
          (community) => community.kind == _CommunityKind.channel,
        );
        break;

      case 'groups':
        result = result.where(
          (community) => community.kind == _CommunityKind.group,
        );
        break;

      case 'forYou':
      default:
        result = result.where((community) => !community.isJoined);
        break;
    }

    final query = _searchController.text.trim().toLowerCase();

    if (query.isNotEmpty) {
      result = result.where((community) {
        final name = _communityName(community).toLowerCase();

        final description = _communityDescription(community).toLowerCase();

        return name.contains(query) || description.contains(query);
      });
    }

    return result.toList();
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
            child: BingoBackgroundPattern(isDark: _isDark),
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
                      _buildSearch(),
                      _buildCategories(),
                      Divider(height: 1, color: _divider),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: SafeArea(
                  top: false,
                  bottom: false,
                  child: _buildContent(),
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
        responsive.s(16),
        responsive.s(10),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _t('communitiesTitle'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Montserrat',
                color: _primaryText,
                fontSize: responsive.s(22),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          _headerButton(
            icon: Icons.add_rounded,
            tooltip: _t('communitiesCreateTooltip'),
            onTap: _showCreateCommunity,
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
            size: responsive.s(22),
            color: _primaryText,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // SEARCH
  // ============================================================

  Widget _buildSearch() {
    final responsive = Responsive(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        responsive.s(16),
        responsive.s(2),
        responsive.s(16),
        responsive.s(11),
      ),
      child: Container(
        height: responsive.s(43),
        decoration: BoxDecoration(
          color: _secondarySurface,
          borderRadius: BorderRadius.circular(15),
        ),
        child: TextField(
          controller: _searchController,
          onChanged: (_) {
            setState(() {});
          },
          style: TextStyle(
            fontFamily: 'Montserrat',
            color: _primaryText,
            fontSize: responsive.s(12),
          ),
          decoration: InputDecoration(
            hintText: _t('communitiesSearchHint'),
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
                    tooltip: _t('communitiesClearSearch'),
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
  // CATEGORIES
  // ============================================================

  Widget _buildCategories() {
    final categories = [
      _CategoryData(
        id: 'forYou',
        label: _t('communitiesCategoryForYou'),
      ),
      _CategoryData(
        id: 'subscriptions',
        label: _t('communitiesCategorySubscriptions'),
      ),
      _CategoryData(
        id: 'channels',
        label: _t('communitiesCategoryChannels'),
      ),
      _CategoryData(
        id: 'groups',
        label: _t('communitiesCategoryGroups'),
      ),
    ];

    return SizedBox(
      height: 43,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = categories[index];

          return _buildCategoryChip(
            category,
            selected: _selectedCategory == category.id,
          );
        },
      ),
    );
  }

  Widget _buildCategoryChip(
    _CategoryData category, {
    required bool selected,
  }) {
    return AnimatedTap(
      onTap: () {
        setState(() {
          _selectedCategory = category.id;
        });
      },
      borderRadius: BorderRadius.circular(30),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: selected
              ? (_isDark
                  ? const Color(0xFFF0F0F3)
                  : const Color(0xFF29292F))
              : _secondarySurface,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Text(
          category.label,
          style: TextStyle(
            fontFamily: 'Montserrat',
            color: selected
                ? (_isDark ? Colors.black : Colors.white)
                : _secondaryText,
            fontSize: 12,
            fontWeight: selected
                ? FontWeight.w700
                : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // CONTENT
  // ============================================================

  Widget _buildContent() {
    final visible = _visibleCommunities;
    final joined = _joinedCommunities;
    final hasSearch = _searchController.text.trim().isNotEmpty;

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 18),
      children: [
        if (_selectedCategory == 'forYou' &&
            !hasSearch &&
            joined.isNotEmpty) ...[
          _buildSectionTitle(
            _t('communitiesMyTitle'),
            trailing: _t('communitiesSeeAll'),
            onTrailingTap: () {
              setState(() {
                _selectedCategory = 'subscriptions';
              });
            },
          ),
          const SizedBox(height: 12),
          _buildMyCommunities(joined),
          const SizedBox(height: 21),
        ],
        _buildSectionTitle(
          _selectedCategory == 'subscriptions'
              ? _t('communitiesSubscriptionsTitle')
              : _selectedCategory == 'channels'
                  ? _t('communitiesChannelsTitle')
                  : _selectedCategory == 'groups'
                      ? _t('communitiesGroupsTitle')
                      : _t('communitiesRecommendedTitle'),
        ),
        const SizedBox(height: 12),
        if (visible.isEmpty)
          _buildEmptyState()
        else
          for (final community in visible) ...[
            _buildCommunityCard(community),
            const SizedBox(height: 11),
          ],
      ],
    );
  }

  Widget _buildSectionTitle(
    String title, {
    String? trailing,
    VoidCallback? onTrailingTap,
  }) {
    final responsive = Responsive(context);

    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontFamily: 'Montserrat',
              color: _primaryText,
              fontSize: responsive.s(14),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (trailing != null)
          AnimatedTap(
            onTap: onTrailingTap,
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Text(
                trailing,
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  color: _secondaryText,
                  fontSize: responsive.s(11),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ============================================================
  // MY COMMUNITIES
  // ============================================================

  Widget _buildMyCommunities(List<_Community> joined) {
    return SizedBox(
      height: 94,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: joined.length,
        separatorBuilder: (_, __) => const SizedBox(width: 13),
        itemBuilder: (context, index) {
          final community = joined[index];

          return SizedBox(
            width: 68,
            child: AnimatedTap(
              onTap: () => _showCommunityDetails(community),
              borderRadius: BorderRadius.circular(15),
              child: Column(
                children: [
                  Container(
                    width: 57,
                    height: 57,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _isDark
                            ? const Color(0xFFB8B8C0)
                            : const Color(0xFF777780),
                        width: 1.4,
                      ),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: community.color,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        community.icon,
                        size: 25,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    _communityName(community),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      color: _primaryText,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ============================================================
  // COMMUNITY CARD
  // ============================================================

  Widget _buildCommunityCard(_Community community) {
    final responsive = Responsive(context);

    return Container(
      padding: EdgeInsets.all(responsive.s(13)),
      decoration: BoxDecoration(
        color: _surface.withValues(
          alpha: _isDark ? 0.96 : 0.98,
        ),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: _divider.withValues(alpha: 0.65),
          width: 0.7,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedTap(
            onTap: () => _showCommunityDetails(community),
            borderRadius: BorderRadius.circular(14),
            child: Row(
              children: [
                Container(
                  width: responsive.s(49),
                  height: responsive.s(49),
                  decoration: BoxDecoration(
                    color: community.color,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(
                    community.icon,
                    color: Colors.white,
                    size: responsive.s(25),
                  ),
                ),
                SizedBox(width: responsive.s(11)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              _communityName(community),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Montserrat',
                                color: _primaryText,
                                fontSize: responsive.s(12.5),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (community.isVerified) ...[
                            const SizedBox(width: 4),
                            Icon(
                              Icons.verified_rounded,
                              color: _secondaryText,
                              size: responsive.s(15),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_typeLabel(community.kind)} · '
                        '${_formatMembers(community.members)} '
                        '${_t('communitiesMembers')}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Montserrat',
                          color: _secondaryText,
                          fontSize: responsive.s(11),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: responsive.s(13),
                  color: _secondaryText,
                ),
              ],
            ),
          ),
          SizedBox(height: responsive.s(11)),
          Text(
            _communityDescription(community),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Montserrat',
              color: _secondaryText,
              fontSize: responsive.s(12),
              height: 1.45,
            ),
          ),
          SizedBox(height: responsive.s(12)),
          SizedBox(
            width: double.infinity,
            child: _membershipButton(community),
          ),
        ],
      ),
    );
  }

  Widget _membershipButton(_Community community) {
    final responsive = Responsive(context);
    final joined = community.isJoined;

    return AnimatedTap(
      onTap: () => _toggleMembership(community),
      borderRadius: BorderRadius.circular(30),
      child: Container(
        height: responsive.s(38),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: joined
              ? _secondarySurface
              : (_isDark
                  ? const Color(0xFFF1F1F4)
                  : const Color(0xFF29292F)),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Text(
          joined
              ? _t('communitiesLeave')
              : _t('communitiesJoin'),
          style: TextStyle(
            fontFamily: 'Montserrat',
            color: joined
                ? _primaryText
                : (_isDark ? Colors.black : Colors.white),
            fontSize: responsive.s(11),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  String _typeLabel(_CommunityKind kind) {
    return kind == _CommunityKind.channel
        ? _t('communitiesTypeChannel')
        : _t('communitiesTypeGroup');
  }

  String _formatMembers(int value) {
    if (value >= 1000000) {
      final formatted = (value / 1000000).toStringAsFixed(1);

      final localizedNumber = _l10n.locale.languageCode == 'ru'
          ? formatted.replaceAll('.', ',')
          : formatted;

      return '$localizedNumber${_t('communitiesMillionsSuffix')}';
    }

    if (value >= 1000) {
      final formatted = (value / 1000).toStringAsFixed(
        value >= 10000 ? 0 : 1,
      );

      final localizedNumber = _l10n.locale.languageCode == 'ru'
          ? formatted.replaceAll('.', ',')
          : formatted;

      return '$localizedNumber${_t('communitiesThousandsSuffix')}';
    }

    return value.toString();
  }

  // ============================================================
  // EMPTY STATE
  // ============================================================

  Widget _buildEmptyState() {
    final responsive = Responsive(context);

    return Padding(
      padding: EdgeInsets.symmetric(
        vertical: responsive.s(45),
        horizontal: responsive.s(20),
      ),
      child: Column(
        children: [
          Container(
            width: responsive.s(66),
            height: responsive.s(66),
            decoration: BoxDecoration(
              color: _secondarySurface,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.groups_outlined,
              size: responsive.s(30),
              color: _secondaryText,
            ),
          ),
          SizedBox(height: responsive.s(16)),
          Text(
            _t('communitiesEmptyTitle'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Montserrat',
              color: _primaryText,
              fontSize: responsive.s(14),
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: responsive.s(7)),
          Text(
            _t('communitiesEmptyDescription'),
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
    );
  }

  // ============================================================
  // SUBSCRIPTIONS
  // ============================================================

  void _toggleMembership(_Community community) {
    setState(() {
      community.isJoined = !community.isJoined;

      if (community.isJoined) {
        community.members++;
      } else if (community.members > 0) {
        community.members--;
      }
    });
  }

  void _setMembership(_Community community, bool joined) {
    if (community.isJoined == joined) return;

    setState(() {
      community.isJoined = joined;

      if (joined) {
        community.members++;
      } else if (community.members > 0) {
        community.members--;
      }
    });
  }

  Future<void> _showCommunityDetails(_Community community) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
      builder: (_) {
        return _CommunityDetailsSheet(
          community: community,
          name: _communityName(community),
          description: _communityDescription(community),
          typeLabel: _typeLabel(community.kind),
          membersLabel:
              '${_formatMembers(community.members)} '
              '${_t('communitiesMembers')}',
          joined: community.isJoined,
          isDark: _isDark,
          joinLabel: _t('communitiesJoin'),
          leaveLabel: _t('communitiesLeave'),
          closeLabel: _t('communitiesClose'),
          onAction: (joined) {
            Navigator.of(context).pop(joined);
          },
        );
      },
    );

    if (!mounted || result == null) return;

    _setMembership(community, result);
  }

  // ============================================================
  // CREATE COMMUNITY
  // ============================================================

  Future<void> _showCreateCommunity() async {
    final draft = await showModalBottomSheet<_CommunityDraft>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
      builder: (_) {
        return _CreateCommunitySheet(
          l10n: _l10n,
          isDark: _isDark,
        );
      },
    );

    if (!mounted || draft == null) return;

    final community = _Community(
      id: 'local_${DateTime.now().microsecondsSinceEpoch}',
      localName: draft.name,
      localDescription: draft.description,
      kind: draft.kind,
      icon: draft.kind == _CommunityKind.channel
          ? Icons.campaign_outlined
          : Icons.groups_outlined,
      color: const Color(0xFF55555C),
      members: 1,
      isJoined: true,
    );

    setState(() {
      _communities.insert(0, community);
      _selectedCategory = 'subscriptions';
      _searchController.clear();
    });
  }

  // ============================================================
  // MAIN TAB NAVIGATION
  // ============================================================

  void _goToHomeTab() {
    MainTabNavigation.goHome(context);
  }

  void _openChatsTab() {
    unawaited(
      MainTabNavigation.switchTo(
        context,
        const ChatsScreen(),
      ),
    );
  }

  void _openProfileTab() {
    final savedNickname = SessionStore.nickname.value?.trim();

    final nickname = savedNickname != null && savedNickname.isNotEmpty
        ? savedNickname
        : _t('commonDefaultUserName');

    unawaited(
      MainTabNavigation.switchTo(
        context,
        ProfileScreen(
          profile: ProfileData(nickname: nickname),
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
          final selected = index == 1;

          return Expanded(
            child: AnimatedTap(
              onTap: index == 0
                  ? _goToHomeTab
                  : index == 2
                      ? _openChatsTab
                      : index == 3
                          ? _openProfileTab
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
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: responsive.s(11.5),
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
}

// ============================================================
// CREATE COMMUNITY SHEET
// ============================================================

class _CreateCommunitySheet extends StatefulWidget {
  final AppLocalizations l10n;
  final bool isDark;

  const _CreateCommunitySheet({
    required this.l10n,
    required this.isDark,
  });

  @override
  State<_CreateCommunitySheet> createState() =>
      _CreateCommunitySheetState();
}

class _CreateCommunitySheetState extends State<_CreateCommunitySheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;

  _CommunityKind _kind = _CommunityKind.group;
  String? _error;

  String _t(String key) => widget.l10n.text(key);

  Color get _background =>
      widget.isDark ? const Color(0xFF19191D) : Colors.white;

  Color get _fieldBackground =>
      widget.isDark ? const Color(0xFF25252A) : const Color(0xFFF1F1F4);

  Color get _primaryText =>
      widget.isDark ? const Color(0xFFF5F5F7) : const Color(0xFF202027);

  Color get _secondaryText =>
      widget.isDark ? const Color(0xFF96969E) : const Color(0xFF777780);

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController();
    _descriptionController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _create() {
    final name = _nameController.text.trim();
    final description = _descriptionController.text.trim();

    if (name.isEmpty) {
      setState(() {
        _error = _t('communitiesNameRequired');
      });
      return;
    }

    Navigator.of(context).pop(
      _CommunityDraft(
        name: name,
        description: description,
        kind: _kind,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final responsive = Responsive(context);

    return Container(
      decoration: BoxDecoration(
        color: _background,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(25),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            responsive.s(19),
            responsive.s(12),
            responsive.s(19),
            MediaQuery.viewInsetsOf(context).bottom + responsive.s(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 35,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _secondaryText.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              SizedBox(height: responsive.s(20)),
              Text(
                _t('communitiesCreateTitle'),
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  color: _primaryText,
                  fontSize: responsive.s(18),
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: responsive.s(15)),
              _buildLabel(_t('communitiesNameLabel')),
              const SizedBox(height: 7),
              _buildTextField(
                controller: _nameController,
                hint: _t('communitiesNameHint'),
                maxLength: 40,
              ),
              SizedBox(height: responsive.s(13)),
              _buildLabel(_t('communitiesDescriptionLabel')),
              const SizedBox(height: 7),
              _buildTextField(
                controller: _descriptionController,
                hint: _t('communitiesDescriptionHint'),
                maxLength: 180,
                minLines: 2,
                maxLines: 4,
              ),
              SizedBox(height: responsive.s(15)),
              _buildLabel(_t('communitiesKindLabel')),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _kindButton(
                      kind: _CommunityKind.group,
                      label: _t('communitiesCreateGroup'),
                      icon: Icons.groups_outlined,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: _kindButton(
                      kind: _CommunityKind.channel,
                      label: _t('communitiesCreateChannel'),
                      icon: Icons.campaign_outlined,
                    ),
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 9),
                Text(
                  _error!,
                  style: const TextStyle(
                    fontFamily: 'Montserrat',
                    color: Color(0xFFE36A78),
                    fontSize: 11,
                  ),
                ),
              ],
              SizedBox(height: responsive.s(18)),
              SizedBox(
                width: double.infinity,
                height: responsive.s(48),
                child: FilledButton(
                  onPressed: _create,
                  style: FilledButton.styleFrom(
                    backgroundColor: widget.isDark
                        ? const Color(0xFFF1F1F4)
                        : const Color(0xFF29292F),
                    foregroundColor: widget.isDark
                        ? Colors.black
                        : Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: Text(
                    _t('communitiesCreateButton'),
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
      ),
    );
  }

  Widget _buildLabel(String label) {
    return Text(
      label,
      style: TextStyle(
        fontFamily: 'Montserrat',
        color: _primaryText,
        fontSize: 11,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required int maxLength,
    int minLines = 1,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      minLines: minLines,
      maxLines: maxLines,
      maxLength: maxLength,
      textCapitalization: TextCapitalization.sentences,
      style: TextStyle(
        fontFamily: 'Montserrat',
        color: _primaryText,
        fontSize: 12,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          fontFamily: 'Montserrat',
          color: _secondaryText,
          fontSize: 11,
        ),
        filled: true,
        fillColor: _fieldBackground,
        counterStyle: TextStyle(
          color: _secondaryText,
          fontSize: 9,
        ),
        contentPadding: const EdgeInsets.all(13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(
            color: _secondaryText.withValues(alpha: 0.5),
          ),
        ),
      ),
    );
  }

  Widget _kindButton({
    required _CommunityKind kind,
    required String label,
    required IconData icon,
  }) {
    final selected = _kind == kind;

    return AnimatedTap(
      onTap: () {
        setState(() {
          _kind = kind;
        });
      },
      borderRadius: BorderRadius.circular(15),
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: selected
              ? (widget.isDark
                  ? const Color(0xFF33333B)
                  : const Color(0xFFE5E5EA))
              : _fieldBackground,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: selected
                ? _secondaryText.withValues(alpha: 0.45)
                : Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 17,
              color: _primaryText,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  color: _primaryText,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// COMMUNITY DETAILS SHEET
// ============================================================

class _CommunityDetailsSheet extends StatelessWidget {
  final _Community community;
  final String name;
  final String description;
  final String typeLabel;
  final String membersLabel;
  final bool joined;
  final bool isDark;
  final String joinLabel;
  final String leaveLabel;
  final String closeLabel;
  final ValueChanged<bool> onAction;

  const _CommunityDetailsSheet({
    required this.community,
    required this.name,
    required this.description,
    required this.typeLabel,
    required this.membersLabel,
    required this.joined,
    required this.isDark,
    required this.joinLabel,
    required this.leaveLabel,
    required this.closeLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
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

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: background,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(25),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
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
                  const SizedBox(height: 23),
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: community.color,
                      borderRadius: BorderRadius.circular(21),
                    ),
                    child: Icon(
                      community.icon,
                      color: Colors.white,
                      size: 35,
                    ),
                  ),
                  const SizedBox(height: 15),
                  Text(
                    name,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      color: primary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$typeLabel · $membersLabel',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      color: secondary,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    description.isEmpty
                        ? AppLocalizations.of(context).text(
                            'communitiesNoDescription',
                          )
                        : description,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      color: secondary,
                      height: 1.5,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    height: 47,
                    child: FilledButton(
                      onPressed: () => onAction(!joined),
                      style: FilledButton.styleFrom(
                        backgroundColor: joined
                            ? fieldBackground
                            : (isDark
                                ? const Color(0xFFF1F1F4)
                                : const Color(0xFF29292F)),
                        foregroundColor: joined
                            ? primary
                            : (isDark ? Colors.black : Colors.white),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      child: Text(
                        joined ? leaveLabel : joinLabel,
                        style: const TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      closeLabel,
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        color: secondary,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// MODELS
// ============================================================

enum _CommunityKind {
  group,
  channel,
}

class _Community {
  final String id;

  final String? nameKey;
  final String? descriptionKey;

  final String? localName;
  final String? localDescription;

  final _CommunityKind kind;
  final IconData icon;
  final Color color;
  final bool isVerified;

  int members;
  bool isJoined;

  _Community({
    required this.id,
    this.nameKey,
    this.descriptionKey,
    this.localName,
    this.localDescription,
    required this.kind,
    required this.icon,
    required this.color,
    required this.members,
    this.isJoined = false,
    this.isVerified = false,
  });
}

class _CommunityDraft {
  final String name;
  final String description;
  final _CommunityKind kind;

  const _CommunityDraft({
    required this.name,
    required this.description,
    required this.kind,
  });
}

class _CategoryData {
  final String id;
  final String label;

  const _CategoryData({
    required this.id,
    required this.label,
  });
}

class _NavItem {
  final IconData icon;
  final String label;

  const _NavItem(this.icon, this.label);
}
