import 'dart:async';
import 'dart:convert';

import 'package:bingo/screens/contacts_screen.dart';
import 'package:bingo/services/chat_api_service.dart';
import 'package:bingo/widgets/people_picker.dart';
import 'package:bingo/widgets/bingo_states.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const alex = ChatUser(id: 2, username: 'alex', displayName: 'Алексей');
  const kate = ChatUser(id: 3, username: 'kate', displayName: 'Екатерина');
  const friends = [LocalContact(kate, friend: true), LocalContact(alex)];
  test('directory filters names, @handles and local friends separately', () {
    expect(visibleContacts(friends, '').first.user.id, alex.id);
    expect(visibleContacts(friends, '@KATE').single.user.id, kate.id);
    expect(visibleContacts(friends, 'Але').single.user.id, alex.id);
    expect(visibleContacts(friends, '', friends: true).single.user.id, kate.id);
  });
  testWidgets('empty contacts are plain text and isolated per account', (
    t,
  ) async {
    FlutterSecureStorage.setMockInitialValues({
      'bingo.contacts.8': jsonEncode(friends),
    });
    await t.pumpWidget(
      MaterialApp(
        home: ContactsScreen(
          me: 7,
          username: 'test',
          recent: const [],
          write: (_) async {},
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('No contacts yet'), findsOneWidget);
    expect(find.byType(BingoEmpty), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    expect(find.byType(Card), findsNothing);
    expect(find.text('Алексей'), findsNothing);
  });
  testWidgets(
    'add from recent, message and mark local friend on a small phone',
    (t) async {
      t.view.physicalSize = const Size(320, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      FlutterSecureStorage.setMockInitialValues({});
      int? recipient;
      await t.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 640),
              textScaler: TextScaler.linear(1.35),
            ),
            child: ContactsScreen(
              me: 7,
              username: 'test',
              recent: const [alex],
              write: (u) async {
                recipient = u.id;
              },
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.byIcon(Icons.person_add_alt_1_rounded));
      await t.pumpAndSettle();
      await t.tap(find.text('By name or username'));
      await t.pumpAndSettle();
      await t.tap(find.text('Алексей'));
      await t.pumpAndSettle();
      await t.pump(const Duration(seconds: 4));
      await t.tap(find.byTooltip('Message'));
      await t.pumpAndSettle();
      expect(recipient, 2);
      await t.tap(find.byTooltip('More'));
      await t.pumpAndSettle();
      await t.tap(find.text('Mark as friend'));
      await t.pumpAndSettle();
      await t.tap(find.text('Friends'));
      await t.pumpAndSettle();
      expect(find.text('Алексей'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('late search response cannot replace the next query', (t) async {
    final first = Completer<List<ChatUser>>();
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PeoplePicker(
            me: 7,
            recent: const [],
            adding: false,
            search: (q) async => q == 'a' ? first.future : const [kate],
          ),
        ),
      ),
    );
    await t.enterText(find.byType(TextField), '@a');
    await t.pump(const Duration(milliseconds: 330));
    await t.enterText(find.byType(TextField), 'kate');
    await t.pump(const Duration(milliseconds: 330));
    await t.pump();
    first.complete([alex]);
    await t.pumpAndSettle();
    expect(find.text('Екатерина'), findsOneWidget);
    expect(find.text('Алексей'), findsNothing);
  });
}
