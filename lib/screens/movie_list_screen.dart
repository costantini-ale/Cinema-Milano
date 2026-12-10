import 'package:flutter/material.dart';
import '../l10n/l10n.dart';
import '../models/movie.dart';
import '../services/api_service.dart';
import '../services/card_subtitle.dart';
import '../services/favorites_service.dart';
import '../services/favorites_store.dart';
import '../services/filter_preferences_store.dart';
import '../services/locale_service.dart';
import '../services/movie_source.dart';
import '../services/showtime_dates.dart';
import '../services/showtime_parser.dart';
import '../services/theme_service.dart';
import '../services/tonight_at_anteo.dart';
import '../widgets/film_frame.dart';
import '../widgets/marquee_band.dart';
import 'cinema_availability_screen.dart';
import 'favorites_screen.dart';
import 'settings_screen.dart';
import '../services/update_service.dart';
import '../widgets/film_strip_grid.dart';
import '../widgets/details_route.dart';
import '../widgets/poster_card.dart';
import '../widgets/update_dialog.dart';

class MovieListScreen extends StatefulWidget {
  final ThemeController themeController;

  /// The language choice shown in Settings; the picker is hidden without it.
  final LocaleController? localeController;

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
    this.localeController,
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
const double _tabBarHeight = 38;

/// Tabs stacked over a filter row. Scrolling shrinks the header from
/// `pinnedHeight + collapsibleHeight` down to `pinnedHeight`, clipping the tabs
/// away while the filter row stays put.
class _CollapsingTabsHeader extends SliverPersistentHeaderDelegate {
  const _CollapsingTabsHeader({
    required this.collapsibleHeight,
    required this.pinnedHeight,
    required this.color,
    required this.tabsColor,
    required this.tabs,
    required this.filters,
  });

  final double collapsibleHeight;
  final double pinnedHeight;
  final Color color;
  final Color tabsColor;
  final Widget tabs;
  final Widget? filters;

