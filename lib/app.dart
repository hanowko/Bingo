import 'core/theme/chat_style.dart';
import 'widgets/link_banner.dart';
import 'core/utils/main_tab_navigation.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/theme/appearance.dart';

import 'core/theme/app_theme.dart';
import 'l10n/app_localizations.dart';
import 'screens/feed_screen.dart';
import 'screens/welcome_screen.dart';
import 'services/api_service.dart';
import 'services/session_store.dart';
import 'widgets/update_banner.dart';

class BingoApp extends StatefulWidget {
  const BingoApp({super.key});

  @override
  State<BingoApp> createState() => _BingoAppState();
}

class _BingoAppState extends State<BingoApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  final appearance = Appearance.current;
  bool _sessionReady = false;
  String? _activeNickname;

  @override
  void initState() {
    super.initState();

    SessionStore.nickname.addListener(_handleSessionChanged);

    _restoreSession();
  }

  Future<void> _restoreSession() async {
    await Future.wait([appearance.restore(), ChatStyle.restore()]);
    String? token;

    try {
      token = await ApiService.getToken();

      if (token == null || token.isEmpty) {
        await SessionStore.clearNickname();
      } else {
        try {
          // A locally stored token does not prove that the
          // session is still valid. Ask the backend.
          final response = await ApiService.getCurrentUser();

          final user = response['user'];

          if (user is! Map) {
            throw const ApiException('INVALID_SERVER_RESPONSE');
          }

          final nickname = (user['displayName'] ?? user['username'] ?? '')
              .toString()
              .trim();

          if (nickname.isEmpty) {
            throw const ApiException('INVALID_SERVER_RESPONSE');
          }

          SessionStore.avatar.value = user['avatarUrl'] ?? user['avatar_url'];
          await SessionStore.saveNickname(nickname);
        } on ApiException catch (error) {
          if (error.code == 'SESSION_REVOKED' ||
              error.code == 'AUTH_REQUIRED' ||
              error.code == 'INVALID_OR_EXPIRED_TOKEN' ||
              error.code == 'USER_NOT_FOUND') {
            await ApiService.clearToken();
          } else {
            // Network outage or server error:
            // preserve the cached nickname, but do not claim
            // that the server verified the session.
            await SessionStore.restoreFromToken(token);
          }
        } catch (_) {
          await SessionStore.restoreFromToken(token);
        }
      }
    } catch (_) {
      // Do not crash the welcome screen if local storage
      // or session restoration fails.
      try {
        await SessionStore.clearNickname();
      } catch (_) {
        // Nothing else can be restored.
      }
    }

    if (!mounted) return;

    setState(() {
      _activeNickname = SessionStore.nickname.value;
      _sessionReady = true;
    });
  }

  void _handleSessionChanged() {
    if (!_sessionReady || !mounted) return;

    final newNickname = SessionStore.nickname.value;

    if (newNickname == _activeNickname) return;

    final wasActive = _activeNickname != null;
    _activeNickname = newNickname;
    if (wasActive && newNickname != null) return;
    WidgetsBinding.instance.ensureVisualUpdate();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      if (SessionStore.nickname.value != newNickname) {
        return;
      }

      final navigator = _navigatorKey.currentState;

      if (navigator == null) return;

      if (newNickname != null && newNickname.isNotEmpty) {
        navigator.pushAndRemoveUntil<void>(
          MaterialPageRoute<void>(builder: (_) => _homeScreen(newNickname)),
          (route) => false,
        );
      } else {
        navigator.pushAndRemoveUntil<void>(
          MaterialPageRoute<void>(builder: (_) => _welcomeScreen()),
          (route) => false,
        );
      }
    });
  }

  Widget _welcomeScreen() => Builder(
    builder: (context) => WelcomeScreen(
      isDark: Theme.of(context).brightness == Brightness.dark,
      onThemeChanged: (dark) =>
          appearance.change(mode: dark ? ThemeMode.dark : ThemeMode.light),
      onLanguageChanged: (english) =>
          appearance.change(locale: Locale(english ? 'en' : 'ru')),
    ),
  );

  Widget _homeScreen(String nickname) => MainTabNavigation(
    home: ValueListenableBuilder<String?>(
      valueListenable: SessionStore.nickname,
      builder: (_, name, _) => FeedScreen(
        nickname: name ?? nickname,
        onLogout: ApiService.clearToken,
      ),
    ),
  );

  @override
  void dispose() {
    SessionStore.nickname.removeListener(_handleSessionChanged);

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appearance,
      builder: (_, _) => MaterialApp(
        navigatorKey: _navigatorKey,
        builder: (context, child) {
          final data = MediaQuery.of(context);
          return MediaQuery(
            data: data.copyWith(
              textScaler: appearance.scale == 1
                  ? data.textScaler
                  : TextScaler.linear(
                      data.textScaler.scale(16) / 16 * appearance.scale,
                    ),
              disableAnimations: data.disableAnimations || !appearance.motion,
            ),
            child: LinkBanner(
              child: UpdateBanner(navigatorKey: _navigatorKey, child: child!),
            ),
          );
        },
        title: 'Bingo',
        debugShowCheckedModeBanner: false,

        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: appearance.mode,

        locale: appearance.locale,

        supportedLocales: AppLocalizations.supportedLocales,

        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],

        home: !_sessionReady
            ? const Scaffold(body: Center(child: CircularProgressIndicator()))
            : _activeNickname != null
            ? _homeScreen(_activeNickname!)
            : _welcomeScreen(),
      ),
    );
  }
}
