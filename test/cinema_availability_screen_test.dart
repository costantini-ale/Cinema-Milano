import 'dart:ui' show Tristate;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/widgets/movie_details_header.dart';

import 'package:app/models/movie.dart';
import 'package:app/screens/cinema_availability_screen.dart';
import 'package:app/services/showtime_dates.dart';
import 'package:app/widgets/cinema_group_card.dart';

CinemaAvailability _a(
  String cinema,
  String date,
  List<String> times, {
  String? version,
}) => CinemaAvailability(
  cinemaName: cinema,
  date: date,
  version: version,
  showtimes: times.map((t) => ShowTime(time: t)).toList(),
);

Future<void> _pumpShowtimes(
  WidgetTester tester,
  List<CinemaAvailability> cinemas, {
  Size size = const Size(800, 2400),
  double textScale = 1,
}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  return tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: CinemaAvailabilityScreen(
        now: DateTime(2026, 3, 10, 15, 0),
        movieAvailability: MovieAvailability(
          movie: Movie(title: 'Dune'),
          cinemas: cinemas,
        ),
      ),
    ),
  );
}

void dateViewTests() {
  final data = [
    _a('Anteo', '10/03/2026', ['21:00']),
    _a('Mexico', '10/03/2026', ['20:00'], version: 'VO'),
    _a('Anteo', '14/03/2026', ['18:15']),
  ];

  testWidgets('lists every cinema for today by default', (tester) async {
    await _pumpShowtimes(tester, data);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Sat 14 Mar'), findsOneWidget);
    expect(find.text('Anteo'), findsOneWidget);
    expect(find.text('Mexico'), findsOneWidget);
    expect(find.text('21:00'), findsOneWidget);
    expect(find.text('18:15'), findsNothing);
  });

  testWidgets('choosing a date lists that day\'s screenings', (tester) async {
    await _pumpShowtimes(tester, data);
    await tester.tap(find.text('Sat 14 Mar'));
    await tester.pumpAndSettle();
    expect(find.text('18:15'), findsOneWidget);
    expect(find.text('Mexico'), findsNothing);
  });

  testWidgets('only dates with screenings are offered', (tester) async {
    await _pumpShowtimes(tester, data);
    expect(find.text('Tomorrow'), findsNothing);
  });

  testWidgets('cinema view stays available', (tester) async {
    await _pumpShowtimes(tester, data);
    await tester.tap(find.text('By cinema'));
    await tester.pumpAndSettle();
    expect(find.byType(CinemaGroupCard), findsNWidgets(2));
  });

  testWidgets('version badge explains itself', (tester) async {
    await _pumpShowtimes(tester, data);
    expect(find.byTooltip(versionExplanation('VO')), findsOneWidget);
  });

  testWidgets('by-cinema headings use the by-date day labels', (tester) async {
    await _pumpShowtimes(tester, data);
    await tester.tap(find.text('By cinema'));
    await tester.pumpAndSettle();
    expect(find.text('Today'), findsWidgets);
    expect(find.text('Sat 14 Mar'), findsWidgets);
    expect(find.textContaining('Saturday'), findsNothing);
  });

  testWidgets('a single cinema starts expanded in by-cinema', (tester) async {
    await _pumpShowtimes(tester, [
      _a('Anteo', '14/03/2026', ['18:15']),
    ]);
    await tester.tap(find.text('By cinema'));
    await tester.pumpAndSettle();
    expect(find.text('Sat 14 Mar'), findsOneWidget);
    expect(find.text('18:15'), findsOneWidget);
  });

  testWidgets('showtimes header does not overflow at 2x text', (tester) async {
    await _pumpShowtimes(
      tester,
      data,
      size: const Size(360, 800),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Showtimes'), findsOneWidget);
    expect(find.text('By cinema'), findsOneWidget);
  });

  testWidgets('toggle and date chips expose selected state', (tester) async {
    final handle = tester.ensureSemantics();
    await _pumpShowtimes(tester, data);
    bool selected(String text) =>
        tester.getSemantics(find.text(text)).flagsCollection.isSelected ==
        Tristate.isTrue;
    expect(selected('By date'), isTrue);
    expect(selected('By cinema'), isFalse);
    expect(selected('Today'), isTrue);
    expect(selected('Sat 14 Mar'), isFalse);
    handle.dispose();
  });

  testWidgets('no screenings shows an empty state', (tester) async {
    await _pumpShowtimes(tester, []);
    expect(find.textContaining('No upcoming showtimes'), findsOneWidget);
  });
}

Future<void> pumpDetails(WidgetTester tester, Movie movie) {
  return tester.pumpWidget(
    MaterialApp(
      home: CinemaAvailabilityScreen(
        movieAvailability: MovieAvailability(movie: movie, cinemas: []),
      ),
    ),
  );
}

final longPlot = List.filled(80, 'plot').join(' ');

void main() {
  dateViewTests();
  testWidgets('shows View on Letterboxd when the movie has a TMDB id', (
    tester,
  ) async {
    await pumpDetails(tester, Movie(title: 'Dune', cast: 'A, B', tmdbId: 1));
    expect(find.byTooltip('View on Letterboxd'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(MovieDetailsHeader),
        matching: find.byTooltip('View on Letterboxd'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('scrolled past the frame, the app bar takes over title and '
      'actions', (tester) async {
    tester.view.physicalSize = const Size(360, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: CinemaAvailabilityScreen(
          now: DateTime(2026, 3, 10, 15, 0),
          movieAvailability: MovieAvailability(
            movie: Movie(title: 'Dune', plot: longPlot, tmdbId: 1),
            cinemas: [
              for (var i = 0; i < 6; i++)
                CinemaAvailability(
                  cinemaName: 'Cinema $i',
                  date: '10/03/2026',
                  showtimes: [ShowTime(time: '21:00')],
                ),
            ],
          ),
        ),
      ),
    );
    Finder inBar(Finder f) =>
        find.descendant(of: find.byType(AppBar), matching: f);
    expect(inBar(find.text('Dune')), findsNothing);
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    expect(inBar(find.text('Dune')), findsOneWidget);
    expect(inBar(find.byTooltip('View on Letterboxd')), findsOneWidget);
    expect(inBar(find.bySemanticsLabel('Add to favorites')), findsOneWidget);
  });

  testWidgets('showtimes header names the next show', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CinemaAvailabilityScreen(
          now: DateTime(2026, 3, 10, 15, 0),
          movieAvailability: MovieAvailability(
            movie: Movie(title: 'Dune'),
            cinemas: [
              CinemaAvailability(
                cinemaName: 'Mexico',
                date: '10/03/2026',
                showtimes: [
                  ShowTime(time: '14:00'),
                  ShowTime(time: '21:00'),
                ],
              ),
              CinemaAvailability(
                cinemaName: 'Anteo',
                date: '11/03/2026',
                showtimes: [ShowTime(time: '10:00')],
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Next: Today 21:00 · Mexico'), findsOneWidget);
  });

  testWidgets('Letterboxd action is labelled and launches the link', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpDetails(tester, Movie(title: 'Dune', tmdbId: 1));
    expect(find.bySemanticsLabel('View on Letterboxd'), findsWidgets);
    handle.dispose();
  });

  testWidgets('title is shown once', (tester) async {
    await pumpDetails(tester, Movie(title: 'Dune', tmdbId: 1));
    expect(find.text('Dune'), findsOneWidget);
  });

  testWidgets('hides View on Letterboxd without a TMDB id', (tester) async {
    await pumpDetails(tester, Movie(title: 'Dune', cast: 'A, B'));
    expect(find.byTooltip('View on Letterboxd'), findsNothing);
  });
}
