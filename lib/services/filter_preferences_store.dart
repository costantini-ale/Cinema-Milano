import 'package:shared_preferences/shared_preferences.dart';

/// The list screen's filter choices that can outlive the screen.
class FilterPreferences {
  const FilterPreferences({
    this.selectedCinemas = const {},
    this.lateShowsOnly = false,
    this.selectedDate,
    this.allDates = false,
  });

  final Set<String> selectedCinemas;

  /// Only shows starting at or after 21:30.
  final bool lateShowsOnly;

  /// Last chosen day as `yyyy-MM-dd`; null = never chosen (opens on Today).
  /// A day in the past is ignored by the screen, which opens on Today.
  final String? selectedDate;

  /// The user chose "All dates" (overrides [selectedDate]).
  final bool allDates;
}

/// Loads and saves [FilterPreferences].
abstract class FilterPreferencesStore {
  Future<FilterPreferences> load();
  Future<void> save(FilterPreferences preferences);
}

/// Production store, backed by SharedPreferences like the theme and favorites.
class SharedPreferencesFilterPreferencesStore
    implements FilterPreferencesStore {
  static const String _cinemasKey = 'filter_cinemas';
  static const String _lateKey = 'filter_late_shows';
  static const String _dateKey = 'filter_date';
  static const String _allDatesKey = 'filter_all_dates';

  @override
  Future<FilterPreferences> load() async {
    final prefs = await SharedPreferences.getInstance();
    return FilterPreferences(
      selectedCinemas: (prefs.getStringList(_cinemasKey) ?? const []).toSet(),
      lateShowsOnly: prefs.getBool(_lateKey) ?? false,
      selectedDate: prefs.getString(_dateKey),
      allDates: prefs.getBool(_allDatesKey) ?? false,
    );
  }

  @override
  Future<void> save(FilterPreferences preferences) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _cinemasKey,
      preferences.selectedCinemas.toList()..sort(),
    );
    await prefs.setBool(_lateKey, preferences.lateShowsOnly);
    await prefs.setBool(_allDatesKey, preferences.allDates);
    final date = preferences.selectedDate;
    if (date == null) {
      await prefs.remove(_dateKey);
    } else {
      await prefs.setString(_dateKey, date);
    }
  }
}

/// Keeps filters only while the app runs; for tests and previews.
class InMemoryFilterPreferencesStore implements FilterPreferencesStore {
  FilterPreferences _value = const FilterPreferences();

  @override
  Future<FilterPreferences> load() async => _value;

  @override
  Future<void> save(FilterPreferences preferences) async {
    _value = preferences;
  }
}
