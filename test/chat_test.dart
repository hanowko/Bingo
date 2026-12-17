import 'package:bingo/services/chat_api_service.dart';
import 'package:bingo/services/chat_drafts.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

ChatConversation chat(int id, int last, [int unread = 0]) =>
    ChatConversation.fromJson({
      'conversationId': id,
      'lastId': last,
      'unreadCount': unread.toString(),
    });

ChatMessage message(int id, int sender) => ChatMessage.fromJson({
  'conversationId': 1,
  'id': id,
  'senderId': sender,
  'body': 'hello',
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'drafts isolate users and chats, and late receipts preserve edits',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      final drafts = ChatDrafts(1, 2);
      await drafts.save(
        'text',
        clientKey: 'key',
        replyId: 5,
        quote: 'original',
      );
      expect((await ChatDrafts(1, 2).read())?['replyId'], 5);
      expect(await ChatDrafts(2, 2).read(), isNull);
      expect(await ChatDrafts(1, 3).read(), isNull);
      await drafts.save('new');
      await drafts.acknowledge('key');
      expect((await drafts.read())?['text'], 'new');
      await drafts.save('new', clientKey: 'next');
      await drafts.acknowledge('next');
      expect(await drafts.read(), isNull);
    },
  );
  test('only new incoming messages increase the badge', () {
    final updated = chat(1, 2, 4).withMessage(message(3, 7), 8);
    expect(updated.unreadCount, 5);
    expect(updated.withMessage(message(3, 7), 8), same(updated));
    expect(updated.withMessage(message(2, 7), 8), same(updated));
    expect(updated.withMessage(message(4, 8), 8).unreadCount, 5);
    expect(ChatConversation.fromJson({}).unreadCount, 0);
  });

  test('a live update preserves unrelated changes in the snapshot', () {
    final result = ChatConversation.mergeSnapshot(
      [chat(1, 10, 2), chat(2, 3)],
      [chat(3, 9), chat(1, 8), chat(2, 6, 1)],
    );
    expect(result.map((c) => c.lastId), [10, 9, 6]);
    expect(result.map((c) => c.unreadCount), [2, 0, 1]);
  });

  test('read receipts refresh counts even with the same last message', () {
    final result = ChatConversation.mergeSnapshot(
      [chat(1, 4, 3)],
      [chat(1, 4)],
    );
    expect(result.single.unreadCount, 0);
  });
}
