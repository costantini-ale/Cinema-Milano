import 'dart:convert';
import 'dart:io';

import 'package:app/l10n/app_localizations.dart';
import 'package:app/screens/movie_list_screen.dart';
import 'package:app/screens/settings_screen.dart';
import 'package:app/services/card_subtitle.dart';
import 'package:app/services/locale_service.dart';
import 'package:app/services/showtime_dates.dart';
import 'package:app/services/theme_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';

Widget _app(Locale locale, Widget home) => MaterialApp(
  locale: locale,
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  home: home,
);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('it');
    await initializeDateFormatting('en');
  });
  tearDown(() => Intl.defaultLocale = null);

  test('Italian and English ARB files define the same messages', () {
    Set<String> keys(String f) =>
        (jsonDecode(File('lib/l10n/$f').readAsStringSync())
                as Map<String, dynamic>)
            .keys
            .where((k) => !k.startsWith('@'))
            .toSet();
    expect(keys('app_it.arb'), keys('app_en.arb'));
  });

  testWidgets('the movie list speaks Italian', (tester) async {
    await tester.pumpWidget(
      _app(
        const Locale('it'),
        MovieListScreen(
          themeController: ThemeController(),
          movieSource: FakeMovieSource(),
          favoritesStore: FakeFavoritesStore(),
          filterPreferencesStore: FakeFilterPreferencesStore(),
          now: () => DateTime(2026, 3, 10, 15, 0),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('In sala'), findsOneWidget);
    expect(find.text('Prossimamente'), findsOneWidget);
    expect(find.text('Tutte le date'), findsOneWidget);
    expect(find.text('Nessun film in sala al momento'), findsOneWidget);
    expect(find.byTooltip('Cerca'), findsOneWidget);
  });

  test('pure helpers follow Intl.defaultLocale', () {
    final now = DateTime(2026, 3, 10, 15);
    final today = DateTime(2026, 3, 10);
    Intl.defaultLocale = 'it';
    expect(dayLabel(today, now), 'Oggi');
    final movie = movieAt('Dune', [
      for (final c in ['A', 'B', 'C']) cinemaOn(c, 'today', ['21:00']),
    ]);
    final subtitle = cardSubtitle(
      movie,
      now: now,
      selectedCinemas: const {},
      day: today,
    );
    expect(subtitle.cinemas, '3 cinema');
    expect(subtitle.semanticsLabel('Dune'), contains('prossimo spettacolo'));
    Intl.defaultLocale = 'en';
    expect(dayLabel(today, now), 'Today');
    expect(
      cardSubtitle(
        movie,
        now: now,
        selectedCinemas: const {},
        day: today,
      ).cinemas,
      '3 cinemas',
    );
  });

  testWidgets('Settings language picker switches and persists', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final controller = LocaleController();
    await tester.pumpWidget(
      ListenableBuilder(
        listenable: controller,
        builder: (context, _) => _app(
          controller.locale ?? const Locale('en'),
          SettingsScreen(
            themeController: ThemeController(),
            localeController: controller,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Language'), findsOneWidget);
    await tester.tap(find.text('Italiano'));
    await tester.pumpAndSettle();
    expect(controller.language, AppLanguage.italian);
    expect(find.text('Lingua'), findsOneWidget);
    expect(find.text('Impostazioni'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('app_language'), 'italian');
  });
}
