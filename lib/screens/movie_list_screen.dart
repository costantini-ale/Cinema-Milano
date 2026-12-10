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

/// Load state of one tab. [data] survives a refresh, so films stay on screen
/// while a reload runs or after it fails; [error] only decides the screen
/// when there is no [data] yet.
class _TabLoad {
  const _TabLoad({this.data, this.error, this.loading = false});

  final List<MovieAvailability>? data;
  final Object? error;
  final bool loading;
}

class _MovieListScreenState extends State<MovieListScreen>
    with SingleTickerProviderStateMixin {
  _TabLoad _nowShowingLoad = const _TabLoad(loading: true);
  _TabLoad _comingSoonLoad = const _TabLoad(loading: true);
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

  /// Reloads one tab without touching the other. Existing films stay visible.
  Future<void> _loadTab(int tab) async {
    final isNowShowing = tab == 0;
    final previous = isNowShowing ? _nowShowingLoad : _comingSoonLoad;
    void store(_TabLoad load) {
      if (isNowShowing) {
        _nowShowingLoad = load;
      } else {
        _comingSoonLoad = load;
      }
    }

    setState(() => store(_TabLoad(data: previous.data, loading: true)));

    try {
      final data = await (isNowShowing
          ? _movieSource.getCurrentMovies()
          : _movieSource.getComingSoonMovies());
      if (!mounted) return;
      setState(() => store(_TabLoad(data: data)));
    } catch (e) {
      debugPrint('Loading tab $tab failed: $e');
      if (!mounted) return;
      setState(() => store(_TabLoad(data: previous.data, error: e)));
      if (previous.data != null) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                "Couldn't refresh ${isNowShowing ? 'Now Showing' : 'Coming Soon'}. "
                'Showing the films from your last update.',
              ),
            ),
          );
      }
    }
  }

  Future<void> _refreshMovies() => Future.wait([_loadTab(0), _loadTab(1)]);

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
          if (_nowShowingLoad.data != null || _comingSoonLoad.data != null)
            IconButton(
              icon: const Icon(Icons.filter_list),
              onPressed: () => _showCinemaFilterDialog(
                _getUniqueCinemas([
                  ...?_nowShowingLoad.data,
                  ...?_comingSoonLoad.data,
                ]),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshMovies,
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
      body: Builder(
        builder: (context) {
          final nowShowingAll = _nowShowingLoad.data ?? const [];
          final comingSoonAll = _comingSoonLoad.data ?? const [];

          final availableDates = _getAvailableDates(nowShowingAll);
          final nowShowing = _filterMovies(
            nowShowingAll,
            applyDateFilter: true,
          );
          final comingSoon = _filterMovies(comingSoonAll);

          // Both lists loaded but nothing to show: replace the screen.
          if (_nowShowingLoad.data != null &&
              _comingSoonLoad.data != null &&
              nowShowing.isEmpty &&
              comingSoon.isEmpty) {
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
              children: [_buildTab(0, nowShowing), _buildTab(1, comingSoon)],
            ),
          );
        },
      ),
    );
  }

  /// One tab's body: skeletons on first load, an error with Retry when there
  /// is nothing to show, otherwise the (pull-to-refresh) grid.
  Widget _buildTab(int tab, List<MovieAvailability> movies) {
    final key = tab == 0 ? 'nowShowing' : 'comingSoon';
    final load = tab == 0 ? _nowShowingLoad : _comingSoonLoad;
    if (load.data == null) {
      if (load.error != null && !load.loading) {
        return _TabError(
          label: tab == 0 ? 'Now Showing' : 'Coming Soon',
          onRetry: () => _loadTab(tab),
        );
      }
      return _PosterSkeleton(key: ValueKey('skeleton-$key'));
    }
    return RefreshIndicator(
      onRefresh: () => _loadTab(tab),
      child: _buildMovieGrid(movies, key),
    );
  }

  Widget _buildMovieGrid(List<MovieAvailability> movies, String key) {
    if (movies.isEmpty) {
      return ListView(
        key: PageStorageKey(key),
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 120),
          Center(child: Text('No movies in this category.')),
        ],
      );
    }

    return ScrollConfiguration(
      behavior: NoScrollbarBehavior(),
      child: GridView.builder(
        key: PageStorageKey(key),
        physics: const AlwaysScrollableScrollPhysics(),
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
              onTap: () async {
                await _favoritesService.toggleFavorite(movieAvail);
                await _loadFavorites();
              },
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

/// Poster-shaped placeholders shown while a tab loads for the first time.
class _PosterSkeleton extends StatelessWidget {
  const _PosterSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceContainerHighest;
    return Semantics(
      label: 'Loading films',
      child: ExcludeSemantics(
        child: GridView.builder(
          padding: const EdgeInsets.all(8.0),
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: PosterCard.gridDelegate,
          itemCount: 6,
          itemBuilder: (context, _) => ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: ColoredBox(color: color),
          ),
        ),
      ),
    );
  }
}

/// Plain-language failure for one tab, with a way to try again.
class _TabError extends StatelessWidget {
  const _TabError({required this.label, required this.onRetry});

  final String label;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off, size: 40, color: scheme.onSurfaceVariant),
            const SizedBox(height: 16),
            Text(
              "Couldn't load $label. Check your connection and try again.",
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: scheme.onSurface),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
