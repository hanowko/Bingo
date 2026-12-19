import 'package:flutter/material.dart';

import '../services/chat_api_service.dart';
import 'bingo_ui.dart';

class MessageSearch extends StatefulWidget {
  final List<ChatMessage> messages;
  final Future<bool> Function()? loadOlder;
  const MessageSearch({super.key, required this.messages, this.loadOlder});
  @override
  State<MessageSearch> createState() => _SearchState();
}

class _SearchState extends State<MessageSearch> {
  String query = '';
  bool loading = false;
  late bool more = widget.loadOlder != null;
  Future<void> older() async {
    if (loading) return;
    setState(() => loading = true);
    final hasMore = await widget.loadOlder!();
    if (mounted) {
      setState(() {
        loading = false;
        more = hasMore;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final matches = widget.messages
        .where((m) => m.body.toLowerCase().contains(query))
        .toList();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: .88,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                autofocus: true,
                onChanged: (s) =>
                    setState(() => query = s.trim().toLowerCase()),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: context.words(
                    'Поиск по переписке',
                    'Search this chat',
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Text(
                '${context.words('Среди загруженных сообщений', 'In loaded messages')} · ${matches.length}',
              ),
            ),
            Expanded(
              child: ListView.builder(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                itemCount:
                    matches.length + (matches.isEmpty ? 1 : 0) + (more ? 1 : 0),
                itemBuilder: (c, i) {
                  if (matches.isEmpty && i == 0) {
                    return ListTile(
                      title: Text(
                        c.words('Совпадений нет', 'No matches'),
                        textAlign: TextAlign.center,
                      ),
                    );
                  }
                  if (i >= matches.length) {
                    return TextButton(
                      onPressed: loading ? null : older,
                      child: Text(
                        loading
                            ? c.words('Загрузка…', 'Loading…')
                            : c.words(
                                'Загрузить более ранние сообщения',
                                'Load earlier messages',
                              ),
                      ),
                    );
                  }
                  final m = matches[i];
                  return ListTile(
                    title: Text(
                      m.body,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      [
                        MaterialLocalizations.of(c)
                            .formatShortDate(m.createdAt),
                        bingoTime(m.createdAt),
                      ].join(' · '),
                    ),
                    trailing: const Icon(Icons.arrow_forward_rounded),
                    onTap: () => Navigator.pop(c, m),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Lazy rows have variable heights. Page towards the target until Flutter
// mounts it, then use its measured bounds for the final alignment.
Future<bool> revealMessage(
  ScrollController scroll,
  List<ChatMessage> items,
  ChatMessage target, {
  required bool animate,
}) async {
  if (!items.contains(target)) return false;
  await WidgetsBinding.instance.endOfFrame;
  int? direction;
  while (scroll.hasClients) {
    final c = GlobalObjectKey(target).currentContext;
    if (c != null && c.mounted) {
      await Scrollable.ensureVisible(
        c,
        alignment: .5,
        duration: Duration(milliseconds: animate ? 230 : 0),
        curve: Curves.easeOutCubic,
      );
      return true;
    }
    final pos = scroll.position;
    final first = items.indexWhere(
      (m) => GlobalObjectKey(m).currentContext != null,
    );
    if (first < 0 || !pos.hasContentDimensions || pos.viewportDimension <= 0) {
      return false;
    }
    // Items are newest-first, including when a live message arrives.
    final step = items[first].id > target.id ? 1 : -1;
    if (direction != null && direction != step) return false;
    direction = step;
    final next = (pos.pixels + step * pos.viewportDimension * .9).clamp(
      pos.minScrollExtent,
      pos.maxScrollExtent,
    );
    if ((next - pos.pixels).abs() < .01) return false;
    scroll.jumpTo(next);
    await WidgetsBinding.instance.endOfFrame;
    if (!scroll.hasClients || scroll.position.isScrollingNotifier.value) {
      return false;
    }
  }
  return false;
}
