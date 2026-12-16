import 'package:flutter/material.dart';

import '../../services/chat_api_service.dart';

/// Lazily mounts tabs and keeps their scroll offsets and controllers alive.
class MainTabNavigation extends StatefulWidget {
  final Widget home;
  const MainTabNavigation({super.key, required this.home});

  static void goHome(BuildContext context) {
    final state = context.findAncestorStateOfType<_Tabs>();
    if (state != null) {
      state.show(null);
    } else {
      Navigator.of(context).maybePop();
    }
  }

  static Future<void> switchTo(BuildContext context, Widget page) async {
    context.findAncestorStateOfType<_Tabs>()?.show(page);
  }

  @override
  State<MainTabNavigation> createState() => _Tabs();
}

class _Tabs extends State<MainTabNavigation> {
  final Map<Type, Widget> pages = {};
  int index = 0;
  void show(Widget? page) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      if (page != null) pages.putIfAbsent(page.runtimeType, () => page);
      index = page == null
          ? 0
          : 1 + pages.keys.toList().indexOf(page.runtimeType);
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
      if (!didPop && index != 0) show(null);
    },
    child: IndexedStack(index: index, children: [widget.home, ...pages.values]),
  );
}
