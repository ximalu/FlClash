import 'dart:io';

import 'package:package_info_plus/package_info_plus.dart';

import 'common.dart';

extension PackageInfoExtension on PackageInfo {
  String get ua => [
    '$appName/v$version',
    'clash-verge',
    'Platform/${Platform.operatingSystem}',
  ].join(' ');

  /// 展示用完整版本号（version + buildNumber）。
  ///
  /// Android 侧 `android/app/build.gradle.kts` 把 versionName 拼成了
  /// `<pubspec versionName>+<versionCode>`，而 `PackageInfo.version` 读到的就是
  /// 这个字符串 —— 再无条件补一次 `+$buildNumber` 会变成
  /// `0.9.34+2026112712+2026112712`（#33）。这里只在后缀确实缺失时才补。
  String get fullVersion {
    if (buildNumber.isEmpty || version.endsWith('+$buildNumber')) {
      return version;
    }
    return '$version+$buildNumber';
  }
}
