import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:flutter/services.dart';
import 'package:bingo/services/app_update.dart';
import 'package:bingo/widgets/update_banner.dart';
import 'package:bingo/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> release({
  String host = 'github.com',
  String name = 'Bingo.apk',
}) => {
  'draft': false,
  'prerelease': false,
  'tag_name': 'v1.0.0+42',
  'assets': [
    {
      'state': 'uploaded',
      'size': 100,
      'digest': 'sha256:${'a' * 64}',
      'name': name,
      'browser_download_url':
          'https://$host/hanowko/Bingo/releases/download/v1.0.0%2B42/$name',
    },
  ],
};

class _Strings extends LocalizationsDelegate<AppLocalizations> {
  final AppLocalizations strings;
  const _Strings(this.strings);
  @override
  bool isSupported(Locale locale) => locale.languageCode == 'en';
  @override
  Future<AppLocalizations> load(Locale locale) => SynchronousFuture(strings);
  @override
  bool shouldReload(_Strings old) => false;
}

late AppLocalizations strings;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    strings = await AppLocalizations.load(const Locale('en'));
  });
  test('missing SHA-256 and oversized APKs are rejected', () {
    final item = release();
    final asset = item['assets'][0];
    asset['size'] = 536870913;
    expect(AppUpdate.parse(item, 1), isNull);
    asset['size'] = 10;
    asset['digest'] = 'sha256:bad';
    expect(AppUpdate.parse(item, 1), isNull);
    asset.remove('digest');
    expect(AppUpdate.parse(item, 1), isNull);
  });

  testWidgets(
    'root navigator shows progress then requests Android installation',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final nav = GlobalKey<NavigatorState>();
      final messenger = tester.binding.defaultBinaryMessenger;
      const channel = MethodChannel('bingo/updates');
      final download = Completer<bool>();
      final calls = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        if (call.method == 'download') return download.future;
        return calls.length <= 3 ? 'permission' : 'opened';
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await tester.binding.setSurfaceSize(const Size(351, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: nav,
          localizationsDelegates: [_Strings(strings)],
          builder: (context, child) => UpdateBanner(
            navigatorKey: nav,
            check: () async => AppUpdate.parse(release(), 1),
            child: child!,
          ),
          home: const Scaffold(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Update Bingo'), findsOneWidget);
      expect(calls, isEmpty);
      await tester.tap(find.text('Download and install'));
      await tester.pump();
      await messenger.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(const MethodCall('progress', 52)),
        (_) {},
      );
      await tester.pump();
      expect(find.text('52%'), findsOneWidget);
      expect(calls, ['download']);
      download.complete(true);
      await tester.pumpAndSettle();
      expect(calls, ['download', 'install']);
      expect(find.text('Open settings'), findsOneWidget);
      await tester.tap(find.text('Open settings'));
      await tester.pumpAndSettle();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Install update'), findsOneWidget);
      expect(calls, ['download', 'install', 'install', 'install']);
      await tester.pumpWidget(const SizedBox());
    },
  );

  test('only newer build codes trigger a prompt', () {
    expect(AppUpdate.parse(release(), 41)?.build, 42);
    expect(AppUpdate.parse(release(), 42), isNull);
    expect(AppUpdate.parse(release(), 43), isNull);
  });
  test('ignore drafts, incomplete releases and unrelated links', () {
    for (final item in [
      release()..['draft'] = true,
      release()..['prerelease'] = true,
      release()..['tag_name'] = 'v1.0',
      release()..['assets'] = [],
      release(host: 'example.com'),
      release(name: 'debug.apk'),
    ]) {
      expect(AppUpdate.parse(item, 1), isNull);
    }
  });
  testWidgets('Later persists for one build and keeps the screen usable', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    Future<void> render(int build) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: [_Strings(strings)],
          home: UpdateBanner(
            key: UniqueKey(),
            check: () async => AppUpdate(
              '1.0.0',
              build,
              Uri.https('github.com'),
              size: 1048576,
              digest: 'a' * 64,
            ),
            child: const Text('Bingo'),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await render(42);
    expect(find.text('Bingo 1.0.0 (42) · 1.0 MB'), findsOneWidget);
    expect(find.text('Download and install'), findsOneWidget);
    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();
    expect(find.text('Bingo'), findsOneWidget);
    await render(42);
    expect(find.text('Download and install'), findsNothing);
    await render(43);
    expect(find.text('Download and install'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
