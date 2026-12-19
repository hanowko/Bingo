import 'package:bingo/l10n/app_localizations.dart';
import 'package:bingo/widgets/chat_controls.dart';
import 'package:bingo/widgets/chat_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'chat_controls_test.dart' as harness;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    harness.strings = await AppLocalizations.load(const Locale('en'));
  });
  for (final width in [280, 320, 360, 379, 380, 412]) {
    testWidgets('Call controls stay visible at $width dp', (tester) async {
      final calls = <ChatAction>[];
      await tester.pumpWidget(
        harness.host(
          MediaQuery(
            data: MediaQueryData(
              size: Size(width.toDouble(), 820),
              textScaler: const TextScaler.linear(1.3),
            ),
            child: SizedBox(
              width: width - 20.0,
              child: ChatHeader(
                title: 'Очень длинное имя собеседника',
                subtitle: '@verylongusername',
                onProfile: () {},
                onCall: calls.add,
                menu: IconButton(
                  onPressed: () {},
                  icon: const Icon(Icons.more_vert_rounded),
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      for (final action in [ChatAction.audioCall, ChatAction.videoCall]) {
        final button = find.widgetWithIcon(IconButton, action.icon);
        expect(button.hitTestable(), findsOneWidget);
        expect(tester.getSize(button).width, greaterThanOrEqualTo(48));
        await tester.tap(button);
      }
      expect(calls, [ChatAction.audioCall, ChatAction.videoCall]);
      expect(find.byType(BackButton).hitTestable(), findsOneWidget);
      expect(
        find.byIcon(Icons.more_vert_rounded).hitTestable(),
        findsOneWidget,
      );
    });
  }
}
