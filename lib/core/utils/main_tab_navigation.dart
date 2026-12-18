import 'package:flutter/material.dart';

import '../../screens/chats_screen.dart';
import '../../screens/communities_screen.dart';
import '../../screens/profile_screen.dart';
import '../../services/chat_api_service.dart';
import '../../services/session_store.dart';
import '../../widgets/bingo_navigation.dart';
import '../../l10n/app_localizations.dart';

class MainTabNavigation extends StatefulWidget {
  final Widget home;
  const MainTabNavigation({super.key, required this.home});

  static void goHome(BuildContext context) {
    final state = context.findAncestorStateOfType<_Tabs>();
    if (state != null) {
      state.show(0);
    } else {
      Navigator.maybePop(context);
    }
  }

  @override
  State<MainTabNavigation> createState() => _Tabs();
}

class _Tabs extends State<MainTabNavigation> {
  final visited = <int>{0};
  int index = 0;
  void show(int i) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      visited.add(i);
      index = i;
    });
  }

  @override
  void dispose() {
    ChatApiService.closeSocket();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: index == 0,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && index != 0) show(0);
    },
    child: Scaffold(
      resizeToAvoidBottomInset: false,
      body: IndexedStack(
        index: index,
        children: [
          widget.home,
          if (visited.contains(1))
            const CommunitiesScreen()
          else
            const SizedBox.shrink(),
          if (visited.contains(2))
            const ChatsScreen()
          else
            const SizedBox.shrink(),
          if (visited.contains(3))
            ProfileScreen(
              profile: ProfileData(
                nickname:
                    SessionStore.nickname.value ??
                    AppLocalizations.of(context).text('commonDefaultUserName'),
              ),
            )
          else
            const SizedBox.shrink(),
        ],
      ),
      bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom > 0
          ? null
          : BingoNavigation(selected: index, onSelect: show),
    ),
  );
}
