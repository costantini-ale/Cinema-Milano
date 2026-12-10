import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:app/models/movie.dart';
import 'package:app/screens/cinema_availability_screen.dart';
import 'package:app/theme/app_theme.dart';
import 'package:app/widgets/film_frame.dart';
import 'package:app/widgets/movie_details_header.dart';

Future<void> _pump(WidgetTester tester, ThemeData theme) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: CinemaAvailabilityScreen(
        now: DateTime(2026, 3, 10, 15, 0),
        movieAvailability: MovieAvailability(
          movie: Movie(
            title: 'A Fairly Long Film Title That Must Not Overflow',
            tmdbId: 438631,
          ),
          cinemas: [
            CinemaAvailability(
              cinemaName: 'Anteo',
              date: '10/03/2026',
              showtimes: [ShowTime(time: '21:00')],
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final themes = {
    'Light': AppThemes.light(),
    'Dark': AppThemes.dark(),
    'Neon': AppThemes.neon(),
  };

  for (final e in themes.entries) {
    testWidgets(
      '${e.key}: frame heart: stock ink when saved-off, error when on',
      (tester) async {
        await _pump(tester, e.value);
        expect(tester.takeException(), isNull);
        final scheme = Theme.of(
          tester.element(find.byType(CinemaAvailabilityScreen)),
        ).colorScheme;
        Finder heart(IconData i) => find.descendant(
          of: find.byType(MovieDetailsHeader),
          matching: find.byIcon(i),
        );

        expect(
          tester.widget<Icon>(heart(Icons.favorite_border)).color,
          FilmStock.ink,
        );
        await tester.tap(find.bySemanticsLabel('Add to favorites'));
        await tester.pumpAndSettle();
        expect(tester.widget<Icon>(heart(Icons.favorite)).color, scheme.error);
        expect(find.bySemanticsLabel('Remove from favorites'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  test('Letterboxd decal: Neon app bar is near-black, so `neg` is used', () {
    expect(AppThemes.neon().brightness, Brightness.dark);
    expect(AppThemes.neon().appBarTheme.backgroundColor, NeonColors.void_);
  });
}
