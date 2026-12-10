import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/movie.dart';
import '../services/api_service.dart';
import '../services/favorites_service.dart';
import '../services/favorites_store.dart';
import '../services/filter_preferences_store.dart';
import '../services/movie_source.dart';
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

  /// Persistence for the filter choices; defaults to an in-memory store, so
  /// filters reset on every launch.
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
      widget.filterPreferencesStore ?? InMemoryFilterPreferencesStore();
  final Set<String> _selectedCinemas = {};
  Set<String> _favoriteMovieTitles = {};
  String? _selectedDateStr; // null = no filter
  bool _lateShowsOnly = false; // only shows starting at or after 21:30
  String _searchQuery = '';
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
      _selectedDateStr = prefs.selectedDate;
    });
  }

  void _savePreferences() {
    _preferencesStore.save(
      FilterPreferences(
        selectedCinemas: {..._selectedCinemas},
        lateShowsOnly: _lateShowsOnly,
        selectedDate: _selectedDateStr,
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

  List<String> _getAvailableDates(List<MovieAvailability> movies) {
    final dates = <String>{};
    for (final movie in movies) {
      for (final cinema in movie.cinemas) {
        if (cinema.date.isNotEmpty) dates.add(cinema.date);
      }
    }
    final sorted = dates.toList()..sort();
    return sorted;
  }

  String _formatDateChip(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      final now = (widget.now ?? DateTime.now)();
      final today = DateTime(now.year, now.month, now.day);
      final d = DateTime(date.year, date.month, date.day);
      if (d == today) return 'Today';
      if (d == today.add(const Duration(days: 1))) return 'Tomorrow';
      return DateFormat('EEE d').format(date);
    } catch (_) {
      return dateStr;
    }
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
      if (applyDateFilter && _selectedDateStr != null) {
        filtered = filtered
            .where(
              (movie) => movie.cinemas.any((c) => c.date == _selectedDateStr),
            )
            .toList();
      }

      // Late shows (Now Showing only): the late show must also be on the
      // selected date and at one of the selected cinemas.
      if (applyDateFilter && _lateShowsOnly) {
        filtered = filtered
            .where(
              (movie) => movie.hasLateShow(
                date: _selectedDateStr,
                cinemas: _selectedCinemas,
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
      appBar: AppBar(
        title: const Text('Movies'),
        actions: [
          FutureBuilder<List<List<MovieAvailability>>>(
            future: _moviesFuture,
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const SizedBox();

              final allMovies = snapshot.data!.expand((l) => l).toList();
              final cinemas = _getUniqueCinemas(allMovies);

              return IconButton(
                icon: const Icon(Icons.filter_list),
                onPressed: () => _showCinemaFilterDialog(cinemas),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              _refreshMovies();
            },
          ),
          IconButton(
            icon: const Icon(Icons.favorite),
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
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      SettingsScreen(themeController: widget.themeController),
                ),
              );
            },
          ),
        ],
      ),
      body: FutureBuilder<List<List<MovieAvailability>>>(
        future: _moviesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No movies found.'));
          }

          final nowShowingAll = snapshot.data![0];
          final comingSoonAll = snapshot.data![1];

          final availableDates = _getAvailableDates(nowShowingAll);
          final nowShowing = _filterMovies(
            nowShowingAll,
            applyDateFilter: true,
          );
          final comingSoon = _filterMovies(comingSoonAll);

          if (nowShowing.isEmpty && comingSoon.isEmpty) {
            if (_searchQuery.isNotEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('No movies found for "$_searchQuery"'),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () {
                        setState(() {
                          _searchController.clear();
                          _searchQuery = '';
                        });
                      },
                      icon: const Icon(Icons.clear),
                      label: const Text('Clear Search'),
                    ),
                  ],
                ),
              );
            }
            return const Center(
              child: Text('No movies found for this filter.'),
            );
          }

          return NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) {
              return [
                SliverAppBar(
                  expandedHeight: _tabController.index == 0 ? 200.0 : 150.0,
                  floating: true,
                  pinned: false,
                  snap: true,
                  automaticallyImplyLeading: false,
                  flexibleSpace: FlexibleSpaceBar(
                    background: SafeArea(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Search bar
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8.0,
                              vertical: 4.0,
                            ),
                            child: TextField(
                              controller: _searchController,
                              decoration: InputDecoration(
                                hintText: 'Search movies...',
                                prefixIcon: const Icon(Icons.search),
                                suffixIcon: _searchQuery.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(Icons.clear),
                                        onPressed: () {
                                          setState(() {
                                            _searchController.clear();
                                            _searchQuery = '';
                                          });
                                        },
                                      )
                                    : null,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                filled: true,
                                fillColor: Theme.of(
                                  context,
                                ).scaffoldBackgroundColor,
                              ),
                              onChanged: (value) {
                                setState(() {
                                  _searchQuery = value;
                                });
                              },
                            ),
                          ),
                          // Date chips — Now Showing tab only
                          if (_tabController.index == 0 &&
                              availableDates.isNotEmpty)
                            SizedBox(
                              height: 40,
                              child: ListView(
                                scrollDirection: Axis.horizontal,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: FilterChip(
                                      avatar: const Icon(
                                        Icons.nightlight_round,
                                        size: 18,
                                      ),
                                      label: const Text('From 21:30'),
                                      tooltip:
                                          'Only shows starting at 21:30 or later',
                                      selected: _lateShowsOnly,
                                      showCheckmark: false,
                                      onSelected: (value) => setState(() {
                                        _lateShowsOnly = value;
                                        _savePreferences();
                                      }),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: ChoiceChip(
                                      label: const Text('All'),
                                      selected: _selectedDateStr == null,
                                      onSelected: (_) => setState(() {
                                        _selectedDateStr = null;
                                        _savePreferences();
                                      }),
                                    ),
                                  ),
                                  ...availableDates.map(
                                    (d) => Padding(
                                      padding: const EdgeInsets.only(right: 6),
                                      child: ChoiceChip(
                                        label: Text(_formatDateChip(d)),
                                        selected: _selectedDateStr == d,
                                        onSelected: (_) => setState(() {
                                          _selectedDateStr = d;
                                          _savePreferences();
                                        }),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          // Tab bar
                          TabBar(
                            controller: _tabController,
                            tabs: const [
                              Tab(
                                text: 'Now Showing',
                                icon: Icon(Icons.play_circle_outline),
                              ),
                              Tab(
                                text: 'Coming Soon',
                                icon: Icon(Icons.upcoming),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (_selectedCinemas.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8.0,
                        vertical: 4.0,
                      ),
                      child: Chip(
                        label: Text(
                          'Filtering by: ${_selectedCinemas.length} cinemas',
                        ),
                        onDeleted: () {
                          setState(() {
                            _selectedCinemas.clear();
                          });
                          _savePreferences();
                        },
                      ),
                    ),
                  ),
              ];
            },
            body: TabBarView(
              controller: _tabController,
              children: [
                _buildMovieGrid(nowShowing, 'nowShowing'),
                _buildMovieGrid(comingSoon, 'comingSoon'),
              ],
            ),
          );
        },
      ),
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
