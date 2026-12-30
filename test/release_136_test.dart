import 'dart:typed_data';

import 'package:bingo/core/theme/app_theme.dart';
import 'package:bingo/core/theme/chat_style.dart';
import 'package:bingo/screens/chat_style_screen.dart';
import 'package:bingo/widgets/chat_wall.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ChatStyle.current.value = const ChatStyle();
  });

  test(
    'chat settings survive a restart and invalid values are bounded',
    () async {
      await ChatStyle.apply(
        const ChatStyle(tint: 2, wall: 3, size: 19, radius: 8, pattern: false),
      );
      ChatStyle.current.value = const ChatStyle();
      await ChatStyle.restore();
      final restored = ChatStyle.current.value;
      expect(
        [
          restored.tint,
          restored.wall,
          restored.size,
          restored.radius,
          restored.pattern,
        ],
        [2, 3, 19, 8, false],
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'bingo.chat.style.v1',
        '{"tint":999,"wall":-1,"size":88,"radius":0}',
      );
      await ChatStyle.restore();
      final safe = ChatStyle.current.value;
      expect([safe.tint, safe.wall, safe.size, safe.radius], [0, 0, 22, 4]);
    },
  );

  test('switching wallpaper removes photo and preserves bubble settings', () {
    final photo = ChatStyle(tint: 4, photo: Uint8List(20));
    expect(photo.copy(shade: .7).photo, same(photo.photo));
    expect(photo.copy(wall: 3).photo, isNull);
    expect(photo.copy(wall: 3).tint, 4);
  });

  test('all message colors remain legible on both themes', () {
    for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
      for (int i = 0; i < ChatStyle.tints.length; i++) {
        final style = ChatStyle(tint: i);
        final bg = style.fill(theme.colorScheme, true).computeLuminance() + .05;
        final fg = style.ink(theme.colorScheme, true).computeLuminance() + .05;
        expect(bg > fg ? bg / fg : fg / bg, greaterThanOrEqualTo(4.5));
      }
    }
  });

  testWidgets(
    'small screen preview stays local until Apply and reset is reversible',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const ChatStyleScreen(),
                  ),
                ),
                child: const Text('edit'),
              ),
            ),
          ),
        ),
      );
      Future<void> open() async {
        await tester.tap(find.text('edit'));
        await tester.pumpAndSettle();
      }

      await open();
      await tester.tap(find.byTooltip('Iris'));
      await tester.pumpAndSettle();
      expect(ChatStyle.current.value.tint, 0);
      expect(tester.widget<ChatWall>(find.byType(ChatWall)).style.tint, 2);
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();
      expect(ChatStyle.current.value.tint, 2);
      await open();
      final reset = find.text('Reset style');
      await tester.ensureVisible(reset);
      await tester.pumpAndSettle();
      await tester.tap(reset);
      await tester.pumpAndSettle();
      expect(tester.widget<ChatWall>(find.byType(ChatWall)).style.tint, 0);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(ChatStyle.current.value.tint, 2);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('offline editor does not show saved photos or gallery access', (
    tester,
  ) async {
    ChatStyle.current.value = ChatStyle(tint: 2, photo: Uint8List(20));
    await tester.pumpWidget(
      const MaterialApp(home: ChatStyleScreen(allowPhoto: false)),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<ChatWall>(find.byType(ChatWall)).style.photo, isNull);
    expect(find.text('Choose photo'), findsNothing);
    expect(find.text('Change photo'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
