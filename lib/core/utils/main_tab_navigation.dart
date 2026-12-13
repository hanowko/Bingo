import 'package:flutter/material.dart';

class MainTabNavigation {
  MainTabNavigation._();

  /// Возвращает на корневую страницу приложения — ленту.
  /// Промежуточные разделы из стека удаляются.
  static void goHome(BuildContext context) {
    final navigator = Navigator.of(
      context,
      rootNavigator: true,
    );

    navigator.popUntil((route) => route.isFirst);
  }

  /// Переключает основной раздел без анимации.
  /// В стеке остаётся корневая лента и только новый раздел.
  static Future<void> switchTo(
    BuildContext context,
    Widget page,
  ) async {
    final navigator = Navigator.of(
      context,
      rootNavigator: true,
    );

    await navigator.pushAndRemoveUntil<void>(
      PageRouteBuilder<void>(
        pageBuilder: (
          context,
          animation,
          secondaryAnimation,
        ) {
          return page;
        },
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        transitionsBuilder: (
          context,
          animation,
          secondaryAnimation,
          child,
        ) {
          return child;
        },
      ),
      (route) => route.isFirst,
    );
  }
}