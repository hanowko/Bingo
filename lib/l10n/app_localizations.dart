
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppLocalizations {
  final Locale locale;
  final Map<String, String> _strings;

  const AppLocalizations._(this.locale, this._strings);

  static const supportedLocales = <Locale>[
    Locale('ru'),
    Locale('en'),
  ];

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static AppLocalizations of(BuildContext context) {
    final localization =
        Localizations.of<AppLocalizations>(
      context,
      AppLocalizations,
    );

    assert(localization != null);

    return localization!;
  }

  String text(
    String key, {
    Map<String, String> args = const {},
  }) {
    var result = _strings[key] ?? key;

    for (final entry in args.entries) {
      result = result.replaceAll(
        '{${entry.key}}',
        entry.value,
      );
    }

    return result;
  }

  static Future<AppLocalizations> load(Locale locale) async {
    final languageCode = supportedLocales.any(
      (supportedLocale) =>
          supportedLocale.languageCode == locale.languageCode,
    )
        ? locale.languageCode
        : 'ru';

    final json = await rootBundle.loadString(
      'assets/l10n/$languageCode.json',
    );

    final decoded = jsonDecode(json) as Map<String, dynamic>;

    final strings = decoded.map(
      (key, value) => MapEntry(
        key,
        value.toString(),
      ),
    );

    return AppLocalizations._(
      Locale(languageCode),
      strings,
    );
  }
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return AppLocalizations.supportedLocales.any(
      (supportedLocale) =>
          supportedLocale.languageCode == locale.languageCode,
    );
  }

  @override
  Future<AppLocalizations> load(Locale locale) {
    return AppLocalizations.load(locale);
  }

  @override
  bool shouldReload(
    _AppLocalizationsDelegate old,
  ) {
    return false;
  }
}
