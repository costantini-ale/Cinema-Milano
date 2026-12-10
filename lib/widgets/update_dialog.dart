import 'dart:io';

import 'package:flutter/material.dart';

import '../services/update_service.dart';

/// Shows the "update available" dialog for [release]: changelog, then
/// download progress, then the system installer.
Future<void> showUpdateDialog(BuildContext context, AppRelease release) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _UpdateDialog(release: release),
  );
}

enum _Stage { prompt, downloading, ready, error }

class _UpdateDialog extends StatefulWidget {
  final AppRelease release;

  const _UpdateDialog({required this.release});

  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  _Stage _stage = _Stage.prompt;
  double? _progress;
  File? _apk;
  String? _message;

  String _mb(num bytes) => (bytes / (1024 * 1024)).toStringAsFixed(1);

  Future<void> _download() async {
    setState(() {
      _stage = _Stage.downloading;
      _progress = 0;
      _message = null;
    });
    try {
      final apk = await UpdateService.download(
        widget.release,
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );
      if (!mounted) return;
      setState(() {
        _apk = apk;
        _stage = _Stage.ready;
      });
      await _install();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _stage = _Stage.error;
        _message = 'Download failed: $e';
      });
    }
  }

  Future<void> _install() async {
    final apk = _apk;
    if (apk == null) return;
    try {
      final result = await UpdateService.install(apk);
      if (!mounted) return;
      setState(() {
        _message = result == InstallResult.permissionRequired
            ? 'Allow "Install unknown apps" for this app, then come back and tap Install.'
            : null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _message = 'Could not start the installer: $e');
    }
  }

  Future<void> _skip() async {
    await UpdateService.skipVersion(widget.release.version);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final release = widget.release;
    final theme = Theme.of(context);

    return AlertDialog(
      title: Text('Update available: v${release.version}'),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (release.apkSize > 0)
              Text(
                'Download size: ${_mb(release.apkSize)} MB',
                style: theme.textTheme.bodySmall,
              ),
            const SizedBox(height: 12),
            Text("What's new", style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            Flexible(
              child: SingleChildScrollView(
                child: Text(
                  release.changelog.isEmpty
                      ? 'No release notes.'
                      : release.changelog,
                ),
              ),
            ),
            if (_stage == _Stage.prompt)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: _skip,
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  child: const Text('Skip this version'),
                ),
              ),
            if (_stage == _Stage.downloading) ...[
              const SizedBox(height: 16),
              LinearProgressIndicator(value: _progress),
              const SizedBox(height: 4),
              Text(
                _progress == null
                    ? 'Downloading…'
                    : 'Downloading… ${(_progress! * 100).round()}%',
                style: theme.textTheme.bodySmall,
              ),
            ],
            if (_message != null) ...[
              const SizedBox(height: 16),
              Text(
                _message!,
                style: TextStyle(
                  color: _stage == _Stage.error
                      ? theme.colorScheme.error
                      : null,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: switch (_stage) {
        _Stage.prompt => [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Later'),
          ),
          FilledButton(onPressed: _download, child: const Text('Update')),
        ],
        _Stage.downloading => [],
        _Stage.ready => [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
          FilledButton(onPressed: _install, child: const Text('Install')),
        ],
        _Stage.error => [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
          FilledButton(onPressed: _download, child: const Text('Retry')),
        ],
      },
    );
  }
}
