import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

class BingoNavigation extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onSelect;
  const BingoNavigation({
    super.key,
    required this.selected,
    required this.onSelect,
  });
  static const items = [
    ('feedTabFeed', Icons.home_outlined, Icons.home_rounded),
    ('feedTabCommunities', Icons.groups_outlined, Icons.groups_rounded),
    (
      'feedTabChats',
      Icons.chat_bubble_outline_rounded,
      Icons.chat_bubble_rounded,
    ),
    ('feedTabProfile', Icons.person_outline_rounded, Icons.person_rounded),
  ];
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final t = AppLocalizations.of(context).text;
    final motion = !MediaQuery.disableAnimationsOf(context);
    return Material(
      color: colors.surfaceContainerLowest,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.outline, width: .6)),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: List.generate(items.length, (i) {
              final active = i == selected;
              final item = items[i];
              final ink = active ? colors.primary : colors.onSurfaceVariant;
              return Expanded(
                flex: i == 1 ? 13 : 10,
                child: Semantics(
                  selected: active,
                  button: true,
                  child: InkWell(
                    splashFactory: NoSplash.splashFactory,
                    overlayColor: const WidgetStatePropertyAll(
                      Colors.transparent,
                    ),
                    onTap: () => onSelect(i),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(2, 7, 2, 7),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedContainer(
                            duration: Duration(milliseconds: motion ? 190 : 0),
                            curve: Curves.easeOutCubic,
                            width: active ? 53 : 36,
                            height: 31,
                            decoration: BoxDecoration(
                              color: active
                                  ? colors.primary.withValues(alpha: .115)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Icon(
                              active ? item.$3 : item.$2,
                              color: ink,
                              size: 23,
                            ),
                          ),
                          const SizedBox(height: 4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              t(item.$1),
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: active
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
