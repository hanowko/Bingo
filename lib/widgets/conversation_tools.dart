import 'package:flutter/material.dart';

import '../services/chat_api_service.dart';
import 'bingo_ui.dart';

// The list snapshot counts incoming messages only. The history is newest first.
// Do not guess the boundary if its page hasn't been loaded yet.
int? unreadBoundary(
  List<ChatMessage> messages,
  ChatConversation snapshot,
  int me,
) {
  var remaining = snapshot.unreadCount;
  if (remaining <= 0 || snapshot.lastId <= 0) return null;
  for (final m in messages) {
    if (m.id > snapshot.lastId || m.senderId == me) continue;
    if (--remaining == 0) return m.id;
  }
  return null;
}

String selectedText(List<ChatMessage> messages, Set<int> ids) => messages
    .reversed
    .where((m) => ids.contains(m.id))
    .map((m) => m.body)
    .join('\n\n');

class SelectionBar extends StatelessWidget {
  const SelectionBar({
    super.key,
    required this.count,
    required this.close,
    required this.copy,
    required this.share,
  });
  final int count;
  final VoidCallback close, copy, share;
  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surface,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Row(
        children: [
          IconButton(
            onPressed: close,
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            icon: const Icon(Icons.close_rounded),
          ),
          Expanded(
            child: Text(
              context.words('Выбрано · $count', 'Selected · $count'),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ),
          IconButton(
            onPressed: copy,
            tooltip: context.words('Копировать', 'Copy'),
            icon: const Icon(Icons.copy_rounded),
          ),
          IconButton(
            onPressed: share,
            tooltip: context.words('Поделиться', 'Share'),
            icon: const Icon(Icons.ios_share_rounded),
          ),
        ],
      ),
    ),
  );
}

class UnreadDivider extends StatelessWidget {
  const UnreadDivider({super.key});
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(child: Divider(color: c.outlineVariant)),
          Flexible(
            flex: 5,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: c.secondaryContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                context.words('Непрочитанные', 'Unread messages'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: c.onSecondaryContainer,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          Expanded(child: Divider(color: c.outlineVariant)),
        ],
      ),
    );
  }
}
