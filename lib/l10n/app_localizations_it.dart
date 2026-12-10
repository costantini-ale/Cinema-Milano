// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get appearance => 'Aspetto';

  @override
  String get settings => 'Impostazioni';

  @override
  String get themeSystem => 'Predefinito di sistema';

  @override
  String get themeLight => 'Tema chiaro';

  @override
  String get themeDark => 'Tema scuro';

  @override
  String get themeNeon => 'Tema Neon';

  @override
  String get language => 'Lingua';

  @override
  String get languageSystem => 'Predefinita di sistema';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageItalian => 'Italiano';

  @override
  String get updates => 'Aggiornamenti';

  @override
  String get checkForUpdates => 'Controlla aggiornamenti';

  @override
  String currentVersion(String version) {
    return 'Versione attuale: v$version';
  }

  @override
  String get checkOnLaunch => 'Controlla all\'avvio';

  @override
  String get checkOnLaunchHint =>
      'Mostra un avviso quando è disponibile una nuova versione';

  @override
  String get latestVersion => 'Hai già l\'ultima versione';

  @override
  String updateCheckFailed(String error) {
    return 'Impossibile controllare gli aggiornamenti: $error';
  }

  @override
  String updateAvailable(String version) {
    return 'Aggiornamento disponibile: v$version';
  }

  @override
  String downloadSize(String size) {
    return 'Dimensione download: $size MB';
  }

  @override
  String get whatsNew => 'Novità';

  @override
  String get noReleaseNotes => 'Nessuna nota di rilascio.';

  @override
  String get skipThisVersion => 'Salta questa versione';

  @override
  String get downloading => 'Download in corso…';

  @override
  String downloadingPercent(int percent) {
    return 'Download in corso… $percent%';
  }

  @override
  String downloadFailed(String error) {
    return 'Download non riuscito: $error';
  }

  @override
  String get installPermissionRequired =>
      'Consenti \"Installa app sconosciute\" per questa app, poi torna qui e tocca Installa.';

  @override
  String installerFailed(String error) {
    return 'Impossibile avviare l\'installazione: $error';
  }

  @override
  String get later => 'Più tardi';

  @override
  String get update => 'Aggiorna';

  @override
  String get close => 'Chiudi';

  @override
  String get install => 'Installa';

  @override
  String get retry => 'Riprova';

  @override
  String get favorites => 'Preferiti';

  @override
  String favoritesError(String error) {
    return 'Errore: $error';
  }

  @override
  String get noFavoritesYet => 'Ancora nessun preferito.';

  @override
  String get addToFavorites => 'Aggiungi ai preferiti';

  @override
  String get removeFromFavorites => 'Rimuovi dai preferiti';

  @override
  String get addedToFavorites => 'Aggiunto ai preferiti';

  @override
  String get removedFromFavorites => 'Rimosso dai preferiti';

  @override
  String get undo => 'Annulla';

  @override
  String get couldntSaveFavorite =>
      'Impossibile salvare il preferito. Riprova.';

  @override
  String get searchHint => 'Cerca film...';

  @override
  String get closeSearch => 'Chiudi ricerca';

  @override
  String get search => 'Cerca';

  @override
  String get refresh => 'Aggiorna';

  @override
  String get nowShowing => 'In sala';

  @override
  String get comingSoon => 'Prossimamente';

  @override
  String couldntRefreshTab(String tab) {
    return 'Impossibile aggiornare «$tab». Vengono mostrati i film dell\'ultimo aggiornamento.';
  }

  @override
  String couldntLoadTab(String tab) {
    return 'Impossibile caricare «$tab». Controlla la connessione e riprova.';
  }

  @override
  String get loadingFilms => 'Caricamento film';

  @override
  String get cinemas => 'Cinema';

  @override
  String get chooseCinemas => 'Scegli i cinema';

  @override
  String get clear => 'Azzera';

  @override
  String get cinemasApplyToBoth => 'Vale per In sala e Prossimamente';

  @override
  String get clearCinemaFilter => 'Rimuovi filtro cinema';

  @override
  String cinemaCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cinema',
      one: '$count cinema',
    );
    return '$_temp0';
  }

  @override
  String cinemaFilterChip(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cinema: $names',
      one: '$count cinema: $names',
    );
    return '$_temp0';
  }

  @override
  String get allDates => 'Tutte le date';

  @override
  String get today => 'Oggi';

  @override
  String get tomorrow => 'Domani';

  @override
  String emptyNoMatchSearch(String query) {
    return 'Nessun film corrisponde a “$query”';
  }

  @override
  String emptyNoUpcomingMatchSearch(String query) {
    return 'Nessun film in arrivo corrisponde a “$query”';
  }

  @override
  String emptyNothingShowingOn(String when, String cinemas) {
    return 'Niente in programma $when$cinemas';
  }

  @override
  String emptyNothingShowing(String cinemas) {
    return 'Niente in programma$cinemas';
  }

  @override
  String emptyNoUpcoming(String cinemas) {
    return 'Nessun film in arrivo$cinemas';
  }

  @override
  String get emptyNoFilmsNow => 'Nessun film in sala al momento';

  @override
  String get emptyNoUpcomingListed => 'Ancora nessun film in arrivo';

  @override
  String atCinemas(String names) {
    return ' a $names';
  }

  @override
  String onDate(String date) {
    return '$date';
  }

  @override
  String get clearSearch => 'Cancella ricerca';

  @override
  String get clearFilters => 'Azzera filtri';

  @override
  String get tonightAtAnteo => 'Questa sera all\'Anteo';

  @override
  String tonightNext(String time) {
    return 'Prossimo $time';
  }

  @override
  String tonightSemantics(String title, String times) {
    return '$title, questa sera all\'Anteo, $times';
  }

  @override
  String cardSemanticsAt(String cinemas) {
    return 'a $cinemas';
  }

  @override
  String cardSemanticsNext(String next) {
    return 'prossimo spettacolo $next';
  }

  @override
  String get directedBy => 'Regia di ';

  @override
  String get plotLess => 'meno';

  @override
  String get plotMore => 'altro';

  @override
  String get viewOnLetterboxd => 'Vedi su Letterboxd';

  @override
  String get showtimes => 'Orari';

  @override
  String get byDate => 'Per data';

  @override
  String get byCinema => 'Per cinema';

  @override
  String nextShow(String day, String time, String cinema) {
    return 'Prossimo: $day $time · $cinema';
  }

  @override
  String get noUpcomingShowtimes =>
      'Nessun orario in programma per questo film.';

  @override
  String get notifyWhenShowtimes =>
      'Ti avviseremo quando compariranno degli orari.';

  @override
  String get alertMe => 'Avvisami';

  @override
  String get noMoreShowtimesToday =>
      'Nessun altro orario oggi — tocca per vedere tutto';

  @override
  String get noBookingLink => 'Nessun link di prenotazione';

  @override
  String get book => 'Prenota';

  @override
  String get addToCalendar => 'Aggiungi al calendario';

  @override
  String chipNoBooking(String time) {
    return '$time, nessun link di prenotazione';
  }

  @override
  String chipBookable(String time) {
    return '$time, prenotabile';
  }

  @override
  String get chipHintOptions => 'Apre le opzioni';

  @override
  String get chipHintBook =>
      'Tocca due volte per prenotare. Tieni premuto per altre opzioni';

  @override
  String versionExplanation(String version) {
    return 'Versione: $version. Come viene proposta la proiezione, ad esempio in lingua originale o in 3D.';
  }

  @override
  String calendarFailed(String reason) {
    return 'Impossibile aggiungere al calendario: $reason';
  }

  @override
  String get calendarCantRead =>
      'impossibile leggere data o ora dello spettacolo';

  @override
  String get calendarNoApp =>
      'nessuna app calendario ha accettato l\'evento. Verifica che sia installata un\'app calendario.';

  @override
  String get calendarError =>
      'l\'app calendario ha segnalato un errore. Verifica che sia installata un\'app calendario e riprova.';

  @override
  String get calendarCantOpen =>
      'Impossibile aprire il calendario. Apri la tua app calendario per vedere l\'evento.';

  @override
  String calendarAdded(String title, String when) {
    return 'Aggiunto al calendario: $title, $when';
  }

  @override
  String get open => 'Apri';

  @override
  String get bookingPageFailed =>
      'Impossibile aprire la pagina di prenotazione. Controlla la connessione o che sia installato un browser.';

  @override
  String get notificationChannelName => 'Notifiche CineMilano';

  @override
  String get notificationChannelDescription =>
      'Notifiche per i nuovi orari dei film';

  @override
  String notificationTitle(String title) {
    return 'Nuovi orari per $title';
  }

  @override
  String notificationBody(String times) {
    return 'Nuovi orari trovati: $times';
  }
}
