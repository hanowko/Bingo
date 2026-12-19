import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bingo/widgets/message_search.dart';
import 'package:bingo/widgets/bingo_states.dart';
import 'package:bingo/core/theme/app_theme.dart';
import 'package:bingo/services/chat_api_service.dart';

ChatMessage row(int id) => ChatMessage.fromJson({'id': id, 'body': 'Post $id'});

void main() {
  testWidgets('reveal distant variable-height messages in both directions', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    final items = List.generate(120, (i) => row(120 - i));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView.builder(
            reverse: true,
            controller: controller,
            itemCount: items.length,
            itemBuilder: (_, i) => SizedBox(
              key: GlobalObjectKey(items[i]),
              height: 45.0 + i % 5 * 35,
              child: Text(items[i].body),
            ),
          ),
        ),
      ),
    );
    for (final i in [90, 1, 65]) {
      final result = revealMessage(
        controller,
        items,
        items[i],
        animate: i != 1,
      );
      await tester.pumpAndSettle();
      expect(await result, isTrue);
      expect(find.text(items[i].body).hitTestable(), findsOneWidget);
    }
  });
  testWidgets('load earlier results without clearing search', (tester) async {
    final items = [row(10)];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MessageSearch(
            messages: items,
            loadOlder: () async {
              items.add(row(3));
              return false;
            },
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'post 3');
    await tester.pumpAndSettle();
    expect(find.text('No matches'), findsOneWidget);
    await tester.tap(find.text('Load earlier messages'));
    await tester.pumpAndSettle();
    expect(find.text('Post 3'), findsOneWidget);
    expect(find.text('Post 10'), findsNothing);
  });
  testWidgets(
    'empty cards and skeletons adapt to narrow screens and both themes',
    (tester) async {
      tester.view.physicalSize = const Size(320, 530);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
        var taps = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: MediaQuery(
                data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
                child: ListView(
                  children: [
                    BingoEmpty(
                      mascot: 1,
                      title: 'Пока нет новых рекомендаций',
                      detail: 'Создайте место для общения по интересам.',
                      action: 'Создать сообщество',
                      onPressed: () => taps++,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byType(FilledButton));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(FilledButton));
        expect(taps, 1);
        for (final kind in SkeletonKind.values) {
          await tester.pumpWidget(
            MaterialApp(
              theme: theme,
              home: Scaffold(body: BingoSkeleton(kind: kind)),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      }
    },
  );
}
