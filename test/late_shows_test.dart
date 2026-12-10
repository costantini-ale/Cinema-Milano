import 'package:flutter_test/flutter_test.dart';

import 'package:app/models/movie.dart';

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
}
