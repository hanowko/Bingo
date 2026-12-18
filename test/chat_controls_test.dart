import 'package:bingo/widgets/chat_controls.dart';
import 'package:bingo/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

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

Widget host(Widget child) => MaterialApp(
  localizationsDelegates: [_Strings(strings)],
  home: Scaffold(body: Center(child: child)),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    strings = await AppLocalizations.load(const Locale('en'));
  });
  testWidgets('empty field switches capture mode, text sends once', (
    tester,
  ) async {
    final draft = TextEditingController();
    addTearDown(draft.dispose);
    var sent = 0;
    await tester.pumpWidget(
      host(ChatSendControl(draft: draft, busy: false, onSend: () => sent++)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.mic_rounded));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.videocam_rounded), findsOneWidget);
    final finger = await tester.startGesture(
      tester.getCenter(find.byIcon(Icons.videocam_rounded)),
    );
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 210));
    expect(find.byType(SnackBar), findsNothing);
    expect(find.byType(Dialog), findsOneWidget);
    await finger.up();
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(sent, 0);
    draft.text = 'hello';
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.send_rounded));
    expect(sent, 1);
    draft.text = '  ';
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.videocam_rounded), findsOneWidget);
  });
  testWidgets('left swipe replies once, short or reverse swipe does nothing', (
    tester,
  ) async {
    var replies = 0;
    await tester.pumpWidget(
      host(
        ReplySwipe(
          animate: true,
          onReply: () => replies++,
          child: const SizedBox(width: 280, height: 60, child: Text('message')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final x in [110.0, -32.0, -120.0]) {
      await tester.drag(find.byType(ReplySwipe), Offset(x, 0));
      await tester.pumpAndSettle();
      expect(replies, x == -120 ? 1 : 0);
    }
    expect(find.text('message'), findsOneWidget);
  });
  testWidgets('all six attachment choices are reachable on a narrow phone', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 540));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    ChatAction? selected;
    await tester.pumpWidget(
      host(
        Builder(
          builder: (c) => TextButton(
            onPressed: () async {
              selected = await showAttachments(c);
            },
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    for (final name in [
      'Gallery',
      'Camera',
      'File',
      'Contact',
      'Location',
      'Poll',
    ]) {
      expect(find.text(name), findsOneWidget);
    }
    await tester.tap(find.text('Poll'));
    await tester.pumpAndSettle();
    expect(selected, ChatAction.poll);
  });
}
