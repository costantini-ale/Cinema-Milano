import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart';
import 'l10n/app_localizations.dart';
import 'screens/movie_list_screen.dart';
import 'services/locale_service.dart';
import 'services/theme_service.dart';
import 'theme/app_theme.dart';

import 'package:workmanager/workmanager.dart';
import 'services/background_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Dates follow the app language (e.g. "sab 14 mar" in Italian). Load every
  // shipped language's date symbols so switching in Settings is instant.
  for (final l in AppLocalizations.supportedLocales) {
    await applyIntlLocale(l);
  }
  await applyIntlLocale(await LocaleController.effectiveLocale());
  Workmanager().initialize(callbackDispatcher);
  Workmanager().registerPeriodicTask(
    "check_schedules_task",
    taskName,
    frequency: const Duration(hours: 2),
    constraints: Constraints(networkType: NetworkType.connected),
  );
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final ThemeController _themeController = ThemeController();
  final LocaleController _localeController = LocaleController();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_themeController, _localeController]),
      builder: (context, child) {
        return MaterialApp(
          title: 'CineMilano',
          locale: _localeController.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          // Keep Intl (dates, pure helpers) on the language in use, including
          // when it follows the device.
          builder: (context, child) {
            Intl.defaultLocale = Localizations.localeOf(context).languageCode;
            return child!;
          },
          theme: AppThemes.light(),
          darkTheme: _themeController.appTheme == AppTheme.neon
              ? AppThemes.neon()
              : AppThemes.dark(),
          themeMode: _themeController.themeMode,
          home: MovieListScreen(
            themeController: _themeController,
            localeController: _localeController,
          ),
        );
      },
    );
  }
}
