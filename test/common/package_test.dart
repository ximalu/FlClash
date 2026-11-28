import 'package:fl_clash/common/package.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:test/test.dart';

PackageInfo _info(String version, String buildNumber) {
  return PackageInfo(
    appName: 'FlClashTier',
    packageName: 'com.flclashtier',
    version: version,
    buildNumber: buildNumber,
  );
}

void main() {
  group('PackageInfoExtension.fullVersion', () {
    test('keeps versionName that already ends with +buildNumber', () {
      // Android: build.gradle.kts 把 versionName 拼成 `<versionName>+<versionCode>`，
      // PackageInfo.version 读到的就是它 —— 不能再补一次（#33）。
      final info = _info('0.9.34+2026112712', '2026112712');

      expect(info.fullVersion, '0.9.34+2026112712');
    });

    test('appends buildNumber when the version lacks the suffix', () {
      final info = _info('0.9.34', '2026112712');

      expect(info.fullVersion, '0.9.34+2026112712');
    });

    test('uses the bare version when buildNumber is empty', () {
      final info = _info('0.9.34', '');

      expect(info.fullVersion, '0.9.34');
    });
  });
}
