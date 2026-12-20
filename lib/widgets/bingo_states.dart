import 'package:flutter/material.dart';

class BingoEmpty extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onPressed;
  const BingoEmpty({
    super.key,
    required this.title,
    this.action,
    this.onPressed,
  });
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              height: 1.4,
              fontWeight: FontWeight.w500,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          if (action != null && onPressed != null) ...[
            const SizedBox(height: 4),
            TextButton(
              onPressed: onPressed,
              child: Text(action!, textAlign: TextAlign.center),
            ),
          ],
        ],
      ),
    ),
  );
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
