import 'package:bingo/core/theme/appearance.dart';
import 'package:bingo/core/theme/app_theme.dart';
import 'package:bingo/l10n/app_localizations.dart';
import 'package:bingo/screens/settings_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Strings extends LocalizationsDelegate<AppLocalizations> {
  final AppLocalizations strings;
  const _Strings(this.strings);
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalizations> load(Locale locale) => SynchronousFuture(strings);
  @override
  bool shouldReload(_Strings old) => false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppLocalizations strings;
  setUpAll(() async {
    strings = await AppLocalizations.load(const Locale('en'));
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Appearance.current.restore();
  });
  test('appearance survives restart and keeps the selected language', () async {
    final a = Appearance.current;
    a.change(
      mode: ThemeMode.system,
      locale: const Locale('en'),
      scale: 1.15,
      pattern: .7,
      motion: false,
      accent: 0xff0099aa,
    );
    await Future<void>.delayed(Duration.zero);
    final next = Appearance();
    await next.restore();
    expect(next.mode, ThemeMode.system);
    expect(next.locale, const Locale('en'));
    expect(next.motion, false);
    expect(next.scale, 1.15);
    expect(next.pattern, .7);
    expect(next.accent, 0xff0099aa);
  });
  test('even black and white accents remain legible on both surfaces', () {
    for (final accent in [...Appearance.swatches, 0xffffffff, 0xff000000]) {
      Appearance.current.change(accent: accent);
      for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
        final c = theme.colorScheme;
        final a = c.primary.computeLuminance() + .05;
        for (final color in [c.surface, c.onPrimary]) {
          final b = color.computeLuminance() + .05;
          expect(a > b ? a / b : b / a, greaterThanOrEqualTo(4.5));
        }
      }
    }
  });
  testWidgets(
    'small phone can select a colour, reset and see release details',
    (tester) async {
      PackageInfo.setMockInitialValues(
        appName: 'Bingo',
        packageName: 'com.hanowko.bingo',
        version: '1.1.0',
        buildNumber: '1004',
        buildSignature: '',
      );
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          localizationsDelegates: [_Strings(strings)],
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 640),
              textScaler: TextScaler.linear(1.2),
            ),
            child: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Blue'));
      await tester.pumpAndSettle();
      expect(Appearance.current.accent, Appearance.swatches[1]);
      await tester.scrollUntilVisible(
        find.text('Reset appearance'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset appearance'));
      await tester.pumpAndSettle();
      expect(Appearance.current.accent, 0);
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(find.text('Bingo 1.1.0 (1004)'), findsOneWidget);
      expect(find.text('Check for updates'), findsOneWidget);
    },
  );
}
