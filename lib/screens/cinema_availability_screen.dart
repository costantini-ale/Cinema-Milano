import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:add_2_calendar/add_2_calendar.dart';
import '../models/movie.dart';
import '../services/showtime_parser.dart';
import '../widgets/cinema_group_card.dart';
import '../widgets/movie_details_header.dart';

class CinemaAvailabilityScreen extends StatefulWidget {
  final MovieAvailability movieAvailability;

  /// Hero scope of the tapped grid tile; see `posterHeroTag`.
  final String heroScope;

  const CinemaAvailabilityScreen({
    super.key,
    required this.movieAvailability,
    this.heroScope = '',
  });

  @override
  State<CinemaAvailabilityScreen> createState() =>
      _CinemaAvailabilityScreenState();
}

class _CinemaAvailabilityScreenState extends State<CinemaAvailabilityScreen> {
  late MovieAvailability _movieAvailability;
  final Map<String, bool> _expandedCinemas = {};

  @override
  void initState() {
    super.initState();
    _movieAvailability = widget.movieAvailability;
  }

  void _showCalendarFailure(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Failed to add to calendar: $message'),
        backgroundColor: Colors.red,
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
            backgroundColor: Colors.green,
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
      launched = await launchUrl(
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
      appBar: AppBar(title: Text(_movieAvailability.movie.title)),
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
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Showtimes',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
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
                              )),
                      onToggle: () {
                        final current =
                            _expandedCinemas[cinemaName] ??
                            (cinemaNames.length == 1 ||
                                CinemaGroupCard.hasScreeningToday(
                                  groupedCinemas[cinemaName]!,
                                ));
                        setState(() {
                          _expandedCinemas[cinemaName] = !current;
                        });
                      },
                      onLaunchUrl: _launchUrl,
                      onAddToCalendar: _addToCalendar,
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
