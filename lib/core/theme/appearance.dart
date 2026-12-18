import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Appearance extends ChangeNotifier {
  static final current = Appearance();
  ThemeMode mode = ThemeMode.dark;
  Locale locale = const Locale('ru');
  int accent = 0;
  double scale = 1;
  double pattern = 1;
  bool motion = true;
  static const swatches = [
    0,
    0xff2767dc,
    0xff8046ce,
    0xff008663,
    0xffc53066,
    0xffc34728,
    0xffba8113,
  ];

  Future<void> restore() async {
    try {
      final p = await SharedPreferences.getInstance();
      mode =
          ThemeMode.values
              .where((m) => m.name == p.getString('bingo_theme_mode'))
              .firstOrNull ??
          ThemeMode.dark;
      locale = Locale(p.getString('bingo_locale') == 'en' ? 'en' : 'ru');
      accent = p.getInt('bingo_accent') ?? 0;
      scale = (p.getDouble('bingo_scale') ?? 1).clamp(.9, 1.2);
      pattern = (p.getDouble('bingo_pattern') ?? 1).clamp(0, 2);
      motion = p.getBool('bingo_motion') ?? true;
    } catch (_) {
      // Device preferences are optional during startup.
    }
    notifyListeners();
  }

  void change({
    ThemeMode? mode,
    Locale? locale,
    int? accent,
    double? scale,
    double? pattern,
    bool? motion,
  }) {
    this.mode = mode ?? this.mode;
    this.locale = locale ?? this.locale;
    this.accent = accent ?? this.accent;
    this.scale = scale ?? this.scale;
    this.pattern = pattern ?? this.pattern;
    this.motion = motion ?? this.motion;
    notifyListeners();
    unawaited(_save());
  }

  Future<void> _save() async {
    try {
      final p = await SharedPreferences.getInstance();
      await Future.wait([
        if (p.getString('bingo_theme_mode') != mode.name)
          p.setString('bingo_theme_mode', mode.name),
        if (p.getString('bingo_locale') != locale.languageCode)
          p.setString('bingo_locale', locale.languageCode),
        if (p.getInt('bingo_accent') != accent)
          p.setInt('bingo_accent', accent),
        if (p.getDouble('bingo_scale') != scale)
          p.setDouble('bingo_scale', scale),
        if (p.getDouble('bingo_pattern') != pattern)
          p.setDouble('bingo_pattern', pattern),
        if (p.getBool('bingo_motion') != motion)
          p.setBool('bingo_motion', motion),
      ]);
    } catch (_) {
      debugPrint('Appearance settings could not be saved');
    }
  }
}

extension BingoPalette on BuildContext {
  ColorScheme get palette => Theme.of(this).colorScheme;
}
