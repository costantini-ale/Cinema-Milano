/// The list screen's filter choices that can outlive the screen.
class FilterPreferences {
  const FilterPreferences({
    this.selectedCinemas = const {},
    this.lateShowsOnly = false,
    this.selectedDate,
  });

  final Set<String> selectedCinemas;

  /// Only shows starting at or after 21:30.
  final bool lateShowsOnly;

  /// Date string as used in `CinemaAvailability.date`; null = all dates.
  final String? selectedDate;
}

/// Loads and saves [FilterPreferences].
abstract class FilterPreferencesStore {
  Future<FilterPreferences> load();
  Future<void> save(FilterPreferences preferences);
}

/// Default store: remembers filters only while the app runs, so every launch
/// starts unfiltered (the behaviour before filters were persisted).
class InMemoryFilterPreferencesStore implements FilterPreferencesStore {
  FilterPreferences _value = const FilterPreferences();

  @override
  Future<FilterPreferences> load() async => _value;

  @override
  Future<void> save(FilterPreferences preferences) async {
    _value = preferences;
  }
}
