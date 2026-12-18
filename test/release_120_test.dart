import 'package:bingo/screens/preview_gallery.dart';
import 'package:bingo/screens/settings_screen.dart';
import 'package:bingo/widgets/post_card.dart';
import 'package:bingo/core/theme/app_theme.dart';
import 'package:bingo/services/chat_folders.dart';
import 'package:bingo/services/chat_api_service.dart';
import 'package:bingo/widgets/bingo_ui.dart';
import 'package:bingo/screens/community_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'chat_controls_test.dart' as harness;

import 'package:bingo/l10n/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    harness.strings = await AppLocalizations.load(const Locale('en'));
  });
  test('time is always padded', () {
    expect(bingoTime(DateTime(2026, 1, 1, 3, 7)), '03:07');
  });
  test(
    'folders keep recency, respect account and exclude archived unread chats',
    () async {
      SharedPreferences.setMockInitialValues({});
      final chats = [
        for (final i in [3, 2, 1])
          ChatConversation(
            id: i,
            peerUserId: i,
            peerUsername: 'friend$i',
            peerDisplayName: 'Person $i',
            lastMessage: 'Hi',
            lastMessageAt: null,
            createdAt: null,
            unreadCount: i == 1 ? 0 : 1,
          ),
      ];
      final f = ChatFolders(7);
      await f.toggle(ChatFlag.pinned, 1);
      await f.toggle(ChatFlag.favorite, 2);
      await f.toggle(ChatFlag.archived, 3);
      final next = ChatFolders(7);
      await next.restore();
      expect(next.select(chats, ChatFolder.inbox, '').map((v) => v.id), [1, 2]);
      expect(next.select(chats, ChatFolder.unread, '').single.id, 2);
      expect(next.select(chats, ChatFolder.favorites, 'FRIEND2').single.id, 2);
      expect(next.select(chats, ChatFolder.archive, '').single.id, 3);
      final other = ChatFolders(9);
      await other.restore();
      expect(other.select(chats, ChatFolder.archive, ''), isEmpty);
      await next.toggle(ChatFlag.archived, 3);
      expect(next.select(chats, ChatFolder.inbox, '').map((v) => v.id), [
        1,
        3,
        2,
      ]);
    },
  );
  testWidgets(
    'joining requires a successful callback and leaving requires confirmation',
    (tester) async {
      final requests = <bool>[];
      await tester.pumpWidget(
        harness.host(
          CommunityScreen(
            data: const CommunitySummary(
              name: 'Bingo',
              description: 'Welcome',
              type: 'Channel',
              isChannel: true,
              count: 3,
              joined: false,
              verified: true,
              icon: Icons.campaign,
            ),
            onMembership: (v) async {
              requests.add(v);
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      final button = find.byType(FilledButton);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text('Subscribers · 4'), findsOneWidget);
      expect(find.text('Subscribed'), findsOneWidget);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.byType(TextButton));
      await tester.pumpAndSettle();
      expect(requests, [true]);
      await tester.ensureVisible(find.text('Photos'));
      await tester.tap(find.text('Photos'));
      await tester.pumpAndSettle();
      expect(find.text('Photos will appear here'), findsOneWidget);
    },
  );

  testWidgets('prototypes fit compact phones and expose their sample status', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    for (final p in Prototype.values) {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: PrototypeScreen(p, key: ValueKey(p)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('sample data'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: p.name);
    }
  });
  testWidgets(
    'profile and feed render liked post and comments on a narrow phone',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      for (final inProfile in [false, true]) {
        await tester.pumpWidget(
          harness.host(
            ListView(
              children: [
                Builder(
                  builder: (c) => PostCard(
                    BingoPost.fromRow(c, {
                      'id': 1,
                      'author': 2,
                      'name': 'Bingo',
                      'created': '2026-01-02T03:04:00',
                      'body': 'Hello',
                      'likes': 123,
                      'comments': 11,
                      'liked': 1,
                    }),
                    inProfile: inProfile,
                  ),
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);
        expect(find.text('11'), findsOneWidget);
      }
    },
  );
  testWidgets(
    'unavailable settings show a dismissible mascot without a snackbar',
    (tester) async {
      await tester.pumpWidget(harness.host(const SettingsHub()));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Privacy'));
      await tester.tap(find.text('Privacy'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(
        find.image(const AssetImage('assets/images/maskots/maskot_8.png')),
        findsOneWidget,
      );
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
    },
  );
}
