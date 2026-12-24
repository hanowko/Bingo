import '../services/mobile_reads.dart';
import '../widgets/bingo_states.dart';
import 'community_screen.dart';
import '../widgets/bingo_ui.dart';
import '../widgets/bingo_filters.dart';
import '../core/theme/app_colors.dart';
import '../services/chat_api_service.dart';

import 'package:flutter/material.dart';

import '../core/utils/animated_tap.dart';

import '../core/utils/responsive.dart';
import '../l10n/app_localizations.dart';

import '../widgets/bingo_background_pattern.dart';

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
      _isDark ? AppColors.darkBackground : AppColors.lightBackground;

  Color get _surface =>
      _isDark ? AppColors.darkSurface : AppColors.lightSurface;

  Color get _secondarySurface =>
      _isDark ? AppColors.darkField : AppColors.lightField;

  Color get _primaryText => _isDark ? AppColors.darkText : AppColors.lightText;

  Color get _secondaryText =>
      _isDark ? AppColors.darkSecondaryText : AppColors.lightSecondaryText;

  Color get _divider => _isDark ? AppColors.darkBorder : AppColors.lightBorder;

  @override
  void initState() {
    super.initState();
    MobileReads.refresh.addListener(_reload);

    _searchController = TextEditingController();

    _communityUpdates.addListener(_reload);
    _communities = [];
    _reload();
  }

  int _revision = 0;
  bool _loading = true, _loadFailed = false;
  void _failed() {
    if (mounted) {
      bingoNotice(context, _t('profileNetworkError'));
    }
  }

  Future<void> _reload() async {
    final stamp = ++_revision;
    try {
      void apply(Map<String, dynamic> data) {
        if (!mounted || stamp != _revision) return;
        setState(() {
          _loading = false;
          _loadFailed = false;
          _communities
            ..clear()
            ..addAll(
              (data['communities'] as List).map(
                (e) => _Community(
                  id: e['id'].toString(),
                  localName: e['name'],
                  localDescription: e['description'],
                  kind: _CommunityKind.values.byName(e['kind']),
                  icon: e['kind'] == 'channel'
                      ? Icons.campaign_outlined
                      : Icons.groups_outlined,

                  members: e['members'],
                  isJoined: e['joined'] == 1,
                  isVerified: false,
                ),
              ),
            );
        });
      }

      final data = await ChatApiService.request(
        'GET',
        '/api/communities',
        snapshot: 'communities',
        cached: _loading ? apply : null,
      );
      apply(data);
    } catch (_) {
      if (mounted && stamp == _revision) {
        setState(() {
          _loading = false;
          _loadFailed = true;
        });
        _failed();
      }
    }
  }

  @override
  void dispose() {
    _communityUpdates.removeListener(_reload);
    _searchController.dispose();
    MobileReads.refresh.removeListener(_reload);
    super.dispose();
  }

  String _communityName(_Community community) {
    return community.localName;
  }

  String _communityDescription(_Community community) {
    return community.localDescription;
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
                      _buildSearch(),
                      if (MediaQuery.viewInsetsOf(context).bottom == 0 ||
                          MediaQuery.sizeOf(context).height -
                                  MediaQuery.viewInsetsOf(context).bottom >
                              360)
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
                  child: RefreshIndicator(
                    onRefresh: _reload,
                    child: _loading
                        ? const BingoSkeleton()
                        : _loadFailed && _communities.isEmpty
                        ? Center(
                            child: FilledButton.tonalIcon(
                              onPressed: _reload,
                              icon: const Icon(Icons.refresh),
                              label: Text(_t('chatsRetry')),
                            ),
                          )
                        : _buildContent(),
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
                fontSize: 25,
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
            color: Theme.of(context).colorScheme.primary,
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            size: 22,
            color: Theme.of(context).colorScheme.onPrimary,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // SEARCH
  // ============================================================

  Widget _buildSearch() => BingoSearch(
    hint: _t('communitiesSearchHint'),
    controller: _searchController,
    changed: () => setState(() {}),
  );

  // ============================================================
  // CATEGORIES
  // ============================================================

  Widget _buildCategories() {
    final categories = [
      _CategoryData(id: 'forYou', label: _t('communitiesCategoryForYou')),
      _CategoryData(
        id: 'subscriptions',
        label: _t('communitiesCategorySubscriptions'),
      ),
      _CategoryData(id: 'channels', label: _t('communitiesCategoryChannels')),
      _CategoryData(id: 'groups', label: _t('communitiesCategoryGroups')),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        alignment: WrapAlignment.center,
        children: [
          for (final category in categories)
            BingoFilter(
              label: category.label,
              active: _selectedCategory == category.id,
              select: () => setState(() => _selectedCategory = category.id),
            ),
        ],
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

    if (visible.isEmpty &&
        (hasSearch || joined.isEmpty || _selectedCategory != 'forYou')) {
      return CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverFillRemaining(hasScrollBody: false, child: _buildEmptyState()),
        ],
      );
    }
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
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
        if (visible.isNotEmpty) ...[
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
        ],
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
                  color: Theme.of(context).colorScheme.primary,
                  fontSize: 13,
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
      height: 70 + MediaQuery.textScalerOf(context).scale(20),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: joined.length,
        separatorBuilder: (_, _) => const SizedBox(width: 13),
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
                            ? AppColors.darkSecondaryText
                            : AppColors.lightSecondaryText,
                        width: 1.4,
                      ),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        community.icon,
                        size: 25,
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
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
        color: _surface.withValues(alpha: _isDark ? 0.96 : 0.98),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: _divider.withValues(alpha: 0.65), width: 0.7),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedTap(
            onTap: () => _showCommunityDetails(community),
            borderRadius: BorderRadius.circular(14),
            child: Row(
              children: [
                CommunityMark(name: _communityName(community), size: 50),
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
                                fontSize: 15,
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
                          fontSize: 12,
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
          if (_communityDescription(community).trim().isNotEmpty) ...[
            const SizedBox(height: 11),
            Text(
              _communityDescription(community),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Montserrat',
                color: _secondaryText,
                fontSize: 14,
                height: 1.45,
              ),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(width: double.infinity, child: _membershipButton(community)),
        ],
      ),
    );
  }

  Widget _membershipButton(_Community community) {
    final joined = community.isJoined;
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        style: joined
            ? FilledButton.styleFrom(
                backgroundColor: _secondarySurface,
                foregroundColor: _primaryText,
              )
            : null,
        onPressed: () => _toggleMembership(community),
        child: Text(joined ? _t('communitiesLeave') : _t('communitiesJoin')),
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
      final formatted = (value / 1000).toStringAsFixed(value >= 10000 ? 0 : 1);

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
    if (_searchController.text.trim().isNotEmpty) {
      return BingoEmpty(
        title: _t('communitiesEmptyTitle'),
        action: context.words('Сбросить поиск', 'Clear search'),
        onPressed: () {
          FocusScope.of(context).unfocus();
          setState(_searchController.clear);
        },
      );
    }
    final subscriptions = _selectedCategory == 'subscriptions';
    return BingoEmpty(
      title: switch (_selectedCategory) {
        'channels' => context.words('Каналов пока нет', 'No channels yet'),
        'groups' => context.words('Групп пока нет', 'No groups yet'),
        'subscriptions' => context.words(
          'Вы пока ни на что не подписаны',
          'No subscriptions yet',
        ),
        _ =>
          _communities.isEmpty
              ? context.words('Сообществ пока нет', 'No communities yet')
              : context.words(
                  'Пока нет новых рекомендаций',
                  'No new suggestions yet',
                ),
      },
      action: subscriptions
          ? context.words('Посмотреть сообщества', 'Explore communities')
          : _t('communitiesCreateTitle'),
      onPressed: subscriptions
          ? () => setState(() => _selectedCategory = 'forYou')
          : _showCreateCommunity,
    );
  }

  // ============================================================
  // SUBSCRIPTIONS
  // ============================================================

  final _pending = <String>{};
  void _toggleMembership(_Community community) =>
      _setMembership(community, !community.isJoined);
  Future<void> _setMembership(_Community community, bool joined) async {
    if (!_pending.add(community.id)) return;
    try {
      await ChatApiService.request(
        'PUT',
        '/api/communities/${community.id}/membership',
        body: {'enabled': joined},
      );
      if (mounted) await _reload();
    } catch (_) {
      _failed();
    } finally {
      _pending.remove(community.id);
    }
  }

  Future<void> _showCommunityDetails(_Community community) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => CommunityScreen(
          data: CommunitySummary(
            isChannel: community.kind == _CommunityKind.channel,
            name: _communityName(community),
            description: _communityDescription(community),
            type: _typeLabel(community.kind),
            count: community.members,
            joined: community.isJoined,
            verified: community.isVerified,
            icon: community.icon,
          ),
          onMembership: (value) async {
            if (!_pending.add(community.id)) throw StateError('Busy');
            try {
              await ChatApiService.request(
                'PUT',
                '/api/communities/${community.id}/membership',
                body: {'enabled': value},
              );
              if (mounted) await _reload();
            } finally {
              _pending.remove(community.id);
            }
          },
        ),
      ),
    );
  }

  // ============================================================
  // CREATE COMMUNITY
  // ============================================================

  Future<void> _showCreateCommunity() async {
    final result = await createCommunity(
      context,
      channel: _selectedCategory == 'channels',
    );
    if (!mounted || result == null) return;
    setState(() {
      _selectedCategory = 'subscriptions';
      _searchController.clear();
    });
  }

  // MAIN TAB NAVIGATION
  // ============================================================
}

