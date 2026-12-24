import '../../services/mobile_reads.dart';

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

class _Tabs extends State<MainTabNavigation>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ChatApiService.reconnect();
      MobileReads.refresh.value++;
    }
  }

  late final _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 190),
    value: 1,
  );

  final visited = <int>{0};
  int index = 0;
  void show(int i) {
    FocusManager.instance.primaryFocus?.unfocus();
    if (i == index) return;
    if (!MediaQuery.disableAnimationsOf(context)) {
      _enter.forward(from: 0);
    } else {
      _enter.value = 1;
    }
    setState(() {
      visited.add(i);
      index = i;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _enter.dispose();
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
      body: FadeTransition(
        opacity: Tween<double>(
          begin: .68,
          end: 1,
        ).chain(CurveTween(curve: Curves.easeOut)).animate(_enter),
        child: IndexedStack(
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
                      AppLocalizations.of(context)
                          .text('commonDefaultUserName'),
                ),
              )
            else
              const SizedBox.shrink(),
          ],
        ),
      ),
      bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom > 0
          ? null
          : BingoNavigation(selected: index, onSelect: show),
    ),
  );
}
