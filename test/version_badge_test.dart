import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/models/movie.dart';
import 'package:app/theme/app_theme.dart';
import 'package:app/widgets/cinema_group_card.dart';

void main() {
  testWidgets('tapping the version badge still toggles the card', (t) async {
    var toggles = 0;
    await t.pumpWidget(
      MaterialApp(
        theme: AppThemes.light(),
        home: Scaffold(
          body: CinemaGroupCard(
            cinemaName: 'Anteo',
            availabilities: [
              CinemaAvailability(
                cinemaName: 'Anteo',
                date: '14/03/2026',
                version: 'VO',
                showtimes: [ShowTime(time: '21:00')],
              ),
            ],
            expanded: false,
            onToggle: () => toggles++,
            onLaunchUrl: (_) {},
            onAddToCalendar: (_, _, _) {},
            now: DateTime(2026, 3, 14, 10),
          ),
        ),
      ),
    );
    await t.tap(find.text('VO'));
    await t.pump();
    expect(toggles, 1);
  });
}
