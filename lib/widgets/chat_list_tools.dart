import 'package:flutter/material.dart';

import '../services/chat_drafts.dart';
import '../services/chat_folders.dart';
import 'bingo_ui.dart';
import 'bingo_filters.dart';

class FolderStrip extends StatefulWidget {
  const FolderStrip({
    super.key,
    required this.current,
    required this.label,
    required this.unread,
    required this.onChanged,
  });
  final ChatFolder current;
  final String Function(ChatFolder) label;
  final int unread;
  final ValueChanged<ChatFolder> onChanged;
  @override
  State<FolderStrip> createState() => _FolderStripState();
}

class _FolderStripState extends State<FolderStrip> {
  final keys = {for (final f in ChatFolder.values) f: GlobalKey()};
  @override
  void initState() {
    super.initState();
    reveal();
  }

  @override
  void didUpdateWidget(FolderStrip old) {
    super.didUpdateWidget(old);
    if (old.current != widget.current || old.unread != widget.unread) reveal();
  }

  void reveal() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    final target = keys[widget.current]!.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(
        target,
        alignment: .5,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 180),
        curve: Curves.easeOut,
      );
    }
  });
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.fromLTRB(12, 0, 8, 10),
    child: Row(
      children: [
        for (final f in ChatFolder.values)
          Padding(
            key: keys[f],
            padding: const EdgeInsets.only(right: 4),
            child: BingoFilter(
              compact: true,
              label: widget.label(f),
              active: widget.current == f,
              select: () => widget.onChanged(f),
              count: f == ChatFolder.unread ? widget.unread : 0,
            ),
          ),
      ],
    ),
  );
}

class ChatSwipe extends StatelessWidget {
  const ChatSwipe({
    super.key,
    required this.id,
    required this.pinned,
    required this.archived,
    required this.onChange,
    required this.child,
  });
  final int id;
  final bool pinned, archived;
  final Widget child;
  final ValueChanged<ChatFlag> onChange;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    Widget side(bool pin) => Container(
      alignment: pin ? Alignment.centerLeft : Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      color: pin ? c.primaryContainer : c.tertiaryContainer,
      child: Icon(
        pin
            ? (pinned ? Icons.push_pin_outlined : Icons.push_pin_rounded)
            : (archived ? Icons.unarchive_rounded : Icons.archive_rounded),
        color: pin ? c.onPrimaryContainer : c.onTertiaryContainer,
        semanticLabel: pin
            ? (pinned
                  ? context.words('Открепить', 'Unpin')
                  : context.words('Закрепить', 'Pin'))
            : (archived
                  ? context.words('Вернуть из архива', 'Unarchive')
                  : context.words('В архив', 'Archive')),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Dismissible(
        key: ValueKey(id),
        background: side(true),
        secondaryBackground: side(false),
        direction: DismissDirection.horizontal,
        confirmDismiss: (direction) async {
          onChange(
            direction == DismissDirection.startToEnd
                ? ChatFlag.pinned
                : ChatFlag.archived,
          );
          return false;
        },
        child: child,
      ),
    );
  }
}

// Read only visible rows. Reopening a chat invalidates just that row.
class DraftPreview extends StatefulWidget {
  const DraftPreview({
    super.key,
    required this.user,
    required this.chat,
    required this.fallback,
  });
  final int user, chat;
  final Widget fallback;
  @override
  State<DraftPreview> createState() => _DraftPreviewState();
}

class _DraftPreviewState extends State<DraftPreview> {
  late final draft = ChatDrafts(widget.user, widget.chat).read();
  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>?>(
    future: draft,
    builder: (c, s) {
      final text = s.data?['text'];
      if (text is! String || text.trim().isEmpty) return widget.fallback;
      final colors = Theme.of(c).colorScheme;
      return Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: c.words('Черновик · ', 'Draft · '),
              style: TextStyle(
                color: colors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
            TextSpan(text: text.trim().replaceAll(RegExp(r'\s+'), ' ')),
          ],
        ),
        style: TextStyle(fontSize: 14, color: colors.onSurfaceVariant),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    },
  );
}
