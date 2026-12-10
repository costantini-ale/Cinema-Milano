import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/models/movie.dart';
import 'package:app/screens/cinema_availability_screen.dart';
import 'package:app/widgets/cinema_group_card.dart';

CinemaAvailability avail(String cinema, String date, List<String> times) =>
    CinemaAvailability(
      cinemaName: cinema,
      date: date,
      showtimes: times.map((t) => ShowTime(time: t)).toList(),
    );

Future<void> pumpCard(
  WidgetTester tester,
  List<CinemaAvailability> a, {
  bool expanded = false,
}) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: CinemaGroupCard(
            cinemaName: 'Anteo',
            availabilities: a,
            expanded: expanded,
            now: DateTime(2026, 3, 10, 15, 0),
            onToggle: () {},
            onLaunchUrl: (_) {},
            onAddToCalendar: (_, _, _) {},
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('cinema header toggle is at least 48dp tall', (tester) async {
    await pumpCard(tester, [
      avail('Anteo', '10/03/2026', ['21:00']),
    ]);
    final h = tester.getSize(
      find
          .ancestor(of: find.text('Anteo'), matching: find.byType(InkWell))
          .first,
    );
    expect(h.height, greaterThanOrEqualTo(48));
  });

  testWidgets('collapsed card with nothing upcoming shows a hint', (
    tester,
  ) async {
    await pumpCard(tester, [
      avail('Anteo', '10/03/2026', ['12:00']),
    ]);
    expect(find.textContaining('No more showtimes today'), findsOneWidget);
  });

  test('hasScreeningToday requires an upcoming showtime today', () {
    final now = DateTime(2026, 3, 10, 15, 0);
    expect(
      CinemaGroupCard.hasScreeningToday([
        avail('Anteo', '10/03/2026', ['12:00']),
      ], now: now),
      isFalse,
    );
    expect(
      CinemaGroupCard.hasScreeningToday([
        avail('Anteo', '10/03/2026', ['12:00', '21:00']),
      ], now: now),
      isTrue,
    );
    expect(
      CinemaGroupCard.hasScreeningToday([
        avail('Anteo', '11/03/2026', ['21:00']),
      ], now: now),
      isFalse,
    );
  });

  testWidgets('collapsed card shows the next 3 upcoming showtimes', (
    tester,
  ) async {
    await pumpCard(tester, [
      avail('Anteo', '10/03/2026', ['12:00', '16:00', '18:00']),
      avail('Anteo', '11/03/2026', ['10:00', '11:00']),
    ]);
    expect(find.text('12:00'), findsNothing);
    expect(find.text('16:00'), findsOneWidget);
    expect(find.text('18:00'), findsOneWidget);
    expect(find.text('10:00'), findsOneWidget);
    expect(find.text('11:00'), findsNothing);
  });

  testWidgets('exposes expanded state via semantics', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpCard(tester, [
      avail('Anteo', '10/03/2026', ['16:00']),
    ], expanded: true);
    expect(
      tester.getSemantics(
        find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.label == 'Anteo',
        ),
      ),
      isSemantics(isExpanded: true),
    );
    await pumpCard(tester, [
      avail('Anteo', '10/03/2026', ['16:00']),
    ]);
    expect(
      tester.getSemantics(
        find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.label == 'Anteo',
        ),
      ),
      isSemantics(isExpanded: false),
    );
    handle.dispose();
  });

  group('screen initial expansion', () {
    Future<void> pump(WidgetTester t, List<CinemaAvailability> c) async {
      await t.pumpWidget(
        MaterialApp(
          home: CinemaAvailabilityScreen(
            movieAvailability: MovieAvailability(
              movie: Movie(title: 'Dune', cast: 'A'),
              cinemas: c,
            ),
          ),
        ),
      );
      await t.tap(find.text('By cinema'));
      await t.pumpAndSettle();
    }

    testWidgets('single cinema starts expanded', (tester) async {
      await pump(tester, [
        avail('Anteo', '01/01/2099', ['20:00']),
      ]);
      expect(find.byIcon(Icons.expand_less), findsOneWidget);
    });

    testWidgets('cinema with a screening today starts expanded', (
      tester,
    ) async {
      await pump(tester, [
        avail('Anteo', '01/01/2099', ['20:00']),
        avail('Mexico', 'today', ['20:00']),
      ]);
      expect(find.byIcon(Icons.expand_less), findsOneWidget);
      expect(find.byIcon(Icons.expand_more), findsOneWidget);
    });

    testWidgets('otherwise starts collapsed', (tester) async {
      await pump(tester, [
        avail('Anteo', '01/01/2099', ['20:00']),
        avail('Mexico', '02/01/2099', ['20:00']),
      ]);
      expect(find.byIcon(Icons.expand_less), findsNothing);
    });
  });
}
