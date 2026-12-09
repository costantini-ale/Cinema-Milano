import 'package:flutter_test/flutter_test.dart';

import 'package:app/services/update_service.dart';

void main() {
  group('compareVersions', () {
    test('orders numerically, not lexically', () {
      expect(compareVersions('0.0.10', '0.0.9'), greaterThan(0));
      expect(compareVersions('0.1.0', '0.0.99'), greaterThan(0));
    });

    test('ignores v prefix and build suffix', () {
      expect(compareVersions('v0.0.3', '0.0.3+3'), 0);
      expect(compareVersions('v1.0.0-beta', '1.0.0'), 0);
    });

    test('treats missing parts as zero', () {
      expect(compareVersions('1.0', '1.0.0'), 0);
      expect(compareVersions('1.0.1', '1.0'), greaterThan(0));
    });

    test('older is negative', () {
      expect(compareVersions('v0.0.2', '0.0.3'), lessThan(0));
    });
  });

  group('AppRelease.fromGitHubJson', () {
    test('picks the apk asset and normalizes the tag', () {
      final release = AppRelease.fromGitHubJson({
        'tag_name': 'v0.0.4',
        'body': ' Fixed things \n',
        'published_at': '2026-12-01T10:00:00Z',
        'assets': [
          {'name': 'checksums.txt', 'browser_download_url': 'x', 'size': 1},
          {
            'name': 'app-release.apk',
            'browser_download_url': 'https://example.com/app.apk',
            'size': 1234,
          },
        ],
      })!;
      expect(release.version, '0.0.4');
      expect(release.changelog, 'Fixed things');
      expect(release.apkUrl, 'https://example.com/app.apk');
      expect(release.apkSize, 1234);
    });

    test('returns null without an apk asset', () {
      expect(
        AppRelease.fromGitHubJson({'tag_name': 'v1', 'assets': []}),
        isNull,
      );
    });
  });
}
