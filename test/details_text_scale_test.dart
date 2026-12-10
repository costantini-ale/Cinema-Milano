import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:app/models/movie.dart';
import 'package:app/screens/cinema_availability_screen.dart';
import 'package:app/theme/app_theme.dart';

final _plot = List.filled(40, 'plot').join(' ');

MovieAvailability _full() => MovieAvailability(
  movie: Movie(
    title: 'A Fairly Long Film Title That Must Not Overflow At Any Scale',
    tmdbId: 438631,
    director: 'Denis Villeneuve with a Very Long Directorial Credit',
    cast: 'Timothée Chalamet, Zendaya, Rebecca Ferguson, Javier Bardem',
    plot: _plot,
    specialEvent: 'Anteprima con ospite in sala',
  ),
  cinemas: [
    for (final name in ['Anteo Palazzo del Cinema', 'Cinema Mexico'])
      CinemaAvailability(
        cinemaName: name,
        date: '10/03/2026',
        version: 'VO sub ITA',
        showtimes: [
          for (final t in ['15:00', '17:30', '20:00', '21:45', '23:15'])
            ShowTime(time: t, bookingUrl: 'https://example.com/b'),
        ],
      ),
    CinemaAvailability(
      cinemaName: 'Anteo Palazzo del Cinema',
      date: '14/03/2026',
      showtimes: [ShowTime(time: '18:15')],
    ),
  ],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final themes = {
    'Light': AppThemes.light(),
    'Dark': AppThemes.dark(),
    'Neon': AppThemes.neon(),
  };

  for (final e in themes.entries) {
    for (final empty in [false, true]) {
      for (final byCinema in [false, true]) {
        if (empty && byCinema) continue;
        testWidgets('${e.key}: no overflow at 2x text, '
            '${empty
                ? 'empty'
                : byCinema
                ? 'by cinema'
                : 'by date'}', (tester) async {
          tester.view.physicalSize = const Size(360, 800);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final data = _full();
          await tester.pumpWidget(
            MaterialApp(
              theme: e.value,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(2)),
                child: child!,
              ),
              home: CinemaAvailabilityScreen(
                now: DateTime(2026, 3, 10, 15, 0),
                movieAvailability: empty
                    ? MovieAvailability(movie: data.movie, cinemas: [])
                    : data,
              ),
            ),
          );
          await tester.pumpAndSettle();
          if (byCinema) {
            await tester.ensureVisible(find.text('By cinema'));
            await tester.pumpAndSettle();
            await tester.tap(find.text('By cinema'));
            await tester.pumpAndSettle();
            expect(find.text('Anteo Palazzo del Cinema'), findsWidgets);
          }
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
