import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Serialize writes so closing and immediately reopening a route sees its draft.
class ChatDrafts {
  static const _storage = FlutterSecureStorage();
  static Future<void> _tail = Future.value();

  final String _key;
  ChatDrafts(int user, int conversation)
    : _key = 'bingo_draft_${user}_$conversation';

  Future<T?> _queue<T>(Future<T?> Function() operation) {
    final result = _tail.then<T?>((_) async {
      try {
        return await operation();
      } catch (_) {
        // A platform storage error must not prevent messaging.
        return null;
      }
    });
    _tail = result.then<void>((_) {});
    return result;
  }

  Future<Map<String, dynamic>?> read() => _queue(() async {
    final raw = await _storage.read(key: _key);
    return raw == null ? null : jsonDecode(raw) as Map<String, dynamic>;
  });

  Future<void> save(
    String text, {
    String? clientKey,
    int? replyId,
    String? quote,
  }) => _queue<void>(() async {
    if (text.isEmpty) {
      await _storage.delete(key: _key);
      return;
    }
    await _storage.write(
      key: _key,
      value: jsonEncode({
        'text': text,
        'clientKey': clientKey,
        'replyId': replyId,
        'quote': quote,
      }),
    );
  });

  Future<void> acknowledge(String clientKey) => _queue<void>(() async {
    final raw = await _storage.read(key: _key);
    if (raw != null && jsonDecode(raw)['clientKey'] == clientKey) {
      await _storage.delete(key: _key);
    }
  });
}
