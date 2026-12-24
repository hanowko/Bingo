import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

enum LinkState { online, retrying, waiting, restored }

class MobileReads {
  static final state = ValueNotifier(LinkState.online);
  static final refresh = ValueNotifier(0);
  static final _pending = <(String, Uri), Future<http.Response>>{};
  static Timer? _timer;
  static final generationSignal = ValueNotifier(0);
  static int _generation = 0;
  static int get generation => _generation;

  static void reset() {
    generationSignal.value = ++_generation;
    _pending.clear();
    _timer?.cancel();
    state.value = LinkState.online;
  }

  static void _signal(LinkState value, int generation) {
    if (generation != _generation) return;
    if (value == LinkState.online && state.value == LinkState.online) return;
    _timer?.cancel();
    if (value == LinkState.online) {
      state.value = LinkState.restored;
      _timer = Timer(
        const Duration(seconds: 2),
        () => state.value = LinkState.online,
      );
    } else {
      state.value = value;
      if (value == LinkState.waiting) {
        _timer = Timer(const Duration(seconds: 12), () => refresh.value++);
      }
    }
  }

  static Future<http.Response> get(
    http.Client client,
    Uri uri,
    Map<String, String> headers,
    Duration timeout,
  ) {
    final key = (headers['Authorization'] ?? '', uri);
    final gen = generation;
    return _pending.putIfAbsent(
      key,
      () => _read(client, uri, headers, timeout, gen).whenComplete(() {
        if (gen == generation) _pending.remove(key);
      }),
    );
  }

  static Future<http.Response> _read(
    http.Client client,
    Uri uri,
    Map<String, String> headers,
    Duration timeout,
    int gen,
  ) async {
    for (var attempt = 0; ; attempt++) {
      if (gen != generation) throw http.ClientException('Session changed');
      try {
        final response = await client
            .get(uri, headers: headers)
            .timeout(timeout ~/ 2);
        if (!const {408, 502, 503, 504}.contains(response.statusCode)) {
          _signal(LinkState.online, gen);
          return response;
        }
        if (attempt == 1) {
          _signal(LinkState.waiting, gen);
          return response;
        }
      } catch (e) {
        if (e is! TimeoutException && e is! http.ClientException) rethrow;
        if (attempt == 1) {
          _signal(LinkState.waiting, gen);
          rethrow;
        }
      }
      _signal(LinkState.retrying, gen);
      await Future<void>.delayed(const Duration(milliseconds: 450));
    }
  }
}

// One bounded, encrypted snapshot per tab. Only a matching live session may
// display it. Never persist full message history, search results or errors.
class TabSnapshots {
  static const _store = FlutterSecureStorage();
  static const keys = [
    'chats',
    'profile',
    'home',
    'following',
    'popular',
    'saved',
    'communities',
  ];
  static Future<void> _writes = Future.value();

  @visibleForTesting
  static Future<void> flush() => _writes;
  static String scope(String token) =>
      sha256.convert(utf8.encode(token)).toString();

  static Future<void> show(
    String key,
    String token,
    int generation,
    void Function(Map<String, dynamic>) display,
  ) async {
    if (kIsWeb || !keys.contains(key)) return;
    try {
      final raw = await _store.read(key: 'tab_135_$key');
      if (raw == null || generation != MobileReads.generation) return;
      final row = jsonDecode(raw);
      if (row['scope'] == scope(token) &&
          row['expires'] > DateTime.now().millisecondsSinceEpoch) {
        display(row['data'] as Map<String, dynamic>);
      }
    } catch (_) {
      /* A missing or unreadable cache must never block the API. */
    }
  }

  static void save(
    String key,
    String token,
    int generation,
    Map<String, dynamic> data,
  ) {
    if (kIsWeb || !keys.contains(key)) return;
    _writes = _writes
        .then((_) async {
          if (generation != MobileReads.generation) return;
          final raw = jsonEncode({
            'scope': scope(token),
            'data': data,
            'expires': DateTime.now()
                .add(const Duration(hours: 12))
                .millisecondsSinceEpoch,
          });
          if (utf8.encode(raw).length > 96000) {
            await _store.delete(key: 'tab_135_$key');
            return;
          }
          await _store.write(key: 'tab_135_$key', value: raw);
        })
        .catchError((Object _) {});
  }

  static Future<void> clear() {
    return _writes = _writes.then((_) async {
      for (final key in keys) {
        try {
          await _store.delete(key: 'tab_135_$key');
        } catch (_) {}
      }
    });
  }
}
