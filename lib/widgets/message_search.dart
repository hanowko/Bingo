import 'package:flutter/material.dart';

import '../services/chat_api_service.dart';
import 'bingo_ui.dart';

class MessageSearch extends StatefulWidget {
  final List<ChatMessage> messages;
  const MessageSearch({super.key, required this.messages});
  @override
  State<MessageSearch> createState() => _SearchState();
}

class _SearchState extends State<MessageSearch> {
  String query = '';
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
                itemCount: matches.length,
                itemBuilder: (c, i) {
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
                    trailing: const Icon(Icons.more_horiz),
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
