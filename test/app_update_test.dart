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
      'name': name,
      'browser_download_url':
          'https://$host/hanowko/Bingo/releases/download/v1.0.0%2B42/$name',
    },
  ],
};

void main() {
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
          localizationsDelegates: const [AppLocalizations.delegate],
          home: UpdateBanner(
            key: UniqueKey(),
            check: () async =>
                AppUpdate('1.0.0', build, Uri.https('github.com')),
            child: const Text('Bingo'),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await render(42);
    expect(find.text('Update'), findsOneWidget);
    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();
    expect(find.text('Bingo'), findsOneWidget);
    await render(42);
    expect(find.text('Update'), findsNothing);
    await render(43);
    expect(find.text('Update'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
