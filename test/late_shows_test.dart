import 'package:flutter_test/flutter_test.dart';

import 'package:app/models/movie.dart';

CinemaAvailability cinema(String name, String date, List<String> times) =>
    CinemaAvailability(
      cinemaName: name,
      date: date,
      showtimes: [for (final t in times) ShowTime(time: t)],
    );

void main() {
  group('isLateShow', () {
    test('starts at 21:30 inclusive', () {
      expect(isLateShow('21:29'), isFalse);
      expect(isLateShow('21:30'), isTrue);
      expect(isLateShow('23:50'), isTrue);
    });

    test('earlier evening shows are not late', () {
      expect(isLateShow('21:00'), isFalse);
      expect(isLateShow('09:30'), isFalse);
    });

    test('accepts a dot separator and ignores junk', () {
      expect(isLateShow('21.45'), isTrue);
      expect(isLateShow(''), isFalse);
      expect(isLateShow('late'), isFalse);
    });
  });

  final movie = MovieAvailability(
    movie: Movie(title: 'Fjord'),
    cinemas: [
      cinema('CityLife Anteo', '2026-12-09', ['19:00', '21:40']),
      cinema('Beltrade', '2026-12-09', ['18:00']),
      cinema('Beltrade', '2026-12-10', ['22:00']),
    ],
  );

  group('hasLateShow', () {
    test('any cinema, any date', () {
      expect(movie.hasLateShow(), isTrue);
    });

    test('late show must be on the selected date', () {
      expect(movie.hasLateShow(date: '2026-12-09'), isTrue);
      expect(movie.hasLateShow(date: '2026-12-11'), isFalse);
    });

    test('late show must be at a selected cinema on that date', () {
      expect(
        movie.hasLateShow(date: '2026-12-09', cinemas: {'Beltrade'}),
        isFalse,
      );
      expect(
        movie.hasLateShow(date: '2026-12-10', cinemas: {'Beltrade'}),
        isTrue,
      );
    });
  });

  test('onlyLateShows keeps late showtimes and drops empty entries', () {
    final late = movie.onlyLateShows();
    expect(late.movie.title, 'Fjord');
    expect(
      [
        for (final c in late.cinemas)
          '${c.cinemaName} ${c.date} ${c.showtimes.map((s) => s.time).join(',')}',
      ],
      ['CityLife Anteo 2026-12-09 21:40', 'Beltrade 2026-12-10 22:00'],
    );
    // The original is untouched (favorites keep every showtime).
    expect(movie.cinemas.first.showtimes, hasLength(2));
  });
}
