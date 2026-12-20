import 'package:flutter/material.dart';

class BingoSearch extends StatelessWidget {
  const BingoSearch({
    super.key,
    required this.hint,
    required this.controller,
    required this.changed,
  });
  final String hint;
  final TextEditingController controller;
  final VoidCallback changed;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final edge = OutlineInputBorder(
      borderRadius: BorderRadius.circular(26),
      borderSide: BorderSide.none,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: TextField(
        controller: controller,
        onChanged: (_) => changed(),
        style: TextStyle(color: c.onSurface, fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: c.onSurfaceVariant, fontSize: 14),
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: controller.text.isEmpty
              ? null
              : IconButton(
                  tooltip: MaterialLocalizations.of(context)
                      .deleteButtonTooltip,
                  onPressed: () {
                    controller.clear();
                    changed();
                  },
                  icon: const Icon(Icons.close_rounded),
                ),
          filled: true,
          fillColor: c.surfaceContainerHigh,
          enabledBorder: edge,
          focusedBorder: edge.copyWith(
            borderSide: BorderSide(color: c.primary),
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
        ),
      ),
    );
  }
}

class BingoFilter extends StatelessWidget {
  const BingoFilter({
    super.key,
    required this.label,
    required this.active,
    required this.select,
    this.count = 0,
    this.compact = false,
  });
  final String label;
  final bool active;
  final VoidCallback select;
  final int count;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final ink = active ? c.onPrimary : c.onSurface;
    return Semantics(
      selected: active,
      button: true,
      child: Material(
        color: active ? c.primary : c.surfaceContainerHigh,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: select,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 7 : 10,
              vertical: compact ? 13 : 10,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    color: ink,
                  ),
                ),
                if (count > 0) ...[
                  SizedBox(width: compact ? 5 : 8),
                  Badge.count(
                    count: count,
                    backgroundColor: ink,
                    textColor: active ? c.primary : c.surface,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
