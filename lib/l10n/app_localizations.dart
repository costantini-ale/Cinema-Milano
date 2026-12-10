import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_it.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('it'),
  ];

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System Default'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light Theme'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark Theme'**
  String get themeDark;

  /// No description provided for @themeNeon.
  ///
  /// In en, this message translates to:
  /// **'Neon Theme'**
  String get themeNeon;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System Default'**
  String get languageSystem;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageItalian.
  ///
  /// In en, this message translates to:
  /// **'Italiano'**
  String get languageItalian;

  /// No description provided for @updates.
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get updates;

  /// No description provided for @checkForUpdates.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get checkForUpdates;

  /// No description provided for @currentVersion.
  ///
  /// In en, this message translates to:
  /// **'Current version: v{version}'**
  String currentVersion(String version);

  /// No description provided for @checkOnLaunch.
  ///
  /// In en, this message translates to:
  /// **'Check on launch'**
  String get checkOnLaunch;

  /// No description provided for @checkOnLaunchHint.
  ///
  /// In en, this message translates to:
  /// **'Show a prompt when a new version is out'**
  String get checkOnLaunchHint;

  /// No description provided for @latestVersion.
  ///
  /// In en, this message translates to:
  /// **'You\'re on the latest version'**
  String get latestVersion;

  /// No description provided for @updateCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not check for updates: {error}'**
  String updateCheckFailed(String error);

  /// No description provided for @updateAvailable.
  ///
  /// In en, this message translates to:
  /// **'Update available: v{version}'**
  String updateAvailable(String version);

  /// No description provided for @downloadSize.
  ///
  /// In en, this message translates to:
  /// **'Download size: {size} MB'**
  String downloadSize(String size);

  /// No description provided for @whatsNew.
  ///
  /// In en, this message translates to:
  /// **'What\'s new'**
  String get whatsNew;

  /// No description provided for @noReleaseNotes.
  ///
  /// In en, this message translates to:
  /// **'No release notes.'**
  String get noReleaseNotes;

  /// No description provided for @skipThisVersion.
  ///
  /// In en, this message translates to:
  /// **'Skip this version'**
  String get skipThisVersion;

  /// No description provided for @downloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading…'**
  String get downloading;

  /// No description provided for @downloadingPercent.
  ///
  /// In en, this message translates to:
  /// **'Downloading… {percent}%'**
  String downloadingPercent(int percent);

  /// No description provided for @downloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Download failed: {error}'**
  String downloadFailed(String error);

  /// No description provided for @installPermissionRequired.
  ///
  /// In en, this message translates to:
  /// **'Allow \"Install unknown apps\" for this app, then come back and tap Install.'**
  String get installPermissionRequired;

  /// No description provided for @installerFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not start the installer: {error}'**
  String installerFailed(String error);

  /// No description provided for @later.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get later;

  /// No description provided for @update.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get update;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @install.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get install;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @favorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favorites;

  /// No description provided for @favoritesError.
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String favoritesError(String error);

  /// No description provided for @noFavoritesYet.
  ///
  /// In en, this message translates to:
  /// **'No favorites yet.'**
  String get noFavoritesYet;

  /// No description provided for @addToFavorites.
  ///
  /// In en, this message translates to:
  /// **'Add to favorites'**
  String get addToFavorites;

  /// No description provided for @removeFromFavorites.
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get removeFromFavorites;

  /// No description provided for @addedToFavorites.
  ///
  /// In en, this message translates to:
  /// **'Added to favorites'**
  String get addedToFavorites;

  /// No description provided for @removedFromFavorites.
  ///
  /// In en, this message translates to:
  /// **'Removed from favorites'**
  String get removedFromFavorites;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @couldntSaveFavorite.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save favorite. Try again.'**
  String get couldntSaveFavorite;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search movies...'**
  String get searchHint;

  /// No description provided for @closeSearch.
  ///
  /// In en, this message translates to:
  /// **'Close search'**
  String get closeSearch;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @nowShowing.
  ///
  /// In en, this message translates to:
  /// **'Now Showing'**
  String get nowShowing;

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming Soon'**
  String get comingSoon;

  /// No description provided for @couldntRefreshTab.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t refresh {tab}. Showing the films from your last update.'**
  String couldntRefreshTab(String tab);

  /// No description provided for @couldntLoadTab.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load {tab}. Check your connection and try again.'**
  String couldntLoadTab(String tab);

  /// No description provided for @loadingFilms.
  ///
  /// In en, this message translates to:
  /// **'Loading films'**
  String get loadingFilms;

  /// No description provided for @cinemas.
  ///
  /// In en, this message translates to:
  /// **'Cinemas'**
  String get cinemas;

  /// No description provided for @chooseCinemas.
  ///
  /// In en, this message translates to:
  /// **'Choose cinemas'**
  String get chooseCinemas;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @cinemasApplyToBoth.
  ///
  /// In en, this message translates to:
  /// **'Applies to Now Showing and Coming Soon'**
  String get cinemasApplyToBoth;

  /// No description provided for @clearCinemaFilter.
  ///
  /// In en, this message translates to:
  /// **'Clear cinema filter'**
  String get clearCinemaFilter;

  /// No description provided for @cinemaCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} cinema} other{{count} cinemas}}'**
  String cinemaCount(int count);

  /// No description provided for @cinemaFilterChip.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} cinema: {names}} other{{count} cinemas: {names}}}'**
  String cinemaFilterChip(int count, String names);

  /// No description provided for @allDates.
  ///
  /// In en, this message translates to:
  /// **'All dates'**
  String get allDates;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tomorrow;

  /// No description provided for @emptyNoMatchSearch.
  ///
  /// In en, this message translates to:
  /// **'No films match “{query}”'**
  String emptyNoMatchSearch(String query);

  /// No description provided for @emptyNoUpcomingMatchSearch.
  ///
  /// In en, this message translates to:
  /// **'No upcoming films match “{query}”'**
  String emptyNoUpcomingMatchSearch(String query);

  /// No description provided for @emptyNothingShowingOn.
  ///
  /// In en, this message translates to:
  /// **'Nothing showing {when}{cinemas}'**
  String emptyNothingShowingOn(String when, String cinemas);

  /// No description provided for @emptyNothingShowing.
  ///
  /// In en, this message translates to:
  /// **'Nothing showing{cinemas}'**
  String emptyNothingShowing(String cinemas);

  /// No description provided for @emptyNoUpcoming.
  ///
  /// In en, this message translates to:
  /// **'No upcoming films{cinemas}'**
  String emptyNoUpcoming(String cinemas);

  /// No description provided for @emptyNoFilmsNow.
  ///
  /// In en, this message translates to:
  /// **'No films showing right now'**
  String get emptyNoFilmsNow;

  /// No description provided for @emptyNoUpcomingListed.
  ///
  /// In en, this message translates to:
  /// **'No upcoming films listed yet'**
  String get emptyNoUpcomingListed;

  /// No description provided for @atCinemas.
  ///
  /// In en, this message translates to:
  /// **' at {names}'**
  String atCinemas(String names);

  /// No description provided for @onDate.
  ///
  /// In en, this message translates to:
  /// **'on {date}'**
  String onDate(String date);

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear Search'**
  String get clearSearch;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;

  /// No description provided for @tonightAtAnteo.
  ///
  /// In en, this message translates to:
  /// **'Tonight at Anteo'**
  String get tonightAtAnteo;

  /// No description provided for @tonightNext.
  ///
  /// In en, this message translates to:
  /// **'Next {time}'**
  String tonightNext(String time);

  /// No description provided for @tonightSemantics.
  ///
  /// In en, this message translates to:
  /// **'{title}, tonight at Anteo, {times}'**
  String tonightSemantics(String title, String times);

  /// No description provided for @cardSemanticsAt.
  ///
  /// In en, this message translates to:
  /// **'at {cinemas}'**
  String cardSemanticsAt(String cinemas);

  /// No description provided for @cardSemanticsNext.
  ///
  /// In en, this message translates to:
  /// **'next showtime {next}'**
  String cardSemanticsNext(String next);

  /// No description provided for @directedBy.
  ///
  /// In en, this message translates to:
  /// **'Directed by '**
  String get directedBy;

  /// No description provided for @plotLess.
  ///
  /// In en, this message translates to:
  /// **'less'**
  String get plotLess;

  /// No description provided for @plotMore.
  ///
  /// In en, this message translates to:
  /// **'more'**
  String get plotMore;

  /// No description provided for @viewOnLetterboxd.
  ///
  /// In en, this message translates to:
  /// **'View on Letterboxd'**
  String get viewOnLetterboxd;

  /// No description provided for @showtimes.
  ///
  /// In en, this message translates to:
  /// **'Showtimes'**
  String get showtimes;

  /// No description provided for @byDate.
  ///
  /// In en, this message translates to:
  /// **'By date'**
  String get byDate;

  /// No description provided for @byCinema.
  ///
  /// In en, this message translates to:
  /// **'By cinema'**
  String get byCinema;

  /// No description provided for @nextShow.
  ///
  /// In en, this message translates to:
  /// **'Next: {day} {time} · {cinema}'**
  String nextShow(String day, String time, String cinema);

  /// No description provided for @noUpcomingShowtimes.
  ///
  /// In en, this message translates to:
  /// **'No upcoming showtimes for this film.'**
  String get noUpcomingShowtimes;

  /// No description provided for @notifyWhenShowtimes.
  ///
  /// In en, this message translates to:
  /// **'We\'ll notify you when showtimes appear.'**
  String get notifyWhenShowtimes;

  /// No description provided for @alertMe.
  ///
  /// In en, this message translates to:
  /// **'Alert me'**
  String get alertMe;

  /// No description provided for @noMoreShowtimesToday.
  ///
  /// In en, this message translates to:
  /// **'No more showtimes today — tap to see all'**
  String get noMoreShowtimesToday;

  /// No description provided for @noBookingLink.
  ///
  /// In en, this message translates to:
  /// **'No booking link'**
  String get noBookingLink;

  /// No description provided for @book.
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get book;

  /// No description provided for @addToCalendar.
  ///
  /// In en, this message translates to:
  /// **'Add to calendar'**
  String get addToCalendar;

  /// No description provided for @chipNoBooking.
  ///
  /// In en, this message translates to:
  /// **'{time}, no booking link'**
  String chipNoBooking(String time);

  /// No description provided for @chipBookable.
  ///
  /// In en, this message translates to:
  /// **'{time}, bookable'**
  String chipBookable(String time);

  /// No description provided for @chipHintOptions.
  ///
  /// In en, this message translates to:
  /// **'Opens options'**
  String get chipHintOptions;

  /// No description provided for @chipHintBook.
  ///
  /// In en, this message translates to:
  /// **'Double tap to book. Long press for more options'**
  String get chipHintBook;

  /// No description provided for @versionExplanation.
  ///
  /// In en, this message translates to:
  /// **'Version: {version}. How this screening is presented, for example in original language or in 3D.'**
  String versionExplanation(String version);

  /// No description provided for @calendarFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to add to calendar: {reason}'**
  String calendarFailed(String reason);

  /// No description provided for @calendarCantRead.
  ///
  /// In en, this message translates to:
  /// **'couldn\'t read the showtime date or time'**
  String get calendarCantRead;

  /// No description provided for @calendarNoApp.
  ///
  /// In en, this message translates to:
  /// **'no calendar app accepted the event. Check that a calendar app is installed.'**
  String get calendarNoApp;

  /// No description provided for @calendarError.
  ///
  /// In en, this message translates to:
  /// **'the calendar app reported an error. Check that a calendar app is installed and try again.'**
  String get calendarError;

  /// No description provided for @calendarCantOpen.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the calendar. Open your calendar app to see the event.'**
  String get calendarCantOpen;

  /// No description provided for @calendarAdded.
  ///
  /// In en, this message translates to:
  /// **'Added to calendar: {title}, {when}'**
  String calendarAdded(String title, String when);

  /// No description provided for @open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// No description provided for @bookingPageFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the booking page. Check your connection or that a browser is installed.'**
  String get bookingPageFailed;

  /// No description provided for @notificationChannelName.
  ///
  /// In en, this message translates to:
  /// **'CineMilano Notifications'**
  String get notificationChannelName;

  /// No description provided for @notificationChannelDescription.
  ///
  /// In en, this message translates to:
  /// **'Notifications for new movie showtimes'**
  String get notificationChannelDescription;

  /// No description provided for @notificationTitle.
  ///
  /// In en, this message translates to:
  /// **'New Showtimes for {title}'**
  String notificationTitle(String title);

  /// No description provided for @notificationBody.
  ///
  /// In en, this message translates to:
  /// **'Found new times: {times}'**
  String notificationBody(String times);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'it'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'it':
      return AppLocalizationsIt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
