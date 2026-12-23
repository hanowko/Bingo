import 'package:bingo/screens/auth_screen.dart';
import 'package:bingo/screens/registration_screen.dart';
import 'package:bingo/screens/forgot_password_screen.dart';
import 'package:bingo/widgets/telegram_auth.dart';
import 'package:bingo/l10n/app_localizations.dart';
import 'package:bingo/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'chat_controls_test.dart' as harness;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    harness.strings = await AppLocalizations.load(const Locale('en'));
  });

  Future<void> tapText(WidgetTester t, String label) async {
    final button = find.text(label);
    await t.ensureVisible(button);
    await t.pumpAndSettle();
    await t.tap(button);
    await t.pumpAndSettle();
  }

  testWidgets(
    'phone registration offers the public bot and preserves edited contact',
    (t) async {
      await t.binding.setSurfaceSize(const Size(340, 590));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(harness.host(const RegistrationScreen(isDark: false)));
      await t.enterText(find.byType(TextField), 'tester');
      await tapText(t, 'Continue');
      await t.enterText(find.byType(TextField), '+12025550123');
      await tapText(t, 'Continue');
      expect(find.text('@BingoAuthBot'), findsOneWidget);
      expect(find.text('Send code'), findsOneWidget);
      await tapText(t, 'Change');
      await t.enterText(find.byType(TextField), 'test@example.org');
      await tapText(t, 'Continue');
      expect(find.text('@BingoAuthBot'), findsNothing);
      expect(find.text('Send code'), findsOneWidget);
    },
  );

  testWidgets('password recovery shows bot only for a phone', (t) async {
    await t.pumpWidget(harness.host(const ForgotPasswordScreen(isDark: true)));
    await t.enterText(find.byType(TextField), '+12025550123');
    await t.pumpAndSettle();
    expect(find.text('@BingoAuthBot'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'test@example.org');
    await t.pumpAndSettle();
    expect(find.text('@BingoAuthBot'), findsNothing);
  });

  testWidgets(
    'login opens Telegram screen and calls native shortcut without personal data',
    (t) async {
      MethodCall? sent;
      final messenger = t.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(TelegramBotButton.channel, (
        call,
      ) async {
        sent = call;
        return true;
      });
      addTearDown(
        () =>
            messenger.setMockMethodCallHandler(TelegramBotButton.channel, null),
      );
      await t.pumpWidget(harness.host(const AuthScreen(isDark: false)));
      await t.enterText(find.byType(TextField), '+12025550123');
      await tapText(t, 'Log in with Telegram');
      expect(find.text('+12025550123'), findsOneWidget);
      await tapText(t, '@BingoAuthBot');
      expect(sent?.method, 'openBot');
      expect(sent?.arguments, isNull);
    },
  );

  testWidgets('request, retry, and six-digit code with leading zero', (
    t,
  ) async {
    var count = 0;
    String? entered;
    await t.pumpWidget(
      harness.host(
        TelegramLogin(
          initialPhone: '+1 (202) 555-0123',
          request: (phone) async {
            expect(phone, '+12025550123');
            count++;
          },
          verify: (phone, code) async {
            entered = code;
            throw const ApiException('INVALID_CODE');
          },
        ),
      ),
    );
    await tapText(t, 'Send code');
    expect(count, 1);
    expect(find.text('Resend code'), findsNothing);
    await t.enterText(find.byType(TextField), '01a23456');
    await tapText(t, 'Log in');
    expect(entered, '012345');
    expect(find.text('The confirmation code is incorrect.'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(
      harness.host(
        CodeActions(
          telegram: true,
          busy: false,
          sentAt: DateTime.now().subtract(const Duration(minutes: 2)),
          onResend: () async {
            count++;
          },
        ),
      ),
    );
    await tapText(t, 'Resend code');
    expect(count, 2);
  });
}
