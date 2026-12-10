import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/movie.dart';
import '../services/api_service.dart';
import '../services/favorites_service.dart';
import '../services/favorites_store.dart';
import '../services/filter_preferences_store.dart';
import '../services/movie_source.dart';
import '../services/showtime_dates.dart';
import '../services/showtime_parser.dart';
import '../services/theme_service.dart';
import 'cinema_availability_screen.dart';
import 'favorites_screen.dart';
import 'settings_screen.dart';
import '../services/update_service.dart';
import '../widgets/poster_card.dart';
import '../widgets/update_dialog.dart';

class MovieListScreen extends StatefulWidget {
  final ThemeController themeController;

  /// Where movies come from; defaults to the HTTP [ApiService].
  final MovieSource? movieSource;

  /// Favorites persistence; defaults to [FavoritesService].
  final FavoritesStore? favoritesStore;

  /// Persistence for the filter choices; defaults to
  /// [SharedPreferencesFilterPreferencesStore].
  final FilterPreferencesStore? filterPreferencesStore;

  /// Clock used for "Today" / "Tomorrow" labels; defaults to [DateTime.now].
  final DateTime Function()? now;

  const MovieListScreen({
    super.key,
    required this.themeController,
    this.movieSource,
    this.favoritesStore,
    this.filterPreferencesStore,
    this.now,
  });

  @override
  State<MovieListScreen> createState() => _MovieListScreenState();
}

