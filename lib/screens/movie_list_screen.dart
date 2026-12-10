import 'package:flutter/material.dart';
import '../models/movie.dart';
import '../services/api_service.dart';
import '../services/card_subtitle.dart';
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
      widget.filterPreferencesStore ??
      SharedPreferencesFilterPreferencesStore();
  final Set<String> _selectedCinemas = {};
  Set<String> _favoriteMovieTitles = {};
  final Set<String> _pendingFavorites = {}; // titles with a save in flight
  late DateTime _selectedDay; // opens on Today
  bool _allDates = false;
  bool _lateShowsOnly = false; // only shows from lateShowStartLabel on
  bool _preferencesLoaded = false; // hold the grid until saved filters apply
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
    FilterPreferences prefs;
    try {
      prefs = await _preferencesStore.load();
    } catch (e) {
      debugPrint('Loading filter preferences failed: $e');
      prefs = const FilterPreferences();
    }
    if (!mounted) return;
    setState(() {
      _preferencesLoaded = true;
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
    // A save for this film is still running; a second tap would read the
    // heart's optimistic state, not the stored one.
    if (!_pendingFavorites.add(title)) return;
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
      _pendingFavorites.remove(title);
    } catch (e) {
      _pendingFavorites.remove(title);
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

  /// Applies the active filters. [stages] limits which ones run (all by
  /// default); the date and late-show stages only exist on Now Showing, which
  /// is what [applyDateFilter] says.
  List<MovieAvailability> _filterMovies(
    List<MovieAvailability> movies, {
    bool applyDateFilter = false,
    Set<_Stage> stages = const {..._Stage.values},
  }) {
    try {
      var filtered = movies;

      // Filter by cinema
      if (stages.contains(_Stage.cinema) && _selectedCinemas.isNotEmpty) {
        filtered = filtered.where((movie) {
          return movie.cinemas.any(
            (c) => _selectedCinemas.contains(c.cinemaName),
          );
        }).toList();
      }

      // Date and late shows (Now Showing only): keep films with a showing
      // still to come, judged exactly as the card subtitle does.
      final cinemas = stages.contains(_Stage.cinema)
          ? _selectedCinemas
          : const <String>{};
      bool hasUpcoming(MovieAvailability movie, {required bool lateOnly}) =>
          upcomingShowings(
            movie,
            now: _now,
            selectedCinemas: cinemas,
            day: _selectedDay,
            allDates: _allDates,
            lateOnly: lateOnly,
          ).isNotEmpty;

      if (stages.contains(_Stage.date) && applyDateFilter) {
        filtered = filtered
            .where((m) => hasUpcoming(m, lateOnly: false))
            .toList();
      }

      if (stages.contains(_Stage.late) && applyDateFilter && _lateShowsOnly) {
        filtered = filtered
            .where((m) => hasUpcoming(m, lateOnly: true))
            .toList();
      }

      // Filter by search query
      if (stages.contains(_Stage.search) && _searchQuery.isNotEmpty) {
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

  /// The first filter that takes the films to none, found by switching the
  /// filters on one at a time. Null when there is nothing to blame (no data).
  _Stage? _emptyCause(List<MovieAvailability> all, {required bool nowShowing}) {
    if (all.isEmpty) return null;
    final enabled = <_Stage>{};
    for (final stage in _Stage.values) {
      enabled.add(stage);
      if (_filterMovies(
        all,
        applyDateFilter: nowShowing,
        stages: enabled,
      ).isEmpty) {
        return stage;
      }
    }
    return null;
  }

  /// "today", "tomorrow", or "on Thu 12 Mar".
  String get _selectedDayPhrase {
    final label = dayLabel(_selectedDay, _now);
    final isRelative =
        _selectedDay == _today ||
        _selectedDay == DateTime(_today.year, _today.month, _today.day + 1);
    return isRelative ? label.toLowerCase() : 'on $label';
  }

  /// The empty-state copy for a tab, naming what produced no films.
  ({String message, IconData icon, bool clearsSearch, bool clearsFilters})
  _emptyState(int tab) {
    final nowShowing = tab == 0;
    final all =
        (nowShowing ? _nowShowingLoad.data : _comingSoonLoad.data) ?? const [];
    final cause = _emptyCause(all, nowShowing: nowShowing);
    final names = _selectedCinemas.toList()..sort();
    final atCinemas = _selectedCinemas.isEmpty ? '' : ' at ${names.join(', ')}';
    final query = _searchQuery.trim();

    switch (cause) {
      case _Stage.search:
        return (
          message: nowShowing
              ? 'No films match “$query”'
              : 'No upcoming films match “$query”',
          icon: Icons.search_off,
          clearsSearch: true,
          clearsFilters: false,
        );
      case _Stage.late:
        return (
          message:
              'Nothing after $lateShowStartLabel'
              '${_allDates ? '' : ' $_selectedDayPhrase'}$atCinemas',
          icon: Icons.nightlight_outlined,
          clearsSearch: false,
          clearsFilters: true,
        );
      case _Stage.date:
        return (
          message: 'Nothing showing $_selectedDayPhrase$atCinemas',
          icon: Icons.event_busy_outlined,
          clearsSearch: false,
          clearsFilters: true,
        );
      case _Stage.cinema:
        return (
          message: nowShowing
              ? 'Nothing showing$atCinemas'
              : 'No upcoming films$atCinemas',
          icon: Icons.theaters_outlined,
          clearsSearch: false,
          clearsFilters: true,
        );
      case null:
        return (
          message: nowShowing
              ? 'No films showing right now'
              : 'No upcoming films listed yet',
          icon: Icons.movie_filter_outlined,
          clearsSearch: false,
          clearsFilters: false,
        );
    }
  }

  /// Undoes the filters that can empty the tab: all dates, late show off,
  /// no cinema selection. Coming Soon only has the cinema filter, so it
  /// leaves the Now Showing date choices alone.
  void _clearFilters({required bool nowShowing}) {
    setState(() {
      _selectedCinemas.clear();
      if (nowShowing) {
        _allDates = true;
        _lateShowsOnly = false;
      }
    });
    _savePreferences();
  }

  /// Every cinema known from either tab, plus any saved selection that no
  /// longer shows films, so it can still be unticked.
  List<String> get _knownCinemas {
    final names = {
      ..._getUniqueCinemas([
        ...?_nowShowingLoad.data,
        ...?_comingSoonLoad.data,
      ]),
      ..._selectedCinemas,
    }..remove('All');
    return names.toList()..sort();
  }

  void _showCinemasSheet() {
    final cinemas = _knownCinemas;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) {
          final theme = Theme.of(context);
          void change(VoidCallback mutate) {
            setSheetState(() => setState(mutate));
            _savePreferences();
          }

          return ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.7,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 12, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Cinemas',
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                      TextButton(
                        onPressed: _selectedCinemas.isEmpty
                            ? null
                            : () => change(_selectedCinemas.clear),
                        child: const Text('Clear'),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                  child: Text(
                    'Applies to Now Showing and Coming Soon',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final cinema in cinemas)
                        CheckboxListTile(
                          value: _selectedCinemas.contains(cinema),
                          title: Text(cinema),
                          onChanged: (value) => change(
                            () => value == true
                                ? _selectedCinemas.add(cinema)
                                : _selectedCinemas.remove(cinema),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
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
          // Chips would show defaults until the saved choices arrive.
          if (_preferencesLoaded) _buildFilterRow(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildTab(
                  0,
                  _filterMovies(
                    _nowShowingLoad.data ?? const [],
                    applyDateFilter: true,
                  ),
                ),
                _buildTab(1, _filterMovies(_comingSoonLoad.data ?? const [])),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// One tab's body: skeletons on first load, an error with Retry when there
  /// is nothing to show, otherwise the (pull-to-refresh) grid.
  Widget _buildTab(int tab, List<MovieAvailability> movies) {
    final key = tab == 0 ? 'nowShowing' : 'comingSoon';
    final load = tab == 0 ? _nowShowingLoad : _comingSoonLoad;
    if (!_preferencesLoaded) {
      return _PosterSkeleton(key: ValueKey('skeleton-$key'));
    }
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
    return Builder(
      builder: (context) {
        final onNowShowing = _tabController.index == 0;
        final days = _dateChoices(_nowShowingLoad.data ?? const []);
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
                    label: Text('From $lateShowStartLabel'),
                    tooltip:
                        'Only shows starting at $lateShowStartLabel or later',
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
            _buildCinemasRow(),
          ],
        );
      },
    );
  }

  /// The labelled Cinemas control (badge = active count) and, when a filter
  /// is on, a chip naming the cinemas that clears it in one tap. Both sit in
  /// the pinned header, so they stay put while the grid scrolls.
  Widget _buildCinemasRow() {
    final count = _selectedCinemas.length;
    final names = _selectedCinemas.toList()..sort();
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
      child: Row(
        children: [
          ActionChip(
            avatar: Badge(
              isLabelVisible: count > 0,
              label: Text('$count'),
              child: const Icon(Icons.theaters_outlined, size: 18),
            ),
            label: const Text('Cinemas'),
            tooltip: 'Choose cinemas',
            onPressed: _knownCinemas.isEmpty ? null : _showCinemasSheet,
          ),
          if (count > 0) ...[
            const SizedBox(width: 8),
            Flexible(
              child: InputChip(
                label: Text(
                  '$count ${count == 1 ? 'cinema' : 'cinemas'}: '
                  '${names.join(', ')}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                deleteButtonTooltipMessage: 'Clear cinema filter',
                onDeleted: () {
                  setState(_selectedCinemas.clear);
                  _savePreferences();
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMovieGrid(List<MovieAvailability> movies, String key) {
    if (movies.isEmpty) {
      final tab = key == 'nowShowing' ? 0 : 1;
      final state = _emptyState(tab);
      return ListView(
        key: PageStorageKey(key),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          _EmptyState(
            message: state.message,
            icon: state.icon,
            actionLabel: state.clearsSearch
                ? 'Clear Search'
                : state.clearsFilters
                ? 'Clear filters'
                : null,
            onAction: state.clearsSearch
                ? _closeSearch
                : () => _clearFilters(nowShowing: tab == 0),
          ),
        ],
      );
    }

    return ScrollConfiguration(
      behavior: NoScrollbarBehavior(),
      child: GridView.builder(
        key: PageStorageKey(key),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(8.0),
        gridDelegate: PosterCard.gridDelegateOf(context),
        itemCount: movies.length,
        itemBuilder: (context, index) {
          final movieAvail = movies[index];
          final movie = movieAvail.movie;

          final heroScope = '$key-$index';
          final card = cardSubtitle(
            movieAvail,
            now: _now,
            selectedCinemas: _selectedCinemas,
            day: _selectedDay,
            allDates: _allDates,
            lateOnly: _lateShowsOnly,
            timed: key == 'nowShowing',
          );
          return PosterCard(
            movie: movie,
            heroScope: heroScope,
            subtitle: card.cinemas,
            detail: card.times,
            semanticLabel: card.semanticsLabel(movie.title),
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
                    favoriteSource: movieAvail,
                  ),
                ),
              ).then((_) => _loadFavorites());
            },
          );
        },
      ),
    );
  }
}

/// What narrowed the films down, in the order the filters are switched on.
enum _Stage { cinema, date, late, search }

/// An empty tab: what produced no films and, when something the user set is
/// to blame, one tap to undo it.
class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.message,
    required this.icon,
    required this.onAction,
    this.actionLabel,
  });

  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 64, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.onSurface,
            ),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 16),
            FilledButton.tonal(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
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
          gridDelegate: PosterCard.gridDelegateOf(context),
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
