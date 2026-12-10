import 'package:flutter/material.dart';
import '../l10n/l10n.dart';
import '../services/locale_service.dart';
import '../services/theme_service.dart';
import '../services/update_service.dart';
import '../widgets/update_dialog.dart';

class SettingsScreen extends StatelessWidget {
  final ThemeController themeController;

  /// The language choice; without it the Language section is hidden.
  final LocaleController? localeController;

  const SettingsScreen({
    super.key,
    required this.themeController,
    this.localeController,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.settings)),
      body: ListView(
        children: [
          ListenableBuilder(
            listenable: themeController,
            builder: (context, child) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text(
                      context.l10n.appearance,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  RadioListTile<AppTheme>(
                    title: Text(context.l10n.themeSystem),
                    value: AppTheme.system,
                    groupValue: themeController.appTheme,
                    onChanged: (AppTheme? value) {
                      if (value != null) {
                        themeController.setTheme(value);
                      }
                    },
                  ),
                  RadioListTile<AppTheme>(
                    title: Text(context.l10n.themeLight),
                    value: AppTheme.light,
                    groupValue: themeController.appTheme,
                    onChanged: (AppTheme? value) {
                      if (value != null) {
                        themeController.setTheme(value);
                      }
                    },
                  ),
                  RadioListTile<AppTheme>(
                    title: Text(context.l10n.themeDark),
                    value: AppTheme.dark,
                    groupValue: themeController.appTheme,
                    onChanged: (AppTheme? value) {
                      if (value != null) {
                        themeController.setTheme(value);
                      }
                    },
                  ),
                  RadioListTile<AppTheme>(
                    title: Text(context.l10n.themeNeon),
                    value: AppTheme.neon,
                    groupValue: themeController.appTheme,
                    onChanged: (AppTheme? value) {
                      if (value != null) {
                        themeController.setTheme(value);
                      }
                    },
                  ),
                ],
              );
            },
          ),
          if (localeController != null)
            _LanguageSection(controller: localeController!),
          if (UpdateService.isSupported) const _UpdatesSection(),
        ],
      ),
    );
  }
}

class _LanguageSection extends StatelessWidget {
  final LocaleController controller;

  const _LanguageSection({required this.controller});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // Language names stay in their own language so they can be found from
    // any other one.
    final labels = {
      AppLanguage.system: l10n.languageSystem,
      AppLanguage.english: l10n.languageEnglish,
      AppLanguage.italian: l10n.languageItalian,
    };
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Divider(),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              l10n.language,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
          for (final language in AppLanguage.values)
            RadioListTile<AppLanguage>(
              title: Text(labels[language]!),
              value: language,
              groupValue: controller.language,
              onChanged: (value) {
                if (value != null) controller.setLanguage(value);
              },
            ),
        ],
      ),
    );
  }
}

class _UpdatesSection extends StatefulWidget {
  const _UpdatesSection();

  @override
  State<_UpdatesSection> createState() => _UpdatesSectionState();
}

class _UpdatesSectionState extends State<_UpdatesSection> {
  String? _version;
  bool _autoCheck = true;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final version = await UpdateService.currentVersion();
    final autoCheck = await UpdateService.autoCheckEnabled();
    if (!mounted) return;
    setState(() {
      _version = version;
      _autoCheck = autoCheck;
    });
  }

  Future<void> _check() async {
    setState(() => _checking = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final release = await UpdateService.checkForUpdate();
      if (!mounted) return;
      if (release == null) {
        messenger.showSnackBar(
          SnackBar(content: Text(context.l10n.latestVersion)),
        );
      } else {
        await showUpdateDialog(context, release);
      }
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(context.l10n.updateCheckFailed('$e'))),
      );
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(),
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            context.l10n.updates,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.system_update),
          title: Text(context.l10n.checkForUpdates),
          subtitle: Text(
            _version == null ? '' : context.l10n.currentVersion(_version!),
          ),
          trailing: _checking
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : null,
          onTap: _checking ? null : _check,
        ),
        SwitchListTile(
          secondary: const Icon(Icons.update),
          title: Text(context.l10n.checkOnLaunch),
          subtitle: Text(context.l10n.checkOnLaunchHint),
          value: _autoCheck,
          onChanged: (value) {
            setState(() => _autoCheck = value);
            UpdateService.setAutoCheck(value);
          },
        ),
      ],
    );
  }
}
