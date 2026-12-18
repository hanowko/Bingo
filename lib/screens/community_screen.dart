import 'package:flutter/material.dart';

import '../widgets/bingo_ui.dart';
import '../widgets/bingo_background_pattern.dart';
import '../l10n/app_localizations.dart';

class CommunitySummary {
  final String name, description, type;
  final int count;
  final bool joined, verified, isChannel;
  final IconData icon;
  const CommunitySummary({
    required this.name,
    required this.description,
    required this.type,
    required this.count,
    required this.joined,
    required this.verified,
    required this.icon,
    this.isChannel = false,
  });
}

class CommunityMark extends StatelessWidget {
  final String name;
  final double size;
  const CommunityMark({super.key, required this.name, required this.size});
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w.characters.first)
        .join()
        .toUpperCase();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * .34),
        border: Border.all(width: 2, color: c.surface),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c.primary, Color.lerp(c.primary, c.onPrimary, .16)!],
        ),
      ),
      child: Text(
        initials,
        style: TextStyle(
          fontSize: size * .35,
          fontWeight: FontWeight.w800,
          color: c.onPrimary,
        ),
      ),
    );
  }
}

class CommunityScreen extends StatefulWidget {
  final CommunitySummary data;
  final Future<void> Function(bool) onMembership;
  const CommunityScreen({
    super.key,
    required this.data,
    required this.onMembership,
  });
  @override
  State<CommunityScreen> createState() => _CommunityState();
}