// ============================================================
// CREATE COMMUNITY SHEET
// ============================================================

final _communityUpdates = ValueNotifier<int>(0);

Future<String?> createCommunity(
  BuildContext context, {
  required bool channel,
}) async {
  final strings = AppLocalizations.of(context);
  final dark = Theme.of(context).brightness == Brightness.dark;
  final draft = await showModalBottomSheet<_CommunityDraft>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.clear,
    barrierColor: AppColors.scrim,
    builder: (_) => _CreateCommunitySheet(
      l10n: strings,
      isDark: dark,
      initialKind: channel ? _CommunityKind.channel : _CommunityKind.group,
    ),
  );
  if (!context.mounted || draft == null) return null;
  try {
    await ChatApiService.request(
      'POST',
      '/api/communities',
      body: {
        'name': draft.name,
        'description': draft.description,
        'kind': draft.kind.name,
      },
    );
    _communityUpdates.value++;
    return draft.name;
  } catch (_) {
    if (context.mounted) {
      bingoNotice(context, strings.text('profileNetworkError'));
    }
    return null;
  }
}

class _CreateCommunitySheet extends StatefulWidget {
  final AppLocalizations l10n;
  final bool isDark;

  final _CommunityKind initialKind;
  const _CreateCommunitySheet({
    required this.initialKind,
    required this.l10n,
    required this.isDark,
  });

