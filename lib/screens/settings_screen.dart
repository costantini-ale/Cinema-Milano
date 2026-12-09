import 'package:flutter/material.dart';
import '../services/theme_service.dart';
import '../services/update_service.dart';
import '../widgets/update_dialog.dart';

class SettingsScreen extends StatelessWidget {
  final ThemeController themeController;

  const SettingsScreen({super.key, required this.themeController});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        children: [
          ListenableBuilder(
            listenable: themeController,
            builder: (context, child) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text(
                      'Appearance',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  RadioListTile<AppTheme>(
                    title: const Text('System Default'),
                    value: AppTheme.system,
                    groupValue: themeController.appTheme,
                    onChanged: (AppTheme? value) {
                      if (value != null) {
                        themeController.setTheme(value);
                      }
                    },
                  ),
                  RadioListTile<AppTheme>(
                    title: const Text('Light Theme'),
                    value: AppTheme.light,
                    groupValue: themeController.appTheme,
                    onChanged: (AppTheme? value) {
                      if (value != null) {
                        themeController.setTheme(value);
                      }
                    },
                  ),
                  RadioListTile<AppTheme>(
                    title: const Text('Dark Theme'),
                    value: AppTheme.dark,
                    groupValue: themeController.appTheme,
                    onChanged: (AppTheme? value) {
                      if (value != null) {
                        themeController.setTheme(value);
                      }
                    },
                  ),
                  RadioListTile<AppTheme>(
                    title: const Text('Neon Theme'),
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
          if (UpdateService.isSupported) const _UpdatesSection(),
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
          const SnackBar(content: Text("You're on the latest version")),
        );
      } else {
        await showUpdateDialog(context, release);
      }
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not check for updates: $e')),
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
        const Padding(
          padding: EdgeInsets.all(16.0),
          child: Text(
            'Updates',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.system_update),
          title: const Text('Check for updates'),
          subtitle: Text(
            _version == null ? '' : 'Current version: v$_version',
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
          title: const Text('Check on launch'),
          subtitle: const Text('Show a prompt when a new version is out'),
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
