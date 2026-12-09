import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A release of this app published on GitHub with an installable APK attached.
class AppRelease {
  final String version;
  final String changelog;
  final String apkUrl;
  final int apkSize;
  final DateTime? publishedAt;

  const AppRelease({
    required this.version,
    required this.changelog,
    required this.apkUrl,
    required this.apkSize,
    this.publishedAt,
  });

  /// Builds a release from a GitHub `releases/latest` response.
  /// Returns null when the release has no `.apk` asset.
  static AppRelease? fromGitHubJson(Map<String, dynamic> json) {
    final assets = (json['assets'] as List? ?? []).cast<Map<String, dynamic>>();
    final apk = assets.where(
      (a) => (a['name'] as String? ?? '').toLowerCase().endsWith('.apk'),
    );
    if (apk.isEmpty) return null;
    return AppRelease(
      version: normalizeVersion(json['tag_name'] as String? ?? ''),
      changelog: (json['body'] as String? ?? '').trim(),
      apkUrl: apk.first['browser_download_url'] as String,
      apkSize: (apk.first['size'] as num?)?.toInt() ?? 0,
      publishedAt: DateTime.tryParse(json['published_at'] as String? ?? ''),
    );
  }
}

/// Strips a leading `v` and any `+build` / `-pre` suffix: `v1.2.3+4` → `1.2.3`.
String normalizeVersion(String v) =>
    v.trim().replaceFirst(RegExp(r'^[vV]'), '').split(RegExp(r'[+-]')).first;

/// Compares two dotted versions numerically. Missing parts count as 0.
int compareVersions(String a, String b) {
  List<int> parts(String v) => normalizeVersion(
    v,
  ).split('.').map((p) => int.tryParse(p) ?? 0).toList();
  final pa = parts(a), pb = parts(b);
  for (var i = 0; i < pa.length || i < pb.length; i++) {
    final x = i < pa.length ? pa[i] : 0;
    final y = i < pb.length ? pb[i] : 0;
    if (x != y) return x.compareTo(y);
  }
  return 0;
}

enum InstallResult { started, permissionRequired }

/// Checks GitHub Releases for a newer version of the app, downloads the APK
/// and hands it to the Android package installer.
class UpdateService {
  static const _repo = 'costantini-ale/Cinema-Milano';
  static const _channel = MethodChannel('cinema_milano/updater');
  static const _autoCheckKey = 'update_auto_check';
  static const _skippedKey = 'update_skipped_version';

  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<String> currentVersion() async =>
      (await PackageInfo.fromPlatform()).version;

  static Future<bool> autoCheckEnabled() async =>
      (await SharedPreferences.getInstance()).getBool(_autoCheckKey) ?? true;

  static Future<void> setAutoCheck(bool value) async =>
      (await SharedPreferences.getInstance()).setBool(_autoCheckKey, value);

  static Future<void> skipVersion(String version) async =>
      (await SharedPreferences.getInstance()).setString(_skippedKey, version);

  /// Returns the latest release if it is newer than the installed version.
  /// With [respectSkipped], a version the user chose to skip is ignored.
  /// Throws on network or API errors.
  static Future<AppRelease?> checkForUpdate({
    bool respectSkipped = false,
  }) async {
    final response = await http
        .get(
          Uri.parse('https://api.github.com/repos/$_repo/releases/latest'),
          headers: {'Accept': 'application/vnd.github+json'},
        )
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw HttpException('GitHub returned ${response.statusCode}');
    }
    final release = AppRelease.fromGitHubJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
    if (release == null) return null;
    if (compareVersions(release.version, await currentVersion()) <= 0) {
      return null;
    }
    if (respectSkipped) {
      final skipped = (await SharedPreferences.getInstance()).getString(
        _skippedKey,
      );
      if (skipped == release.version) return null;
    }
    return release;
  }

  /// Downloads the release APK into the app cache, reporting progress 0..1
  /// (null when the size is unknown).
  static Future<File> download(
    AppRelease release, {
    void Function(double? progress)? onProgress,
  }) async {
    final dir = Directory('${(await getTemporaryDirectory()).path}/updates');
    if (await dir.exists()) await dir.delete(recursive: true);
    await dir.create(recursive: true);
    final file = File('${dir.path}/cinema-milano-${release.version}.apk');

    final client = http.Client();
    try {
      final response = await client.send(
        http.Request('GET', Uri.parse(release.apkUrl)),
      );
      if (response.statusCode != 200) {
        throw HttpException('Download failed (${response.statusCode})');
      }
      final total = response.contentLength ?? release.apkSize;
      var received = 0;
      final sink = file.openWrite();
      try {
        await for (final chunk in response.stream) {
          sink.add(chunk);
          received += chunk.length;
          onProgress?.call(total > 0 ? received / total : null);
        }
      } finally {
        await sink.close();
      }
      if (total > 0 && received != total) {
        throw const HttpException('Download incomplete');
      }
      return file;
    } finally {
      client.close();
    }
  }

  /// Opens the system installer for [apk]. If the user has not yet allowed
  /// this app to install apps, opens that settings page instead.
  static Future<InstallResult> install(File apk) async {
    final result = await _channel.invokeMethod<String>('installApk', {
      'path': apk.path,
    });
    return result == 'permission_required'
        ? InstallResult.permissionRequired
        : InstallResult.started;
  }
}
