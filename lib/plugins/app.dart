import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class App {
  static App? _instance;
  late MethodChannel methodChannel;
  Function()? onExit;

  App._internal() {
    methodChannel = const MethodChannel('$packageName/app');
    methodChannel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'exit':
          if (onExit != null) {
            await onExit!();
          }
        default:
          throw MissingPluginException();
      }
    });
  }

  factory App() {
    _instance ??= App._internal();
    return _instance!;
  }

  Future<bool?> moveTaskToBack() async {
    return methodChannel.invokeMethod<bool>('moveTaskToBack');
  }

  Future<List<Package>> getPackages() async {
    final packagesString = await methodChannel.invokeMethod<String>(
      'getPackages',
    );
    if (packagesString == null || packagesString.isEmpty) {
      return const [];
    }
    return Isolate.run(() => _parsePackages(packagesString));
  }

  Future<List<String>> getChinaPackageNames() async {
    final packageNamesString = await methodChannel.invokeMethod<String>(
      'getChinaPackageNames',
    );
    if (packageNamesString == null || packageNamesString.isEmpty) {
      return const [];
    }
    return Isolate.run(() => _parsePackageNames(packageNamesString));
  }

  Future<bool?> requestNotificationsPermission() async {
    return methodChannel.invokeMethod<bool>('requestNotificationsPermission');
  }

  Future<bool> openFile(String path) async {
    return await methodChannel.invokeMethod<bool>('openFile', {'path': path}) ??
        false;
  }

  /// 用系统分享面板交付一个 App 私有目录里的文件（日志导出包 / 日包）。
  /// 原生侧走 FileProvider（`content://` + 临时读授权），不会暴露路径。
  Future<bool> shareFile({required String path, String? mime}) async {
    return await methodChannel.invokeMethod<bool>('shareFile', {
          'path': path,
          'mime': mime,
        }) ??
        false;
  }

  Future<ImageProvider?> getPackageIcon(String packageName) async {
    final path = await methodChannel.invokeMethod<String>('getPackageIcon', {
      'packageName': packageName,
    });
    if (path == null) {
      return null;
    }
    return FileImage(File(path));
  }

  Future<bool?> tip(String? message) async {
    return methodChannel.invokeMethod<bool>('tip', {'message': '$message'});
  }

  Future<bool?> initShortcuts() async {
    return methodChannel.invokeMethod<bool>(
      'initShortcuts',
      currentAppLocalizations.toggle,
    );
  }

  Future<bool?> updateExcludeFromRecents(bool value) async {
    return methodChannel.invokeMethod<bool>('updateExcludeFromRecents', {
      'value': value,
    });
  }

  Future<bool?> isBatteryOptimizationDisabled() async {
    if (!Platform.isAndroid) return true;
    return methodChannel.invokeMethod<bool>('isBatteryOptimizationDisabled');
  }

  Future<bool?> openBatteryOptimizationSettings() async {
    if (!Platform.isAndroid) return false;
    return methodChannel.invokeMethod<bool>('openBatteryOptimizationSettings');
  }

  Future<bool?> openAppSettings() async {
    if (!Platform.isAndroid) return false;
    return methodChannel.invokeMethod<bool>('openAppSettings');
  }

  Future<bool> didCrashOnPreviousExecution() async {
    try {
      return await methodChannel.invokeMethod<bool>(
            'didCrashOnPreviousExecution',
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  // FlClashTier: 本地崩溃日志导出（方案 A，2026-08-15）
  Future<String> exportCrashLog() async {
    try {
      return await methodChannel.invokeMethod<String>('exportCrashLog') ?? '';
    } catch (_) {
      return '';
    }
  }

  Future<List<String>> listCrashFiles() async {
    try {
      final list = await methodChannel.invokeListMethod<String>('listCrashFiles');
      return list ?? [];
    } catch (_) {
      return [];
    }
  }

  Future<void> clearCrashFlag() async {
    try {
      await methodChannel.invokeMethod<void>('clearCrashFlag');
    } catch (_) {}
  }

  Future<String> logDirPath() async {
    try {
      return await methodChannel.invokeMethod<String>('logDirPath') ?? '';
    } catch (_) {
      return '';
    }
  }
}

List<Package> _parsePackages(String raw) {
  final decoded = json.decode(raw) as List<dynamic>;
  return {for (final item in decoded) Package.fromJson(item)}.toList();
}

List<String> _parsePackageNames(String raw) {
  final decoded = json.decode(raw) as List<dynamic>;
  return [for (final item in decoded) item.toString()];
}

final app = system.isAndroid ? App() : null;
