import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import 'app_localizations.dart';
import 'app_localizations_en.dart';

export 'app_localizations.dart';

extension AppLocalizationsContext on BuildContext {
  /// The strings for the active language. Falls back to English when no
  /// localizations are mounted (a bare widget under test).
  AppLocalizations get l10n =>
      AppLocalizations.of(this) ?? AppLocalizationsEn();
}

/// The strings for [locale] (a language code such as "it"), defaulting to
/// `Intl.defaultLocale`, then English. For code with no BuildContext: pure
/// helpers and the background isolate.
AppLocalizations currentL10n([String? locale]) {
  final code = (locale ?? Intl.defaultLocale ?? 'en')
      .split(RegExp('[_-]'))
      .first;
  for (final supported in AppLocalizations.supportedLocales) {
    if (supported.languageCode == code)
      return lookupAppLocalizations(supported);
  }
  return AppLocalizationsEn();
}