  @override
  State<_CreateCommunitySheet> createState() => _CreateCommunitySheetState();
}

class _CreateCommunitySheetState extends State<_CreateCommunitySheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;

  _CommunityKind _kind = _CommunityKind.group;
  String? _error;

  String _t(String key) => widget.l10n.text(key);

  Color get _background =>
      widget.isDark ? AppColors.darkSurface : AppColors.lightSurface;

  Color get _fieldBackground =>
      widget.isDark ? AppColors.darkField : AppColors.lightField;

  Color get _primaryText =>
      widget.isDark ? AppColors.darkText : AppColors.lightText;

  Color get _secondaryText => widget.isDark
      ? AppColors.darkSecondaryText
      : AppColors.lightSecondaryText;

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController();
    _kind = widget.initialKind;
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

    Navigator.of(
      context,
    ).pop(_CommunityDraft(name: name, description: description, kind: _kind));
  }

  @override
  Widget build(BuildContext context) {
    final responsive = Responsive(context);

    return Container(
      decoration: BoxDecoration(
        color: _background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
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
                    color: AppColors.error,
                    fontSize: 11,
                  ),
                ),
              ],
              SizedBox(height: responsive.s(18)),
              SizedBox(
                width: double.infinity,
                height: responsive.s(48),
                child: FilledButton(
                  onPressed: _nameController.text.trim().isEmpty
                      ? null
                      : _create,
                  child: Text(_t('communitiesCreateButton')),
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
      onChanged: controller == _nameController ? (_) => setState(() {}) : null,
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
        counterStyle: TextStyle(color: _secondaryText, fontSize: 9),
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
          borderSide: BorderSide(color: _secondaryText.withValues(alpha: 0.5)),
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
              ? (widget.isDark ? AppColors.darkRaised : AppColors.lightBorder)
              : _fieldBackground,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: selected
                ? _secondaryText.withValues(alpha: 0.45)
                : AppColors.clear,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 17, color: _primaryText),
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

// ============================================================
// MODELS
// ============================================================

enum _CommunityKind { group, channel }

class _Community {
  final String id;

  final String localName;
  final String localDescription;

  final _CommunityKind kind;
  final IconData icon;

  final bool isVerified;

  int members;
  bool isJoined;

  _Community({
    required this.id,

    required this.localName,
    required this.localDescription,
    required this.kind,
    required this.icon,

    required this.members,
    required this.isJoined,
    required this.isVerified,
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

  const _CategoryData({required this.id, required this.label});
}
