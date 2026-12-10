import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:app/models/movie.dart';
import 'package:app/services/showtime_dates.dart';

CinemaAvailability avail(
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

void main() {
  final now = DateTime(2026, 3, 10, 15, 0);

  setUpAll(() => initializeDateFormatting('it'));

  test('offers only upcoming dates that have screenings, sorted', () {
    final days = showDays([
      avail('Anteo', '14/03/2026', ['21:00']),
      avail('Anteo', '09/03/2026', ['21:00']), // past
      avail('Mexico', '10/03/2026', ['20:00']),
      avail('Mexico', '12/03/2026', []), // no screenings
      avail('Anteo', '14/03/2026', ['18:00']), // same date again
      avail('Anteo', 'garbage', ['18:00']), // unreadable
    ], now);
    expect(days, [DateTime(2026, 3, 10), DateTime(2026, 3, 14)]);
  });

  test('labels are Today, Tomorrow, then locale formatted', () {
    expect(dayLabel(DateTime(2026, 3, 10), now), 'Today');
    expect(dayLabel(DateTime(2026, 3, 11), now), 'Tomorrow');
    expect(dayLabel(DateTime(2026, 3, 14), now, locale: 'en'), 'Sat 14 Mar');
    expect(dayLabel(DateTime(2026, 3, 14), now, locale: 'it'), 'sab 14 mar');
  });

  test('screeningsOn lists every cinema for the day with sorted times', () {
    final a = [
      avail('Anteo', '14/03/2026', ['21:00', '18:00']),
      avail('Anteo', '15/03/2026', ['20:00']),
      avail('Mexico', '14/03/2026', ['19:30'], version: 'VO'),
      avail('Mexico', '14/03/2026', ['17:00']),
    ];
    final s = screeningsOn(DateTime(2026, 3, 14), a, now);
    expect([for (final x in s) x.cinemaName], ['Anteo', 'Mexico', 'Mexico']);
    expect([for (final x in s) x.version], [null, 'VO', null]);
    expect([for (final t in s.first.showtimes) t.time], ['18:00', '21:00']);
  });

  test('version explanation names the version', () {
    expect(versionExplanation('VO'), contains('VO'));
  });

  test('today drops started showtimes and disappears when none remain', () {
    final a = [
      avail('Anteo', '10/03/2026', ['14:00', '16:00']),
    ];
    final s = screeningsOn(DateTime(2026, 3, 10), a, now);
    expect([for (final t in s.single.showtimes) t.time], ['16:00']);
    expect(
      showDays([
        avail('Anteo', '10/03/2026', ['14:00']),
      ], now),
      isEmpty,
    );
  });

  test('screeningsOn skips cinemas without showtimes', () {
    final a = [avail('Anteo', '14/03/2026', [])];
    expect(screeningsOn(DateTime(2026, 3, 14), a, now), isEmpty);
  });

  test('Today and Tomorrow are Italian for it', () {
    expect(dayLabel(DateTime(2026, 3, 10), now, locale: 'it'), 'Oggi');
    expect(dayLabel(DateTime(2026, 3, 11), now, locale: 'it'), 'Domani');
  });
}
