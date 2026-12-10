import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'screens/movie_list_screen.dart';
import 'services/theme_service.dart';
import 'theme/app_theme.dart';

import 'package:workmanager/workmanager.dart';
import 'services/background_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Dates follow the device locale (e.g. "sab 14 mar" on an Italian phone).
  final locale = PlatformDispatcher.instance.locale.toString();
  try {
    await initializeDateFormatting(locale);
    Intl.defaultLocale = locale;
  } catch (_) {
    await initializeDateFormatting('en');
    Intl.defaultLocale = 'en';
  }
  Workmanager().initialize(
    callbackDispatcher,
    isInDebugMode: true, // Set to false in production
  );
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

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _themeController,
      builder: (context, child) {
        return MaterialApp(
          title: 'CineMilano',
          theme: AppThemes.light(),
          darkTheme: _themeController.appTheme == AppTheme.neon
              ? AppThemes.neon()
              : AppThemes.dark(),
          themeMode: _themeController.themeMode,
          home: MovieListScreen(themeController: _themeController),
        );
      },
    );
  }
}
