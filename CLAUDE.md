# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
flutter pub get                  # Install dependencies
flutter analyze                  # Lint / static analysis
flutter test                     # Run tests
flutter run                      # Debug run (prompts for device)
flutter build apk                # Build Android APK
```

### API URL configuration

The backend URL defaults to `https://home.alecostantini.dev`. Override via Dart environment variable for local dev:

```bash
# Emulator (Android AVD)
flutter run --dart-define=API_URL=http://10.0.2.2:8001

# Physical device on local network
flutter run --dart-define=API_URL=http://192.168.1.X:8001
```

## Architecture

Flutter app for browsing Milan cinema showtimes, backed by a custom scraper API at `home.alecostantini.dev`.

### Layer overview

```
lib/
├── main.dart                        # Entry point; theme wiring + Workmanager init
├── models/movie.dart                # All data models (Movie, ShowTime, CinemaAvailability, MovieAvailability)
├── services/
│   ├── api_service.dart             # HTTP client — all network calls
│   ├── movie_source.dart            # MovieSource interface (ApiService implements it; fakes in tests)
│   ├── card_subtitle.dart           # Poster card subtitle + upcomingShowings(), the one predicate behind both grid filtering and subtitle
│   ├── favorites_store.dart         # FavoritesStore interface (FavoritesService implements it)
│   ├── filter_preferences_store.dart # Cinema/date/All-dates filter choices, persisted via SharedPreferences
│   ├── theme_service.dart           # ChangeNotifier theme state (persisted via SharedPreferences)
│   ├── favorites_service.dart       # Favorites list (SharedPreferences, JSON)
│   ├── background_service.dart      # Workmanager task: checks favorites for new showtimes every 2h
│   └── update_service.dart          # In-app updates: GitHub latest release → download APK → system installer
├── widgets/update_dialog.dart       # "Update available" dialog (changelog, progress, install)
└── screens/
    ├── movie_list_screen.dart        # Main screen: tabbed Current / Coming Soon grid
    ├── cinema_availability_screen.dart  # Movie detail + showtime list per cinema/date
    ├── favorites_screen.dart         # 2-column grid of saved favorites
    └── settings_screen.dart          # Theme picker + Updates section
```

### Data flow

`ApiService` fetches `MovieAvailability` objects from the REST backend. The main screen keeps a per-tab load state (`_TabLoad`: data, error, loading) so one tab can fail or refresh without affecting the other, and holds the grid behind a skeleton until the saved filters load; `FavoritesService` persists a subset to SharedPreferences. Filter choices (cinemas, date, All dates) persist via `FilterPreferencesStore`. Now Showing opens with a "Questa sera all'Anteo" row (`services/tonight_at_anteo.dart`): today's not-yet-started shows from `lateShowStartMinutes` (`models/movie.dart`) at Anteo Palazzo del Cinema. `BackgroundService` re-fetches favorite movies in a Workmanager isolate, diffs showtimes, and fires local notifications for anything new.

### State management

No external state management library. UI state lives in `StatefulWidget`+`setState`. Theme is a `ChangeNotifier` consumed via `ListenableBuilder`. Background work uses Workmanager's callback dispatcher (top-level function required by the plugin).

### Localization

English and Italian via `flutter gen-l10n` (`l10n.yaml`, `lib/l10n/app_en.arb` is the template, `app_it.arb` the translation; generated Dart is checked in). Widgets use `context.l10n`; code without a BuildContext (card subtitle, `dayLabel`, background notifications) uses `currentL10n()`, which follows `Intl.defaultLocale`. `LocaleController` (`services/locale_service.dart`) persists the Settings choice (System / English / Italiano) and `main.dart` keeps `Intl.defaultLocale` in sync. Multi-placeholder ARB messages need explicit `@key` placeholder metadata or gen-l10n sorts the arguments alphabetically. Add every string to both ARB files (a test checks key parity).

### Themes

Four themes defined in `main.dart`: System Default, Light, Dark, and **Neon** (pink/cyan/yellow Material3 palette). Selected theme is persisted by `ThemeController` and applied at the root `MaterialApp`.

### API endpoints

| Endpoint | Returns |
|---|---|
| `GET /movies` | All `MovieAvailability` |
| `GET /movies/current` | Currently showing |
| `GET /movies/comingsoon` | Coming soon |
| `GET /movies/details` | Full detail for a single movie |

### Android notes

- Gradle 9 / AGP 9 need **JDK 17 or newer**. If your default JDK is older, run `flutter config --jdk-dir <path-to-jdk-17>`.
- `proguard-rules.pro` is picked up automatically by the Flutter Gradle plugin for release builds; don't list it in `build.gradle.kts`.
- `minSdkVersion 24` (Flutter's minimum since it dropped API 21–23), core library desugaring enabled (needed for `java.time` APIs used by date formatting)
- Permissions: `INTERNET`, `RECEIVE_BOOT_COMPLETED`, `SCHEDULE_EXACT_ALARM`, `REQUEST_INSTALL_PACKAGES`
- Calendar integration via `add_2_calendar`; tapping a showtime chip books it, long-press opens a sheet with Book / Add to calendar, and a chip with no booking link opens that sheet on tap. The calendar snackbar's "Open" action (Android only) opens the calendar at the event time

### Releases and in-app updates

The app updates itself from the latest GitHub release of `costantini-ale/Cinema-Milano` (first `.apk` asset). `MainActivity.kt` exposes the `cinema_milano/updater` channel that opens the system installer via a `FileProvider` (`res/xml/update_file_paths.xml`). For an update to install:

- The tag must match the `version:` name in `pubspec.yaml` (`v0.0.4` ↔ `version: 0.0.4+4`), and the build number (versionCode) must go up every release.
- Every release APK must be signed with the same key as the installed app. Release builds currently use the debug keystore of the maintainer's machine, so APKs built elsewhere (or in CI) cannot update existing installs.

## Agent skills

### Issue tracker

Issues are tracked in GitHub Issues on `costantini-ale/Cinema-Milano` via the `gh` CLI. See `docs/agents/issue-tracker.md`.

### Triage labels

Default five-role vocabulary (needs-triage, needs-info, ready-for-agent, ready-for-human, wontfix). See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: one `GLOSSARY.md` and `docs/adr/` at the repo root. See `docs/agents/domain.md`.

### Design work

Any UI change (widgets, screens, themes) must go through the `impeccable` skill: invoke it with the Skill tool and complete its context and craft-floor steps before editing UI code. Follow PRODUCT.md and DESIGN.md. If an issue lists Impeccable commands under "Design guidance", invoke each one; do not implement the design from the ticket text alone. Finish UI work with `/impeccable polish`.
