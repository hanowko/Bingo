import 'dart:convert';
import 'dart:io';

import 'package:bingo/services/api_service.dart';
import 'package:bingo/services/bingo_tls.dart';
import 'package:bingo/services/profile_api_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('HTTPS is required for the API, including custom builds', () {
    expect(ApiService.baseUrl, 'https://d2.linterna.cloud:4053');
    expect(
      ApiService.secureOrigin('https://host.example/'),
      'https://host.example',
    );
    for (final url in [
      'http://host.example',
      'https://user@host.example',
      '//host.example',
    ]) {
      expect(() => ApiService.secureOrigin(url), throwsArgumentError);
    }
  });
  test('only upgrade old Bingo media and reject insecure third parties', () {
    final url = ProfileApiService.resolveMediaUrl;
    expect(url('/uploads/a.jpg'), '${ApiService.baseUrl}/uploads/a.jpg');
    expect(
      url('http://d2.linterna.cloud:4053/uploads/a.jpg'),
      '${ApiService.baseUrl}/uploads/a.jpg',
    );
    expect(url('https://example.org/a.jpg'), 'https://example.org/a.jpg');
    expect(url('http://example.org/a.jpg'), isNull);
    expect(url('http://d2.linterna.cloud:4069/pic'), isNull);
    expect(url('//example.org/a.jpg'), isNull);
    expect(url('file:///tmp/test'), isNull);
  });
  test('bundled TLS certificate is readable and matches DER', () async {
    final pem = await rootBundle.loadString('assets/tls/bingo-api.pem');
    expect(pem, isNot(contains('PRIVATE KEY')));
    final der = await rootBundle.load('assets/tls/bingo-api.der');
    expect(
      base64Decode(
        pem
            .split('\n')
            .where((s) => !s.startsWith('---'))
            .join()
            .replaceAll('\r', ''),
      ),
      der.buffer.asUint8List(der.offsetInBytes, der.lengthInBytes),
    );
    await configureBingoTls();
    expect(SecurityContext.defaultContext, isNotNull);
  });
}
