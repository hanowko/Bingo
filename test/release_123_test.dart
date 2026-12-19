import 'package:bingo/screens/create_post_screen.dart';
import 'package:bingo/l10n/app_localizations.dart';
import 'package:bingo/widgets/chat_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'chat_controls_test.dart' as harness;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    harness.strings = await AppLocalizations.load(const Locale('en'));
  });

  testWidgets('a failed post stays editable and can be retried', (t) async {
    var attempts = 0;
    String? draft;
    await t.pumpWidget(
      harness.host(
        CreatePostScreen(
          onDraft: (v) => draft = v,
          publish: (v) async {
            expect(v, 'hello');
            if (++attempts == 1) throw Exception('offline');
          },
        ),
      ),
    );
    await t.enterText(find.byType(TextField), 'hello');
    await t.pump();
    await t.tap(find.text('Publish'));
    await t.pumpAndSettle();
    expect(find.text('hello'), findsOneWidget);
    expect(draft, isNull);
    await t.tap(find.text('Retry'));
    await t.pumpAndSettle();
    expect(attempts, 2);
    expect(draft, '');
  });
  testWidgets('system back offers keep editing and save draft', (t) async {
    String? draft;
    await t.pumpWidget(
      harness.host(
        CreatePostScreen(
          initialText: 'draft text',
          onDraft: (v) => draft = v,
          publish: (_) async {},
        ),
      ),
    );
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    await t.tap(find.text('Keep editing'));
    await t.pumpAndSettle();
    expect(find.text('draft text'), findsOneWidget);
    await t.tap(find.byType(BackButton));
    await t.pumpAndSettle();
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(draft, 'draft text');
  });
  testWidgets('compact header gives the name its own row', (t) async {
    await t.pumpWidget(
      harness.host(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.35)),
          child: SizedBox(
            width: 300,
            child: ChatHeader(
              title: 'Mira Kim',
              subtitle: '@mira',
              onProfile: () {},
              onCall: (_) {},
              menu: const Icon(Icons.more_vert),
            ),
          ),
        ),
      ),
    );
    final title = t.renderObject<RenderParagraph>(find.text('Mira Kim'));
    expect(title.didExceedMaxLines, isFalse);
    expect(
      t.getTopLeft(find.byIcon(Icons.more_vert)).dy,
      greaterThan(t.getBottomLeft(find.text('Mira Kim')).dy),
    );
  });
}
