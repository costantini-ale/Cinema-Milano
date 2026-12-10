import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';

/// Which language the user picked: follow the phone, or a fixed one.
enum AppLanguage {
  system,
  english(Locale('en')),
  italian(Locale('it'));

  const AppLanguage([this.locale]);

  /// Null for [system].
  final Locale? locale;
}

/// Resolves a device locale to a language the app ships, English otherwise.
Locale resolveSupportedLocale(Locale device) {
  for (final l in AppLocalizations.supportedLocales) {
    if (l.languageCode == device.languageCode) return l;
  }
  return const Locale('en');
}

/// Points `Intl` (dates, and the pure helpers that read
/// `Intl.defaultLocale`) at [locale]'s language.
Future<void> applyIntlLocale(Locale locale) async {
  final code = locale.languageCode;
  try {
    await initializeDateFormatting(code);
    Intl.defaultLocale = code;
  } catch (_) {
    await initializeDateFormatting('en');
    Intl.defaultLocale = 'en';
  }
}

/// The saved language choice, shared with the background isolate.
class LocaleController with ChangeNotifier {
  static const String _languageKey = 'app_language';
  AppLanguage _language = AppLanguage.system;

  LocaleController() {
    _load();
  }

  AppLanguage get language => _language;

  /// The locale to force on the app, or null to follow the device.
  Locale? get locale => _language.locale;

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = AppLanguage.values.asNameMap()[prefs.getString(_languageKey)];
    if (saved != null && saved != _language) {
      _language = saved;
      notifyListeners();
    }
  }

  Future<void> setLanguage(AppLanguage language) async {
    _language = language;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_languageKey, language.name);
  }

  /// The language to use right now, saved choice or device, for code without
  /// a BuildContext (the background task).
  static Future<Locale> effectiveLocale() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = AppLanguage.values.asNameMap()[prefs.getString(_languageKey)];
    return saved?.locale ??
        resolveSupportedLocale(PlatformDispatcher.instance.locale);
  }
}
