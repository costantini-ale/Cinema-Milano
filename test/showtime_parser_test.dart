import 'package:flutter_test/flutter_test.dart';

import 'package:app/services/showtime_parser.dart';

void main() {
  final now = DateTime(2026, 3, 10, 15, 45);

  DateTime? parse(String date, String time) =>
      parseShowtime(date, time, now: now);

  group('dates', () {
    test('today and oggi resolve to now\'s date', () {
      expect(parse('today', '20:30'), DateTime(2026, 3, 10, 20, 30));
      expect(parse('Oggi', '20:30'), DateTime(2026, 3, 10, 20, 30));
    });

    test('tomorrow and domani resolve to the next day', () {
      expect(parse('tomorrow', '20:30'), DateTime(2026, 3, 11, 20, 30));
      expect(parse(' DOMANI ', '20:30'), DateTime(2026, 3, 11, 20, 30));
    });

    test('tomorrow rolls over month end', () {
      expect(
        parseShowtime('tomorrow', '10:00', now: DateTime(2026, 1, 31)),
        DateTime(2026, 2, 1, 10, 0),
      );
    });

    test('dd/MM/yyyy', () {
      expect(parse('05/04/2026', '18:00'), DateTime(2026, 4, 5, 18, 0));
    });

    test('out-of-range dd/MM/yyyy reports failure', () {
      expect(parse('31/02/2025', '18:00'), isNull);
      expect(parse('10/13/2025', '18:00'), isNull);
      expect(parse('00/01/2025', '18:00'), isNull);
    });

    test('ISO dates', () {
      expect(parse('2026-04-19', '18:00'), DateTime(2026, 4, 19, 18, 0));
    });

    test('unparseable date reports failure instead of defaulting to today', () {
      expect(parse('someday', '18:00'), isNull);
      expect(parse('', '18:00'), isNull);
      expect(parse('aa/bb/cccc', '18:00'), isNull);
    });
  });

  group('times', () {
    test('24h', () {
      expect(parse('today', '00:05'), DateTime(2026, 3, 10, 0, 5));
      expect(parse('today', '23:59'), DateTime(2026, 3, 10, 23, 59));
    });

    test('AM/PM', () {
      expect(parse('today', '7:30 PM'), DateTime(2026, 3, 10, 19, 30));
      expect(parse('today', '7:30 AM'), DateTime(2026, 3, 10, 7, 30));
    });

    test('12 AM is midnight and 12 PM is noon', () {
      expect(parse('today', '12:15 AM'), DateTime(2026, 3, 10, 0, 15));
      expect(parse('today', '12:15 PM'), DateTime(2026, 3, 10, 12, 15));
    });

    test('tolerates suffixes and alternate separators', () {
      expect(parse('today', '21:15 (VO)'), DateTime(2026, 3, 10, 21, 15));
      expect(parse('today', '20:30h'), DateTime(2026, 3, 10, 20, 30));
      expect(parse('today', '20.30'), DateTime(2026, 3, 10, 20, 30));
      expect(parse('today', '7:30PM'), DateTime(2026, 3, 10, 19, 30));
      expect(parse('today', '7:30 pm'), DateTime(2026, 3, 10, 19, 30));
    });

    test('unparseable time reports failure', () {
      expect(parse('today', 'late'), isNull);
      expect(parse('today', ''), isNull);
      expect(parse('today', '25:00'), isNull);
      expect(parse('today', '10:75'), isNull);
    });
  });
}
