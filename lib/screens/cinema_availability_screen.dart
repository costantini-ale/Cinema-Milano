import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:add_2_calendar/add_2_calendar.dart';
import '../models/movie.dart';
import '../services/favorites_service.dart';
import '../services/showtime_dates.dart';
import '../services/showtime_parser.dart';
import '../widgets/cinema_group_card.dart';
import '../widgets/date_screenings.dart';
import '../widgets/movie_details_header.dart';
import '../widgets/poster_card.dart';

class CinemaAvailabilityScreen extends StatefulWidget {
  final MovieAvailability movieAvailability;

  /// Hero scope of the tapped grid tile; see `posterHeroTag`.
  final String heroScope;

  /// Clock for "today" / "tomorrow" (injectable for tests).
  final DateTime? now;

  /// Opens a URL; returns false on failure. Defaults to an external launch.
  final Future<bool> Function(String url)? urlLauncher;

  const CinemaAvailabilityScreen({
    super.key,
    required this.movieAvailability,
    this.heroScope = '',
    this.now,
    this.urlLauncher,
  });

  @override
  State<CinemaAvailabilityScreen> createState() =>
      _CinemaAvailabilityScreenState();
}

/// ASCII `dd/MM/yyyy`, independent of the device locale's digits.
String _ddMMyyyy(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/'
    '${d.month.toString().padLeft(2, '0')}/'
    '${d.year.toString().padLeft(4, '0')}';

class _CinemaAvailabilityScreenState extends State<CinemaAvailabilityScreen> {
  late MovieAvailability _movieAvailability;
  final Map<String, bool> _expandedCinemas = {};
  bool _byCinema = false;
  DateTime? _selectedDay;
  final FavoritesService _favoritesService = FavoritesService();
  bool _isFavorite = false;

  DateTime get _now => widget.now ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    _movieAvailability = widget.movieAvailability;
    _loadFavorite();
  }

  Future<void> _loadFavorite() async {
    final fav = await _favoritesService.isFavorite(
      _movieAvailability.movie.title,
    );
    if (mounted) setState(() => _isFavorite = fav);
  }

  Future<void> _toggleFavorite() async {
    await _favoritesService.toggleFavorite(_movieAvailability);
    await _loadFavorite();
  }

  void _showCalendarFailure(String message) {
    if (!mounted) return;
    final scheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Failed to add to calendar: $message',
          style: TextStyle(color: scheme.onError),
        ),
        backgroundColor: scheme.error,
      ),
    );
  }

  Future<void> _addToCalendar(
    String cinemaName,
    String date,
    String time,
  ) async {
    final eventDateTime = parseShowtime(date, time, now: DateTime.now());
    if (eventDateTime == null) {
      _showCalendarFailure("couldn't read the showtime date or time");
      return;
    }

    try {
      // Create calendar event
      final Event event = Event(
        title: _movieAvailability.movie.title,
        description:
            'Movie at $cinemaName\n${_movieAvailability.movie.plot ?? ''}',
        location: cinemaName,
        startDate: eventDateTime,
        endDate: eventDateTime.add(
          const Duration(hours: 2),
        ), // Assume 2 hour duration
        allDay: false,
      );

      // Add to calendar
      await Add2Calendar.addEvent2Cal(event);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Added to calendar: ${_movieAvailability.movie.title}, '
              '${DateFormat('EEE d MMM, HH:mm').format(eventDateTime)}',
            ),
          ),
        );
      }
    } catch (e) {
      _showCalendarFailure('$e');
    }
  }

  Future<void> _launchUrl(String urlString) async {
    var launched = false;
    try {
      final launcher = widget.urlLauncher;
      launched = launcher != null
          ? await launcher(urlString)
          : await launchUrl(
              Uri.parse(urlString),
              mode: LaunchMode.externalApplication,
            );
    } catch (_) {}
    if (!launched && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Couldn't open the link.")));
    }
  }

  Map<String, List<CinemaAvailability>> _groupCinemasByName() {
    final Map<String, List<CinemaAvailability>> grouped = {};

    for (var cinema in _movieAvailability.cinemas) {
      // Create a unique key combining cinema name and version
      final key =
          '${cinema.cinemaName}${cinema.version != null ? ' - ${cinema.version}' : ''}';
      if (!grouped.containsKey(key)) {
        grouped[key] = [];
      }
      grouped[key]!.add(cinema);
    }

    return grouped;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_movieAvailability.movie.title),
        actions: [
          if (_movieAvailability.movie.letterboxdUrl case final url?)
            LetterboxdAction(onPressed: () => _launchUrl(url)),
          FavoriteHeart(isFavorite: _isFavorite, onTap: _toggleFavorite),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MovieDetailsHeader(
              movie: _movieAvailability.movie,
              onLaunchUrl: _launchUrl,
              heroScope: widget.heroScope,
            ),
            const Divider(),
            _buildShowtimesHeader(),
            if (_byCinema) _buildByCinema() else _buildByDate(),
          ],
        ),
      ),
    );
  }

  Widget _buildShowtimesHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 8,
        children: [
          Text(
            'Showtimes',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: false, label: Text('By date')),
              ButtonSegment(value: true, label: Text('By cinema')),
            ],
            selected: {_byCinema},
            onSelectionChanged: (v) => setState(() => _byCinema = v.first),
          ),
        ],
      ),
    );
  }

  Widget _buildByDate() {
    final now = _now;
    final days = showDays(_movieAvailability.cinemas, now);
    if (days.isEmpty) {
      return _buildEmptyState();
    }
    final selected = days.contains(_selectedDay) ? _selectedDay! : days.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DateSelector(
          days: days,
          selected: selected,
          now: now,
          onSelected: (d) => setState(() => _selectedDay = d),
        ),
        DayScreeningsList(
          screenings: screeningsOn(selected, _movieAvailability.cinemas, now),
          date: _ddMMyyyy(selected),
          onLaunchUrl: _launchUrl,
          onAddToCalendar: _addToCalendar,
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('No upcoming showtimes for this film.', style: muted),
          const SizedBox(height: 12),
          if (_isFavorite)
            Row(
              children: [
                Icon(
                  Icons.notifications_active,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "We'll notify you when showtimes appear.",
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                TextButton(
                  onPressed: _toggleFavorite,
                  child: const Text('Turn off'),
                ),
              ],
            )
          else
            OutlinedButton.icon(
              onPressed: _toggleFavorite,
              icon: const Icon(Icons.notifications_none),
              label: const Text('Alert me'),
            ),
        ],
      ),
    );
  }

  Widget _buildByCinema() {
    return Column(
      children: [
        // Cinemas and Showtimes (grouped by cinema)
        Builder(
          builder: (context) {
            final groupedCinemas = _groupCinemasByName();
            final cinemaNames = groupedCinemas.keys.toList();

            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: cinemaNames.length,
              itemBuilder: (context, index) {
                final cinemaName = cinemaNames[index];
                return CinemaGroupCard(
                  cinemaName: cinemaName,
                  availabilities: groupedCinemas[cinemaName]!,
                  expanded:
                      _expandedCinemas[cinemaName] ??
                      (cinemaNames.length == 1 ||
                          CinemaGroupCard.hasScreeningToday(
                            groupedCinemas[cinemaName]!,
                            now: _now,
                          )),
                  onToggle: () {
                    final current =
                        _expandedCinemas[cinemaName] ??
                        (cinemaNames.length == 1 ||
                            CinemaGroupCard.hasScreeningToday(
                              groupedCinemas[cinemaName]!,
                              now: _now,
                            ));
                    setState(() {
                      _expandedCinemas[cinemaName] = !current;
                    });
                  },
                  now: _now,
                  onLaunchUrl: _launchUrl,
                  onAddToCalendar: _addToCalendar,
                );
              },
            );
          },
        ),
      ],
    );
  }
}
