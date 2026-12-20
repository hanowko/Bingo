import 'package:bingo/services/chat_api_service.dart';
import 'package:bingo/services/chat_folders.dart';
import 'package:bingo/widgets/chat_list_tools.dart';
import 'package:bingo/widgets/conversation_tools.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final messages = [
    for (final i in [9, 8, 7, 5])
      ChatMessage.fromJson({
        'id': i,
        'senderId': i == 7 ? 1 : 2,
        'body': 'text $i',
      }),
  ];
  test('unread marker ignores live arrivals and own replies, waits for older pages', () {
    final snapshot = ChatConversation.fromJson({
      'conversationId': 1,
      'lastId': 8,
      'unreadCount': 2,
    });
    expect(unreadBoundary(messages.sublist(0, 3), snapshot, 1), isNull);
    expect(unreadBoundary(messages, snapshot, 1), 5);
    expect(
      unreadBoundary(messages, ChatConversation.fromJson({'lastId': 8}), 1),
      isNull,
    );
  });
  test('selection copies only chosen messages in chronological order', () {
    expect(selectedText(messages, {9, 5, 7}), 'text 5\n\ntext 7\n\ntext 9');
  });
  testWidgets('swipe directions and short drags keep the chat row usable', (
    t,
  ) async {
    final flags = <ChatFlag>[];
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 300,
            height: 80,
            child: ChatSwipe(
              id: 1,
              pinned: false,
              archived: false,
              onChange: flags.add,
              child: const ColoredBox(color: Colors.white),
            ),
          ),
        ),
      ),
    );
    for (final x in [35.0, 230.0, -230.0]) {
      await t.dragFrom(Offset(x < 0 ? 270 : 20, 40), Offset(x, 0));
      await t.pumpAndSettle();
      expect(find.byType(ChatSwipe), findsOneWidget);
    }
    expect(flags, [ChatFlag.pinned, ChatFlag.archived]);
  });
  testWidgets('active folder scrolls into view at 320 dp and increased type', (
    t,
  ) async {
    await t.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => t.binding.setSurfaceSize(null));
    Widget app(ChatFolder current) => MaterialApp(
      home: Scaffold(
        body: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.35)),
          child: FolderStrip(
            current: current,
            label: (f) =>
                ['Все', 'Непрочитанные', 'Избранное', 'Архив'][f.index],
            unread: 21,
            onChanged: (_) {},
          ),
        ),
      ),
    );
    await t.pumpWidget(app(ChatFolder.inbox));
    await t.pumpAndSettle();
    await t.pumpWidget(app(ChatFolder.archive));
    await t.pumpAndSettle();
    expect(find.text('Архив').hitTestable(), findsOneWidget);
    expect(t.getBottomRight(find.text('Архив')).dx, lessThanOrEqualTo(320));
  });
}
