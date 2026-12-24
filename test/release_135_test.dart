import 'dart:async';

import 'package:bingo/services/api_service.dart';
import 'package:bingo/services/mobile_reads.dart';
import 'package:bingo/services/profile_api_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final uri = Uri.https('example.org', '/api/conversations');
  const timeout = Duration(seconds: 20);
  const headers = {'Authorization': 'Bearer first'};
  tearDown(MobileReads.reset);

  test('concurrent reads share a request within a session only', () async {
    var calls = 0;
    final ready = Completer<void>();
    final client = MockClient((request) async {
      calls++;
      await ready.future;
      return http.Response('ok', 200);
    });
    final a = MobileReads.get(client, uri, headers, timeout);
    final b = MobileReads.get(client, uri, headers, timeout);
    final c = MobileReads.get(client, uri, {
      'Authorization': 'Bearer second',
    }, timeout);
    ready.complete();
    await Future.wait([a, b, c]);
    expect(calls, 2);
  });
  test('retry transient failures once and recover', () async {
    var calls = 0;
    final client = MockClient(
      (request) async => http.Response('', ++calls == 1 ? 503 : 200),
    );
    expect(
      (await MobileReads.get(client, uri, headers, timeout)).statusCode,
      200,
    );
    expect(calls, 2);
    expect(MobileReads.state.value, LinkState.restored);
  });
  test('never retry auth and membership errors', () async {
    for (final status in [401, 403, 404, 429]) {
      var calls = 0;
      final client = MockClient((request) async {
        calls++;
        return http.Response('', status);
      });
      expect(
        (await MobileReads.get(client, uri, headers, timeout)).statusCode,
        status,
      );
      expect(calls, 1);
    }
  });
  test('session snapshots are isolated and removed on sign-out', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final gen = MobileReads.generation;
    TabSnapshots.save('chats', 'one', gen, {'count': 3});
    await TabSnapshots.flush();
    final results = <int>[];
    void show(Map<String, dynamic> row) => results.add(row['count']);
    await TabSnapshots.show('chats', 'two', gen, show);
    await TabSnapshots.show('chats', 'one', gen, show);
    await TabSnapshots.clear();
    await TabSnapshots.show('chats', 'one', gen, show);
    expect(results, [3]);
  });
  test('size parameters are confined to Bingo uploads', () {
    final base = ApiService.baseUrl;
    expect(
      ProfileApiService.preview('$base/uploads/a.png', 128),
      '$base/uploads/a.png?w=128',
    );
    expect(
      ProfileApiService.preview('https://example.org/a.png', 128),
      'https://example.org/a.png',
    );
  });
}
