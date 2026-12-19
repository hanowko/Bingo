import 'package:flutter/material.dart';

class BingoEmpty extends StatelessWidget {
  final int mascot;
  final String title, detail;
  final String? action;
  final VoidCallback? onPressed;
  const BingoEmpty({
    super.key,
    required this.mascot,
    required this.title,
    this.detail = '',
    this.action,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final light = Theme.of(context).brightness == Brightness.light;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 365),
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            color: colors.surface,
            border: Border.all(color: colors.outlineVariant),
            boxShadow: light
                ? [
                    const BoxShadow(
                      color: Color(0x0B24314A),
                      offset: Offset(0, 6),
                      blurRadius: 18,
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/images/maskots/maskot_$mascot.png',
                height: 104,
                excludeFromSemantics: true,
                fit: BoxFit.contain,
              ),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (detail.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  detail,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    height: 1.45,
                    fontSize: 14,
                  ),
                ),
              ],
              if (action != null) ...[
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: onPressed,
                  child: Text(action!, textAlign: TextAlign.center),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

enum SkeletonKind { feed, rows, messages }

class BingoSkeleton extends StatelessWidget {
  final SkeletonKind kind;
  const BingoSkeleton({super.key, this.kind = SkeletonKind.rows});
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    Widget bar(double fraction, double height) => FractionallySizedBox(
      widthFactor: fraction,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: c.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
    return Semantics(
      label: MaterialLocalizations.of(context).refreshIndicatorSemanticLabel,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        physics: const NeverScrollableScrollPhysics(),
        itemCount: kind == SkeletonKind.feed ? 3 : 7,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, i) => Align(
          alignment: kind == SkeletonKind.messages && i.isOdd
              ? Alignment.centerRight
              : Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: kind == SkeletonKind.messages
                ? (i.isOdd ? .55 : .73)
                : 1,
            child: Material(
              color: c.surface,
              borderRadius: BorderRadius.circular(22),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (kind != SkeletonKind.messages) ...[
                          CircleAvatar(backgroundColor: c.surfaceContainerHigh),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              bar(.48, 12),
                              const SizedBox(height: 10),
                              bar(.82, 10),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (kind == SkeletonKind.feed) ...[
                      const SizedBox(height: 24),
                      bar(1, 14),
                      const SizedBox(height: 10),
                      bar(.66, 14),
                      const SizedBox(height: 26),
                      bar(.37, 24),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