  @override
  double get minExtent => pinnedHeight;
  @override
  double get maxExtent => pinnedHeight + collapsibleHeight;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) {
    return ClipRect(
      child: OverflowBox(
        alignment: Alignment.bottomCenter,
        minHeight: maxExtent,
        maxHeight: maxExtent,
        child: Column(
          children: [
            ColoredBox(
              color: tabsColor,
              child: SizedBox(height: collapsibleHeight, child: tabs),
            ),
            if (filters != null)
              ColoredBox(
                color: color,
                child: SizedBox(height: pinnedHeight, child: filters),
              ),
          ],
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(_CollapsingTabsHeader old) => true;
}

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
                context.l10n.couldntRefreshTab(
                  isNowShowing
                      ? context.l10n.nowShowing
                      : context.l10n.comingSoon,
                ),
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
          SnackBar(content: Text(context.l10n.couldntSaveFavorite)),
        );
      return;
    }
    if (!mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            wasFavorite
                ? context.l10n.removedFromFavorites
                : context.l10n.addedToFavorites,
          ),
          action: wasFavorite
              ? SnackBarAction(
                  label: context.l10n.undo,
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

      // Date (Now Showing only): keep films with a showing
      // still to come, judged exactly as the card subtitle does.
      final cinemas = stages.contains(_Stage.cinema)
          ? _selectedCinemas
          : const <String>{};
      bool hasUpcoming(MovieAvailability movie) => upcomingShowings(
        movie,
        now: _now,
        selectedCinemas: cinemas,
        day: _selectedDay,
        allDates: _allDates,
      ).isNotEmpty;

      if (stages.contains(_Stage.date) && applyDateFilter) {
        filtered = filtered.where(hasUpcoming).toList();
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
    return isRelative ? label.toLowerCase() : context.l10n.onDate(label);
  }

  /// The empty-state copy for a tab, naming what produced no films.
  ({String message, IconData icon, bool clearsSearch, bool clearsFilters})
  _emptyState(int tab) {
    final nowShowing = tab == 0;
    final all =
        (nowShowing ? _nowShowingLoad.data : _comingSoonLoad.data) ?? const [];
    final cause = _emptyCause(all, nowShowing: nowShowing);
    final names = _selectedCinemas.toList()..sort();
    final l10n = context.l10n;
    final atCinemas = _selectedCinemas.isEmpty
        ? ''
        : l10n.atCinemas(names.join(', '));
    final query = _searchQuery.trim();

    switch (cause) {
      case _Stage.search:
        return (
          message: nowShowing
              ? l10n.emptyNoMatchSearch(query)
              : l10n.emptyNoUpcomingMatchSearch(query),
          icon: Icons.search_off,
          clearsSearch: true,
          clearsFilters: false,
        );
      case _Stage.date:
        return (
          message: l10n.emptyNothingShowingOn(_selectedDayPhrase, atCinemas),
          icon: Icons.event_busy_outlined,
          clearsSearch: false,
          clearsFilters: true,
        );
      case _Stage.cinema:
        return (
          message: nowShowing
              ? l10n.emptyNothingShowing(atCinemas)
              : l10n.emptyNoUpcoming(atCinemas),
          icon: Icons.theaters_outlined,
          clearsSearch: false,
          clearsFilters: true,
        );
      case null:
        return (
          message: nowShowing
              ? l10n.emptyNoFilmsNow
              : l10n.emptyNoUpcomingListed,
          icon: Icons.movie_filter_outlined,
          clearsSearch: false,
          clearsFilters: false,
        );
    }
  }

  /// Undoes the filters that can empty the tab: all dates, no cinema
  /// selection. Coming Soon only has the cinema filter, so it
  /// leaves the Now Showing date choices alone.
  void _clearFilters({required bool nowShowing}) {
    setState(() {
      _selectedCinemas.clear();
      if (nowShowing) {
        _allDates = true;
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
                          context.l10n.cinemas,
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                      TextButton(
                        onPressed: _selectedCinemas.isEmpty
                            ? null
                            : () => change(_selectedCinemas.clear),
                        child: Text(context.l10n.clear),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                  child: Text(
                    context.l10n.cinemasApplyToBoth,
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
        toolbarHeight: 44,
        title: _searchOpen
            ? TextField(
                controller: _searchController,
                autofocus: true,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: context.l10n.searchHint,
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
                  tooltip: context.l10n.closeSearch,
                  onPressed: _closeSearch,
                ),
              ]
            : [
                IconButton(
                  icon: const Icon(Icons.search),
                  tooltip: context.l10n.search,
                  onPressed: () => setState(() => _searchOpen = true),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  tooltip: context.l10n.refresh,
                  onPressed: _refreshMovies,
                ),
                IconButton(
                  icon: const Icon(Icons.favorite),
                  tooltip: context.l10n.favorites,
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
                  tooltip: context.l10n.settings,
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => SettingsScreen(
                          themeController: widget.themeController,
                          localeController: widget.localeController,
                        ),
                      ),
                    );
                  },
                ),
              ],
      ),
      // Tabs float: they collapse as soon as the grid scrolls up and return on
      // the first scroll down. The filter row pins under them (or under the
      // app bar when the tabs are away), so it is visible in every state.
      body: NestedScrollView(
        floatHeaderSlivers: true,
        headerSliverBuilder: (context, _) {
          final theme = Theme.of(context);
          final filterHeight = _preferencesLoaded
              ? MediaQuery.textScalerOf(context).scale(56)
              : 0.0;
          return [
            // One pinned + floating header: the filter row is the part that
            // always stays; the tabs above it collapse away on scroll.
            SliverPersistentHeader(
              pinned: true,
              floating: true,
              delegate: _CollapsingTabsHeader(
                collapsibleHeight: _tabBarHeight,
                pinnedHeight: filterHeight,
                color: theme.colorScheme.surface,
                tabsColor:
                    theme.appBarTheme.backgroundColor ??
                    theme.colorScheme.surface,
                tabs: TabBar(
                  controller: _tabController,
                  tabs: [
                    Tab(height: _tabBarHeight, text: context.l10n.nowShowing),
                    Tab(height: _tabBarHeight, text: context.l10n.comingSoon),
                  ],
                ),
                // Chips would show defaults until the saved choices arrive.
                filters: _preferencesLoaded ? _buildFilterRow() : null,
              ),
            ),
          ];
        },
        body: TabBarView(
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
          label: tab == 0 ? context.l10n.nowShowing : context.l10n.comingSoon,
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

  /// Single filter row: pinned Cinemas control, then the date selector (Now
  /// Showing only; inert on Coming Soon).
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

        // One pinned row: the Cinemas control stays at the left edge while the
        // active-cinema chip and the dates scroll beside it.
        final count = _selectedCinemas.length;
        final names = _selectedCinemas.toList()..sort();
        return Row(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 0, 4),
              child: ActionChip(
                avatar: Badge(
                  isLabelVisible: count > 0,
                  label: Text('$count'),
                  child: const Icon(Icons.theaters_outlined, size: 18),
                ),
                label: Text(context.l10n.cinemas),
                tooltip: context.l10n.chooseCinemas,
                onPressed: _knownCinemas.isEmpty ? null : _showCinemasSheet,
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  children: [
                    if (count > 0) ...[
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 220),
                        child: InputChip(
                          label: Text(
                            context.l10n.cinemaFilterChip(
                              count,
                              names.join(', '),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          deleteButtonTooltipMessage:
                              context.l10n.clearCinemaFilter,
                          onDeleted: () {
                            setState(_selectedCinemas.clear);
                            _savePreferences();
                          },
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    ChoiceChip(
                      label: Text(context.l10n.allDates),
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
                        onSelected: onNowShowing ? (_) => choose(day: d) : null,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// "Questa sera all'Anteo": tonight's shows from 21:30 at Anteo, above the
  /// grid on Now Showing. It follows the search and the cinema filter (a
  /// selection without Anteo hides it) but not the date: it is always tonight.
  List<TonightAtAnteo> get _tonight {
    if (_selectedCinemas.isNotEmpty &&
        !_selectedCinemas.contains(anteoCinemaName)) {
      return const [];
    }
    final films = _filterMovies(
      _nowShowingLoad.data ?? const [],
      stages: {_Stage.search},
    );
    return tonightAtAnteo(films, now: _now);
  }

  Widget _buildMovieGrid(List<MovieAvailability> movies, String key) {
    final tonight = key == 'nowShowing' ? _tonight : const <TonightAtAnteo>[];
    if (movies.isEmpty) {
      final tab = key == 'nowShowing' ? 0 : 1;
      final state = _emptyState(tab);
      return ListView(
        key: PageStorageKey(key),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          if (tonight.isNotEmpty) _buildTonightSection(tonight),
          if (tonight.isNotEmpty) _buildAllFilmsHeading(),
          _EmptyState(
            message: state.message,
            icon: state.icon,
            actionLabel: state.clearsSearch
                ? context.l10n.clearSearch
                : state.clearsFilters
                ? context.l10n.clearFilters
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
      child: CustomScrollView(
        key: PageStorageKey(key),
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (tonight.isNotEmpty)
            SliverToBoxAdapter(child: _buildTonightSection(tonight)),
          if (tonight.isNotEmpty)
            SliverToBoxAdapter(child: _buildAllFilmsHeading()),
          SliverPadding(
            padding: const EdgeInsets.only(top: 8.0),
            sliver: FilmStripSliver(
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
                  timed: key == 'nowShowing',
                );
                return PosterCard(
                  movie: movie,
                  heroScope: heroScope,
                  detail: card.times,
                  semanticLabel: card.semanticsLabel(movie.title, context.l10n),
                  topRight: movie.specialEvent != null
                      ? EventBadge(movie.specialEvent!)
                      : null,
                  topLeft: FavoriteHeart(
                    isFavorite: _favoriteMovieTitles.contains(movie.title),
                    onTap: () => _toggleFavorite(movieAvail),
                  ),
                  onTap: () => _openMovie(movieAvail, heroScope),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _openMovie(MovieAvailability movieAvail, String heroScope) {
    Navigator.push(
      context,
      detailsRoute(
        (context) => CinemaAvailabilityScreen(
          heroScope: heroScope,
          movieAvailability: movieAvail,
        ),
      ),
    ).then((_) => _loadFavorites());
  }

  /// A heading and a row of posters, each with its late times tonight.
  Widget _buildTonightSection(List<TonightAtAnteo> films) {
    final theme = Theme.of(context);
    const tileWidth = 132.0;
    final delegate =
        PosterCard.gridDelegateOf(context, subtitleLines: 1)
            as PosterGridDelegate;
    final tileHeight =
        tileWidth / PosterCard.posterAspectRatio + delegate.textBlockHeight;
    final lamp = MarqueeBand.lampColor(context);
    return MarqueeBand(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      context.l10n.tonightAtAnteo,
                      key: tonightHeaderKey,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.6,
                        color: lamp,
                      ),
                    ),
                  ),
                ),
                if (films.first.times.isNotEmpty)
                  Text(
                    context.l10n.tonightNext(films.first.times.first),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: FilmStock.inkMuted,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(
            height: tileHeight + 8,
            child: ListView.separated(
              key: tonightListKey,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
              itemCount: films.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final film = films[i];
                final movie = film.availability.movie;
                final heroScope = 'tonight-$i';
                return SizedBox(
                  width: tileWidth,
                  child: PosterCard(
                    movie: movie,
                    heroScope: heroScope,
                    detail: film.times.join(' · '),
                    detailColor: lamp,
                    semanticLabel: context.l10n.tonightSemantics(
                      movie.title,
                      film.times.join(', '),
                    ),
                    onTap: () => _openMovie(film.availability, heroScope),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Divider that sets the full grid apart from the tonight band above it.
  Widget _buildAllFilmsHeading() => const Divider(height: 1);
}

/// Keys for the "Questa sera all'Anteo" section, so tests can find it.
const tonightHeaderKey = ValueKey('tonight-header');
const tonightListKey = ValueKey('tonight-list');

/// What narrowed the films down, in the order the filters are switched on.
enum _Stage { cinema, date, search }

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
      label: context.l10n.loadingFilms,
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
              context.l10n.couldntLoadTab(label),
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: scheme.onSurface),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: Text(context.l10n.retry)),
          ],
        ),
      ),
    );
  }
}
