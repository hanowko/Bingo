
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/theme/app_theme.dart';
import 'l10n/app_localizations.dart';
import 'screens/test_home_screen.dart';
import 'screens/welcome_screen.dart';
import 'services/api_service.dart';
import 'services/session_store.dart';

class BingoApp extends StatefulWidget {
  const BingoApp({super.key});

  @override
  State<BingoApp> createState() => _BingoAppState();
}

class _BingoAppState extends State<BingoApp> {
  final GlobalKey<NavigatorState> _navigatorKey =
      GlobalKey<NavigatorState>();

  ThemeMode _themeMode = ThemeMode.dark;
  Locale _locale = const Locale('ru');

  bool _sessionReady = false;
  String? _activeNickname;

  @override
  void initState() {
    super.initState();

    SessionStore.nickname.addListener(
      _handleSessionChanged,
    );

    _restoreSession();
  }

  Future<void> _restoreSession() async {
    try {
      final token = await ApiService.getToken();

      await SessionStore.restoreFromToken(token);
    } catch (_) {
      await SessionStore.clearNickname();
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

    _activeNickname = newNickname;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      if (SessionStore.nickname.value != newNickname) {
        return;
      }

      final navigator = _navigatorKey.currentState;

      if (navigator == null) return;

      if (newNickname != null && newNickname.isNotEmpty) {
        navigator.pushAndRemoveUntil<void>(
          MaterialPageRoute<void>(
            builder: (_) => _homeScreen(newNickname),
          ),
          (route) => false,
        );
      } else {
        navigator.pushAndRemoveUntil<void>(
          MaterialPageRoute<void>(
            builder: (_) => _welcomeScreen(),
          ),
          (route) => false,
        );
      }
    });
  }

  void _toggleTheme(bool isDark) {
    setState(() {
      _themeMode = isDark
          ? ThemeMode.dark
          : ThemeMode.light;
    });
  }

  void _toggleLanguage(bool isEnglish) {
    setState(() {
      _locale = isEnglish
          ? const Locale('en')
          : const Locale('ru');
    });
  }

  WelcomeScreen _welcomeScreen() {
    return WelcomeScreen(
      isDark: _themeMode == ThemeMode.dark,
      onThemeChanged: _toggleTheme,
      onLanguageChanged: _toggleLanguage,
    );
  }

  TestHomeScreen _homeScreen(String nickname) {
    return TestHomeScreen(
      nickname: nickname,
      isDark: _themeMode == ThemeMode.dark,
      onThemeChanged: _toggleTheme,
      onLanguageChanged: _toggleLanguage,
      onLogout: () async {
        await ApiService.clearToken();
      },
    );
  }

  @override
  void dispose() {
    SessionStore.nickname.removeListener(
      _handleSessionChanged,
    );

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'Bingo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: _themeMode,
      locale: _locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: !_sessionReady
          ? const Scaffold(
              body: Center(
                child: CircularProgressIndicator(),
              ),
            )
          : _activeNickname != null
              ? _homeScreen(_activeNickname!)
              : _welcomeScreen(),
    );
  }
}