class _CommunityState extends State<CommunityScreen> {
  late bool joined = widget.data.joined;
  late int count = widget.data.count;
  bool busy = false;
  Future<void> change() async {
    if (busy) return;
    final t = AppLocalizations.of(context).text;
    if (joined) {
      final leave = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(c.words('Покинуть сообщество?', 'Leave community?')),
          content: Text(widget.data.name),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(MaterialLocalizations.of(c).cancelButtonLabel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(
                widget.data.isChannel
                    ? context.words('Отписаться', 'Unsubscribe')
                    : t('communitiesLeave'),
              ),
            ),
          ],
        ),
      );
      if (!mounted || leave != true || busy) return;
    }
    setState(() => busy = true);
    try {
      await widget.onMembership(!joined);
      if (mounted) {
        setState(() {
          joined = !joined;
          count += joined ? 1 : -1;
        });
      }
    } catch (_) {
      if (mounted) bingoNotice(context, t('profileNetworkError'));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  int section = 0;
  void details() {
    final d = widget.data, w = context.words;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(d.name, style: Theme.of(c).textTheme.titleLarge),
              const SizedBox(height: 10),
              SelectableText(
                d.description.trim().isEmpty
                    ? AppLocalizations.of(c).text('communitiesNoDescription')
                    : d.description,
                style: TextStyle(
                  height: 1.45,
                  color: Theme.of(c).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 20),
              BingoCard(
                children: [
                  BingoRow(
                    Icons.people_outline_rounded,
                    d.isChannel
                        ? w('Подписчики', 'Subscribers')
                        : w('Участники', 'Members'),
                    subtitle: count.toString(),
                  ),
                  BingoRow(
                    Icons.admin_panel_settings_outlined,
                    w('Роли и права', 'Roles and permissions'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data,
        c = Theme.of(context).colorScheme,
        w = context.words,
        t = AppLocalizations.of(context).text;
    final channel = d.isChannel;
    final members = channel
        ? w('Подписчики', 'Subscribers')
        : w('Участники', 'Members');
    final title = channel
        ? w('О канале', 'About this channel')
        : w('О сообществе', 'About this group');
    final labels = [
      w('Записи', 'Posts'),
      w('Фото', 'Photos'),
      w('Видео', 'Videos'),
      w('Файлы', 'Files'),
    ];
    final brand = d.verified && d.name.trim().toLowerCase() == 'bingo';
    final dark = Theme.of(context).brightness == Brightness.dark;
    final top = MediaQuery.paddingOf(context).top;
    Widget circle(IconData icon, String hint, VoidCallback onTap) =>
        IconButton.filled(
          style: IconButton.styleFrom(
            backgroundColor: Colors.black54,
            foregroundColor: Colors.white,
          ),
          tooltip: hint,
          onPressed: onTap,
          icon: Icon(icon, size: 22),
        );
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: BingoBackgroundPattern(isDark: dark)),
          CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                automaticallyImplyLeading: false,
                backgroundColor: c.surface,
                surfaceTintColor: Colors.transparent,
                leading: Center(
                  child: circle(
                    Icons.arrow_back_rounded,
                    MaterialLocalizations.of(context).backButtonTooltip,
                    () => Navigator.maybePop(context),
                  ),
                ),
                actions: [
                  circle(
                    Icons.ios_share_rounded,
                    w('Поделиться', 'Share'),
                    () => shareText(
                      context,
                      [d.name, d.description].join('\n').trim(),
                    ),
                  ),
                  circle(Icons.more_horiz_rounded, title, details),
                  const SizedBox(width: 8),
                ],
                expandedHeight: 221,
                flexibleSpace: LayoutBuilder(
                  builder: (_, box) {
                    final collapsed = box.maxHeight < top + 103;
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        if (!collapsed)
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            height: 221 + top,
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  bottom: 55,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          c.primaryContainer,
                                          c.primary.withValues(alpha: .62),
                                        ],
                                      ),
                                    ),
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        BingoBackgroundPattern(isDark: dark),
                                        Positioned(
                                          right: 12,
                                          bottom: -36,
                                          child: Transform.rotate(
                                            angle: -.18,
                                            child: Icon(
                                              d.icon,
                                              color: c.onPrimary.withValues(
                                                alpha: .26,
                                              ),
                                              size: 166,
                                            ),
                                          ),
                                        ),
                                        const DecoratedBox(
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                              colors: [
                                                Colors.black45,
                                                Colors.transparent,
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: 16,
                                  right: 16,
                                  bottom: 0,
                                  child: SizedBox(
                                    height: 55,
                                    child: Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        Positioned(
                                          top: -43,
                                          left: 0,
                                          child: Container(
                                            width: 94,
                                            height: 94,
                                            padding: const EdgeInsets.all(3),
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: c.surface,
                                            ),
                                            child: ClipOval(
                                              child: brand
                                                  ? ColoredBox(
                                                      color: Colors.black,
                                                      child: Image.asset(
                                                        'assets/images/logo.png',
                                                      ),
                                                    )
                                                  : CommunityMark(
                                                      name: d.name,
                                                      size: 88,
                                                    ),
                                            ),
                                          ),
                                        ),
                                        Positioned.fill(
                                          left: 104,
                                          child: Align(
                                            alignment: Alignment.centerLeft,
                                            child: InkWell(
                                              onTap: () => unavailable(context),
                                              child: Text(
                                                '$members · $count',
                                                style: TextStyle(
                                                  color: c.onSurfaceVariant,
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (collapsed)
                          Padding(
                            padding: EdgeInsets.fromLTRB(64, top, 112, 0),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                d.name,
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                                style: TextStyle(
                                  color: c.onSurface,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 18,
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
              SliverToBoxAdapter(
                child: Material(
                  color: c.surface,
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(24),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                d.name,
                                style: TextStyle(
                                  color: c.onSurface,
                                  fontSize: 23,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            if (d.verified) ...[
                              const SizedBox(width: 6),
                              Icon(
                                Icons.verified_rounded,
                                color: c.primary,
                                size: 19,
                              ),
                            ],
                          ],
                        ),
                        if (d.description.trim().isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            d.description,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              height: 1.4,
                              color: c.onSurface,
                              fontSize: 14,
                            ),
                          ),
                        ],
                        InkWell(
                          onTap: details,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.info_outline,
                                  size: 17,
                                  color: c.primary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  title,
                                  style: TextStyle(
                                    color: c.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 17,
                                  color: c.primary,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: busy ? null : change,
                                style: FilledButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                  backgroundColor: joined
                                      ? c.surfaceContainerHighest
                                      : c.primary,
                                  foregroundColor: joined
                                      ? c.onSurface
                                      : c.onPrimary,
                                ),
                                icon: busy
                                    ? const SizedBox.square(
                                        dimension: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Icon(
                                        joined
                                            ? Icons.check_rounded
                                            : Icons.add_rounded,
                                        size: 20,
                                      ),
                                label: Text(
                                  joined
                                      ? (channel
                                            ? w('Вы подписаны', 'Subscribed')
                                            : w('Вы участник', 'Joined'))
                                      : (channel
                                            ? w('Подписаться', 'Subscribe')
                                            : t('communitiesJoin')),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton.filledTonal(
                              tooltip: w('Сообщение', 'Message'),
                              onPressed: () => unavailable(context),
                              icon: const Icon(
                                Icons.chat_bubble_outline_rounded,
                              ),
                            ),
                            const SizedBox(width: 4),
                            IconButton.filledTonal(
                              tooltip: w('Уведомления', 'Notifications'),
                              onPressed: () => unavailable(context),
                              icon: const Icon(
                                Icons.notifications_none_rounded,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(10, 12, 10, 0),
                sliver: SliverToBoxAdapter(
                  child: BingoCard(
                    children: [
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final (i, name) in labels.indexed)
                              Semantics(
                                selected: section == i,
                                button: true,
                                child: InkWell(
                                  onTap: () => setState(() => section = i),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 16,
                                    ),
                                    decoration: BoxDecoration(
                                      border: Border(
                                        bottom: BorderSide(
                                          width: 2,
                                          color: section == i
                                              ? c.primary
                                              : Colors.transparent,
                                        ),
                                      ),
                                    ),
                                    child: Text(
                                      name,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: section == i
                                            ? c.primary
                                            : c.onSurfaceVariant,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      if (section == 0)
                        ListTile(
                          leading: Icon(Icons.edit_outlined, color: c.primary),
                          title: Text(
                            w('Предложить запись', 'Suggest a post'),
                            style: const TextStyle(fontSize: 14),
                          ),
                          trailing: const Icon(
                            Icons.add_photo_alternate_outlined,
                          ),
                          onTap: () => unavailable(context),
                        ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 10, 10, 26),
                    child: BingoCard(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 22, 16, 28),
                          child: Column(
                            children: [
                              Icon(
                                [
                                  Icons.article_outlined,
                                  Icons.photo_library_outlined,
                                  Icons.video_library_outlined,
                                  Icons.folder_outlined,
                                ][section],
                                size: 38,
                                color: c.onSurfaceVariant,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                [
                                  w(
                                    'Здесь будут записи',
                                    'Posts will appear here',
                                  ),
                                  w(
                                    'Здесь будут фотографии',
                                    'Photos will appear here',
                                  ),
                                  w(
                                    'Здесь будут видео',
                                    'Videos will appear here',
                                  ),
                                  w(
                                    'Здесь будут файлы',
                                    'Files will appear here',
                                  ),
                                ][section],
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                  color: c.onSurface,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                channel
                                    ? w(
                                        'Материалы канала пока недоступны',
                                        'Channel content is not available yet',
                                      )
                                    : w(
                                        'Материалы сообщества пока недоступны',
                                        'Group content is not available yet',
                                      ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