class _MovieListScreenState extends State<MovieListScreen>
    with SingleTickerProviderStateMixin {
  late Future<List<List<MovieAvailability>>> _moviesFuture;
  late final MovieSource _movieSource = widget.movieSource ?? ApiService();
  late final FavoritesStore _favoritesService =
      widget.favoritesStore ?? FavoritesService();
  late final FilterPreferencesStore _preferencesStore =
      widget.filterPreferencesStore ??
      SharedPreferencesFilterPreferencesStore();
  final Set<String> _selectedCinemas = {};
  Set<String> _favoriteMovieTitles = {};
  late DateTime _selectedDay; // opens on Today
  bool _allDates = false;
  bool _lateShowsOnly = false; // only shows starting at or after 21:30
  String _searchQuery = '';
  bool _searchOpen = false;
  final TextEditingController _searchController = TextEditingController();
  late TabController _tabController;

  /// Silent launch-time update check; failures are ignored.
  Future<void> _checkForUpdate() async {
    if (!UpdateService.isSupported) return;
    try {
      if (!await UpdateService.autoCheckEnabled()) return;
      final release = await UpdateService.checkForUpdate(respectSkipped: true);
      if (release != null && mounted) {
        await showUpdateDialog(context, release);
      }
    } catch (e) {
      debugPrint('Update check failed: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    _selectedDay = _today;
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() {}); // Rebuild when tab changes to show/hide date picker
    });
    _refreshMovies();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkForUpdate());
    _loadFavorites();
    _loadPreferences();
  }

  void _refreshMovies() {
    setState(() {
      _moviesFuture = Future.wait([
        _movieSource.getCurrentMovies(),
        _movieSource.getComingSoonMovies(),
      ]);
    });
  }

  Future<void> _loadPreferences() async {
    final prefs = await _preferencesStore.load();
    if (!mounted) return;
    setState(() {
      _selectedCinemas
        ..clear()
        ..addAll(prefs.selectedCinemas);
      _lateShowsOnly = prefs.lateShowsOnly;
      _allDates = prefs.allDates;
      // A day that has passed (or can't be read) falls back to Today.
      final saved = DateTime.tryParse(prefs.selectedDate ?? '');
      final day = saved == null
          ? null
          : DateTime(saved.year, saved.month, saved.day);
      _selectedDay = day != null && !day.isBefore(_today) ? day : _today;
    });
  }

  void _savePreferences() {
    _preferencesStore.save(
      FilterPreferences(
        selectedCinemas: {..._selectedCinemas},
        lateShowsOnly: _lateShowsOnly,
        selectedDate: _isoDay(_selectedDay),
        allDates: _allDates,
      ),
    );
  }

  Future<void> _loadFavorites() async {
    final favorites = await _favoritesService.getFavorites();
    if (mounted) {
      setState(() {
        _favoriteMovieTitles = favorites.map((m) => m.movie.title).toSet();
      });
    }
  }

  /// Flips the heart at once, then saves. A failed save puts the heart back
  /// and says so; a successful one confirms, with Undo when removing.
  Future<void> _toggleFavorite(MovieAvailability movieAvail) async {
    final title = movieAvail.movie.title;
    final messenger = ScaffoldMessenger.of(context);
    final wasFavorite = _favoriteMovieTitles.contains(title);

    void show(bool favorite) => setState(() {
      favorite
          ? _favoriteMovieTitles.add(title)
          : _favoriteMovieTitles.remove(title);
    });

    show(!wasFavorite);
    try {
      await _favoritesService.toggleFavorite(movieAvail);
    } catch (e) {
      debugPrint('Saving favorite failed: $e');
      if (!mounted) return;
      show(wasFavorite);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text("Couldn't save favorite. Try again.")),
        );
      return;
    }
    if (!mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            wasFavorite ? 'Removed from favorites' : 'Added to favorites',
          ),
          action: wasFavorite
              ? SnackBarAction(
                  label: 'Undo',
                  onPressed: () => _toggleFavorite(movieAvail),
                )
              : null,
        ),
      );
  }

  DateTime get _now => (widget.now ?? DateTime.now)();

  DateTime get _today => DateTime(_now.year, _now.month, _now.day);

  static String _isoDay(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  DateTime? _dayOf(String date) {
    final d = parseShowtime(date, '00:00', now: _now);
    return d == null ? null : DateTime(d.year, d.month, d.day);
  }

  bool _onSelectedDay(CinemaAvailability c) =>
      _allDates || _dayOf(c.date) == _selectedDay;

  /// Today, the other days with showtimes, and the selected day, in order.
  List<DateTime> _dateChoices(List<MovieAvailability> movies) {
    final days = <DateTime>{_today, _selectedDay};
    for (final movie in movies) {
      for (final c in movie.cinemas) {
        final d = _dayOf(c.date);
        if (d != null && !d.isBefore(_today)) days.add(d);
      }
    }
    return days.toList()..sort();
  }

  List<String> _getUniqueCinemas(List<MovieAvailability> movies) {
    final cinemas = <String>{'All'};
    for (var movie in movies) {
      for (var cinema in movie.cinemas) {
        cinemas.add(cinema.cinemaName);
      }
    }
    return cinemas.toList()..sort();
  }

  List<MovieAvailability> _filterMovies(
    List<MovieAvailability> movies, {
    bool applyDateFilter = false,
  }) {
    try {
      var filtered = movies;

      // Filter by selected date (Now Showing only)
      if (applyDateFilter && !_allDates) {
        filtered = filtered
            .where((movie) => movie.cinemas.any(_onSelectedDay))
            .toList();
      }

      // Late shows (Now Showing only): the late show must also be on the
      // selected date and at one of the selected cinemas.
      if (applyDateFilter && _lateShowsOnly) {
        filtered = filtered
            .where(
              (movie) => movie.cinemas.any(
                (c) =>
                    _onSelectedDay(c) &&
                    (_selectedCinemas.isEmpty ||
                        _selectedCinemas.contains(c.cinemaName)) &&
                    c.showtimes.any((s) => isLateShow(s.time)),
              ),
            )
            .toList();
      }

      // Filter by cinema
      if (_selectedCinemas.isNotEmpty) {
        filtered = filtered.where((movie) {
          return movie.cinemas.any(
            (c) => _selectedCinemas.contains(c.cinemaName),
          );
        }).toList();
      }

      // Filter by search query
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase().trim();
        final normalizedQuery = query.replaceAll(' ', '');

        if (query.isNotEmpty) {
          filtered = filtered.where((movie) {
            final title = movie.movie.title.toLowerCase();
            final normalizedTitle = title.replaceAll(' ', '');

            // Check both original (with spaces respected) and normalized (ignoring spaces)
            // This handles "L'uovo" vs "L' uovo"
            return title.contains(query) ||
                normalizedTitle.contains(normalizedQuery);
          }).toList();
        }
      }

      return filtered;
    } catch (e) {
      debugPrint('Error filtering movies: $e');
      return []; // Return empty list on error to avoid crash
    }
  }

  void _showCinemaFilterDialog(List<String> allCinemas) {
    final cinemas = allCinemas.where((c) => c != 'All').toList();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text('Select Cinemas'),
              content: SingleChildScrollView(
                child: ListBody(
                  children: cinemas.map((cinema) {
                    final isSelected = _selectedCinemas.contains(cinema);
                    return CheckboxListTile(
                      value: isSelected,
                      title: Text(cinema),
                      onChanged: (bool? value) {
                        setStateDialog(() {
                          if (value == true) {
                            _selectedCinemas.add(cinema);
                          } else {
                            _selectedCinemas.remove(cinema);
                          }
                        });
                        _savePreferences();
                      },
                    );
                  }).toList(),
                ),
              ),
              actions: [
                TextButton(
                  child: const Text('Clear All'),
                  onPressed: () {
                    setStateDialog(() {
                      _selectedCinemas.clear();
                    });
                    _savePreferences();
                  },
                ),
                TextButton(
                  child: const Text('Done'),
                  onPressed: () {
                    Navigator.of(context).pop();
                    setState(() {});
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // One header for every state: app bar (title + actions) with pinned,
      // text-only tabs. No hard-coded heights, so it never changes size
      // between tabs. Loading, error and empty states render in the body.
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: _searchOpen
            ? TextField(
                controller: _searchController,
                autofocus: true,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  hintText: 'Search movies...',
                  border: InputBorder.none,
                ),
                onChanged: (value) => setState(() => _searchQuery = value),
              )
            : const Text(
                'CineMilano',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
        actions: _searchOpen
            ? [
                IconButton(
                  icon: const Icon(Icons.close),
                  tooltip: 'Close search',
                  onPressed: _closeSearch,
                ),
              ]
            : [
                IconButton(
                  icon: const Icon(Icons.search),
                  tooltip: 'Search',
                  onPressed: () => setState(() => _searchOpen = true),
                ),
                FutureBuilder<List<List<MovieAvailability>>>(
                  future: _moviesFuture,
                  builder: (context, snapshot) {
                    final cinemas = snapshot.hasData
                        ? _getUniqueCinemas(
                            snapshot.data!.expand((l) => l).toList(),
                          )
                        : const <String>['All'];
                    return IconButton(
                      icon: const Icon(Icons.filter_list),
                      tooltip: 'Filter by cinema',
                      onPressed: snapshot.hasData
                          ? () => _showCinemaFilterDialog(cinemas)
                          : null,
                    );
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Refresh',
                  onPressed: _refreshMovies,
                ),
                IconButton(
                  icon: const Icon(Icons.favorite),
                  tooltip: 'Favorites',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const FavoritesScreen(),
                      ),
                    ).then((_) => _loadFavorites());
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.settings),
                  tooltip: 'Settings',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => SettingsScreen(
                          themeController: widget.themeController,
                        ),
                      ),
                    );
                  },
                ),
              ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Now Showing'),
            Tab(text: 'Coming Soon'),
          ],
        ),
      ),
      // The filter row sits under the tabs, outside the scrolling grid, so
      // it is pinned and visible in every state.
      body: Column(
        children: [
          _buildFilterRow(),
          Expanded(
            child: FutureBuilder<List<List<MovieAvailability>>>(
              future: _moviesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                } else if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(child: Text('No movies found.'));
                }
                final nowShowing = _filterMovies(
                  snapshot.data![0],
                  applyDateFilter: true,
                );
                final comingSoon = _filterMovies(snapshot.data![1]);
                return TabBarView(
                  controller: _tabController,
                  children: [
                    _buildMovieGrid(nowShowing, 'nowShowing'),
                    _buildMovieGrid(comingSoon, 'comingSoon'),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _closeSearch() {
    setState(() {
      _searchOpen = false;
      _searchController.clear();
      _searchQuery = '';
    });
  }

  /// Date selector with the late-show time filter beside it (Now Showing
  /// only; inert on Coming Soon), and the active-cinema chip.
  Widget _buildFilterRow() {
    return FutureBuilder<List<List<MovieAvailability>>>(
      future: _moviesFuture,
      builder: (context, snapshot) {
        final onNowShowing = _tabController.index == 0;
        final days = _dateChoices(
          snapshot.hasData ? snapshot.data![0] : const [],
        );
        void choose({DateTime? day, bool all = false}) {
          setState(() {
            _allDates = all;
            if (day != null) _selectedDay = day;
          });
          _savePreferences();
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        ChoiceChip(
                          label: const Text('All dates'),
                          selected: _allDates,
                          onSelected: onNowShowing
                              ? (_) => choose(all: true)
                              : null,
                        ),
                        for (final d in days) ...[
                          const SizedBox(width: 6),
                          ChoiceChip(
                            label: Text(dayLabel(d, _now)),
                            selected: !_allDates && _selectedDay == d,
                            onSelected: onNowShowing
                                ? (_) => choose(day: d)
                                : null,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    avatar: const Icon(Icons.nightlight_round, size: 18),
                    label: const Text('From 21:30'),
                    tooltip: 'Only shows starting at 21:30 or later',
                    selected: _lateShowsOnly,
                    showCheckmark: false,
                    onSelected: onNowShowing
                        ? (value) {
                            setState(() => _lateShowsOnly = value);
                            _savePreferences();
                          }
                        : null,
                  ),
                ),
              ],
            ),
            if (_selectedCinemas.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8.0,
                  vertical: 4.0,
                ),
                child: Chip(
                  label: Text(
                    'Filtering by: ${_selectedCinemas.length} cinemas',
                  ),
                  onDeleted: () {
                    setState(() => _selectedCinemas.clear());
                    _savePreferences();
                  },
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildMovieGrid(List<MovieAvailability> movies, String key) {
    if (movies.isEmpty) {
      return const Center(child: Text('No movies in this category.'));
    }

    return ScrollConfiguration(
      behavior: NoScrollbarBehavior(),
      child: GridView.builder(
        key: PageStorageKey(key),
        padding: const EdgeInsets.all(8.0),
        gridDelegate: PosterCard.gridDelegate,
        itemCount: movies.length,
        itemBuilder: (context, index) {
          final movieAvail = movies[index];
          final movie = movieAvail.movie;

          final heroScope = '$key-$index';
          return PosterCard(
            movie: movie,
            heroScope: heroScope,
            subtitle:
                'Available at: ${movieAvail.cinemas.map((c) => c.cinemaName).join(', ')}',
            topRight: movie.specialEvent != null
                ? EventBadge(movie.specialEvent!)
                : null,
            topLeft: FavoriteHeart(
              isFavorite: _favoriteMovieTitles.contains(movie.title),
              onTap: () => _toggleFavorite(movieAvail),
            ),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  // With the late-show filter on, the detail screen lists
                  // only late showtimes. The card keeps the full data so a
                  // favorite is saved with every showtime.
                  builder: (context) => CinemaAvailabilityScreen(
                    heroScope: heroScope,
                    movieAvailability: key == 'nowShowing' && _lateShowsOnly
                        ? movieAvail.onlyLateShows()
                        : movieAvail,
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class NoScrollbarBehavior extends MaterialScrollBehavior {
  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }
}
