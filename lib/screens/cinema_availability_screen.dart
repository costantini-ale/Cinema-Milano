import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:add_2_calendar/add_2_calendar.dart';
import '../models/movie.dart';
import '../services/showtime_parser.dart';
import '../widgets/cinema_group_card.dart';
import '../widgets/movie_details_header.dart';

class CinemaAvailabilityScreen extends StatefulWidget {
  final MovieAvailability movieAvailability;

  const CinemaAvailabilityScreen({super.key, required this.movieAvailability});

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
      _showCalendarFailure('could not read the showtime date or time');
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
              'Added to calendar: ${_movieAvailability.movie.title} at $time',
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
    final Uri url = Uri.parse(urlString);
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      throw Exception('Could not launch $url');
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
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 14,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Long-press a showtime to add to calendar',
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                    ],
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
