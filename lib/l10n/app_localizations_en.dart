// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appearance => 'Appearance';

  @override
  String get settings => 'Settings';

  @override
  String get themeSystem => 'System Default';

  @override
  String get themeLight => 'Light Theme';

  @override
  String get themeDark => 'Dark Theme';

  @override
  String get themeNeon => 'Neon Theme';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'System Default';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageItalian => 'Italiano';

  @override
  String get updates => 'Updates';

  @override
  String get checkForUpdates => 'Check for updates';

  @override
  String currentVersion(String version) {
    return 'Current version: v$version';
  }

  @override
  String get checkOnLaunch => 'Check on launch';

  @override
  String get checkOnLaunchHint => 'Show a prompt when a new version is out';

  @override
  String get latestVersion => 'You\'re on the latest version';

  @override
  String updateCheckFailed(String error) {
    return 'Could not check for updates: $error';
  }

  @override
  String updateAvailable(String version) {
    return 'Update available: v$version';
  }

  @override
  String downloadSize(String size) {
    return 'Download size: $size MB';
  }

  @override
  String get whatsNew => 'What\'s new';

  @override
  String get noReleaseNotes => 'No release notes.';

  @override
  String get skipThisVersion => 'Skip this version';

  @override
  String get downloading => 'Downloading…';

  @override
  String downloadingPercent(int percent) {
    return 'Downloading… $percent%';
  }

  @override
  String downloadFailed(String error) {
    return 'Download failed: $error';
  }

  @override
  String get installPermissionRequired =>
      'Allow \"Install unknown apps\" for this app, then come back and tap Install.';

  @override
  String installerFailed(String error) {
    return 'Could not start the installer: $error';
  }

  @override
  String get later => 'Later';

  @override
  String get update => 'Update';

  @override
  String get close => 'Close';

  @override
  String get install => 'Install';

  @override
  String get retry => 'Retry';

  @override
  String get favorites => 'Favorites';

  @override
  String favoritesError(String error) {
    return 'Error: $error';
  }

  @override
  String get noFavoritesYet => 'No favorites yet.';

  @override
  String get addToFavorites => 'Add to favorites';

  @override
  String get removeFromFavorites => 'Remove from favorites';

  @override
  String get addedToFavorites => 'Added to favorites';

  @override
  String get removedFromFavorites => 'Removed from favorites';

  @override
  String get undo => 'Undo';

  @override
  String get couldntSaveFavorite => 'Couldn\'t save favorite. Try again.';

  @override
  String get searchHint => 'Search movies...';

  @override
  String get closeSearch => 'Close search';

  @override
  String get search => 'Search';

  @override
  String get refresh => 'Refresh';

  @override
  String get nowShowing => 'Now Showing';

  @override
  String get comingSoon => 'Coming Soon';

  @override
  String couldntRefreshTab(String tab) {
    return 'Couldn\'t refresh $tab. Showing the films from your last update.';
  }

  @override
  String couldntLoadTab(String tab) {
    return 'Couldn\'t load $tab. Check your connection and try again.';
  }

  @override
  String get loadingFilms => 'Loading films';

  @override
  String get cinemas => 'Cinemas';

  @override
  String get chooseCinemas => 'Choose cinemas';

  @override
  String get clear => 'Clear';

  @override
  String get cinemasApplyToBoth => 'Applies to Now Showing and Coming Soon';

  @override
  String get clearCinemaFilter => 'Clear cinema filter';

  @override
  String cinemaCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cinemas',
      one: '$count cinema',
    );
    return '$_temp0';
  }

  @override
  String cinemaFilterChip(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cinemas: $names',
      one: '$count cinema: $names',
    );
    return '$_temp0';
  }

  @override
  String get allDates => 'All dates';

  @override
  String get today => 'Today';

  @override
  String get tomorrow => 'Tomorrow';

  @override
  String emptyNoMatchSearch(String query) {
    return 'No films match “$query”';
  }

  @override
  String emptyNoUpcomingMatchSearch(String query) {
    return 'No upcoming films match “$query”';
  }

  @override
  String emptyNothingShowingOn(String when, String cinemas) {
    return 'Nothing showing $when$cinemas';
  }

  @override
  String emptyNothingShowing(String cinemas) {
    return 'Nothing showing$cinemas';
  }

  @override
  String emptyNoUpcoming(String cinemas) {
    return 'No upcoming films$cinemas';
  }

  @override
  String get emptyNoFilmsNow => 'No films showing right now';

  @override
  String get emptyNoUpcomingListed => 'No upcoming films listed yet';

  @override
  String atCinemas(String names) {
    return ' at $names';
  }

  @override
  String onDate(String date) {
    return 'on $date';
  }

  @override
  String get clearSearch => 'Clear Search';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String get tonightAtAnteo => 'Tonight at Anteo';

  @override
  String tonightNext(String time) {
    return 'Next $time';
  }

  @override
  String tonightSemantics(String title, String times) {
    return '$title, tonight at Anteo, $times';
  }

  @override
  String cardSemanticsAt(String cinemas) {
    return 'at $cinemas';
  }

  @override
  String cardSemanticsNext(String next) {
    return 'next showtime $next';
  }

  @override
  String get directedBy => 'Directed by ';

  @override
  String get plotLess => 'less';

  @override
  String get plotMore => 'more';

  @override
  String get viewOnLetterboxd => 'View on Letterboxd';

  @override
  String get showtimes => 'Showtimes';

  @override
  String get byDate => 'By date';

  @override
  String get byCinema => 'By cinema';

  @override
  String nextShow(String day, String time, String cinema) {
    return 'Next: $day $time · $cinema';
  }

  @override
  String get noUpcomingShowtimes => 'No upcoming showtimes for this film.';

  @override
  String get notifyWhenShowtimes => 'We\'ll notify you when showtimes appear.';

  @override
  String get alertMe => 'Alert me';

  @override
  String get noMoreShowtimesToday => 'No more showtimes today — tap to see all';

  @override
  String get noBookingLink => 'No booking link';

  @override
  String get book => 'Book';

  @override
  String get addToCalendar => 'Add to calendar';

  @override
  String chipNoBooking(String time) {
    return '$time, no booking link';
  }

  @override
  String chipBookable(String time) {
    return '$time, bookable';
  }

  @override
  String get chipHintOptions => 'Opens options';

  @override
  String get chipHintBook => 'Double tap to book. Long press for more options';

  @override
  String versionExplanation(String version) {
    return 'Version: $version. How this screening is presented, for example in original language or in 3D.';
  }

  @override
  String calendarFailed(String reason) {
    return 'Failed to add to calendar: $reason';
  }

  @override
  String get calendarCantRead => 'couldn\'t read the showtime date or time';

  @override
  String get calendarNoApp =>
      'no calendar app accepted the event. Check that a calendar app is installed.';

  @override
  String get calendarError =>
      'the calendar app reported an error. Check that a calendar app is installed and try again.';

  @override
  String get calendarCantOpen =>
      'Couldn\'t open the calendar. Open your calendar app to see the event.';

  @override
  String calendarAdded(String title, String when) {
    return 'Added to calendar: $title, $when';
  }

  @override
  String get open => 'Open';

  @override
  String get bookingPageFailed =>
      'Couldn\'t open the booking page. Check your connection or that a browser is installed.';

  @override
  String get notificationChannelName => 'CineMilano Notifications';

  @override
  String get notificationChannelDescription =>
      'Notifications for new movie showtimes';

  @override
  String notificationTitle(String title) {
    return 'New Showtimes for $title';
  }

  @override
  String notificationBody(String times) {
    return 'Found new times: $times';
  }
}
