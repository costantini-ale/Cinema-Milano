import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:app/services/favorites_service.dart';

import 'support/fakes.dart';

/// Preferences whose writes are refused, as when the disk is full.
class _RefusingPrefs extends Fake implements SharedPreferences {
  @override
  String? getString(String key) => null;

  @override
  Future<bool> setString(String key, String value) async => false;
}

void main() {
  // Story 49: setString returns false rather than throwing.
  test('a refused write counts as a failed save', () async {
    final service = FavoritesService(prefs: () async => _RefusingPrefs());
    expect(() => service.toggleFavorite(movieAt('Dune')), throwsException);
  });

  test('a successful write reports the new state', () async {
    SharedPreferences.setMockInitialValues({});
    final service = FavoritesService();
    expect(await service.toggleFavorite(movieAt('Dune')), isTrue);
    expect(await service.toggleFavorite(movieAt('Dune')), isFalse);
  });
}
