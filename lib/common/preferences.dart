import 'dart:async';
import 'dart:convert';

import 'package:fl_clash/models/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'constant.dart';

class Preferences {
  static Preferences? _instance;
  Completer<SharedPreferences?> sharedPreferencesCompleter = Completer();

  Future<bool> get isInit async =>
      await sharedPreferencesCompleter.future != null;

  Preferences._internal() {
    SharedPreferences.getInstance()
        .then((value) => sharedPreferencesCompleter.complete(value))
        .onError((_, _) => sharedPreferencesCompleter.complete(null));
  }

  factory Preferences() {
    _instance ??= Preferences._internal();
    return _instance!;
  }

  Future<int> getVersion() async {
    final preferences = await sharedPreferencesCompleter.future;
    return preferences?.getInt('version') ?? 0;
  }

  Future<void> setVersion(int version) async {
    final preferences = await sharedPreferencesCompleter.future;
    await preferences?.setInt('version', version);
  }

  /// ZeroTier 日志是否进界面列表（2026-11-27）。
  /// 默认开：排障时用户大多想要 ZT 时间线。诊断文件不受此开关影响。
  Future<bool> getZtLogCapture() async {
    final preferences = await sharedPreferencesCompleter.future;
    return preferences?.getBool('ztLogCapture') ?? true;
  }

  Future<void> setZtLogCapture(bool value) async {
    final preferences = await sharedPreferencesCompleter.future;
    await preferences?.setBool('ztLogCapture', value);
  }

  /// 日志容量上限（MiB，设置页 9 档）。默认 64，与 Go 侧 `LogBudgetDefault` 一致。
  /// 这里只存“用户的档位选择”；真正生效的值由 Go 钳制（8–512 MiB）后返回。
  Future<int> getLogBudgetMiB() async {
    final preferences = await sharedPreferencesCompleter.future;
    return preferences?.getInt('logBudgetMiB') ?? 64;
  }

  Future<void> setLogBudgetMiB(int mib) async {
    final preferences = await sharedPreferencesCompleter.future;
    await preferences?.setInt('logBudgetMiB', mib);
  }

  /// 采集档位：brief / detail。默认 brief。
  /// 这是唯一会改变“记什么”的设置（容量只改删什么）；Go 只在管线打开时读。
  Future<String> getLogVerbosity() async {
    final preferences = await sharedPreferencesCompleter.future;
    return preferences?.getString('logVerbosity') == 'detail'
        ? 'detail'
        : 'brief';
  }

  Future<void> setLogVerbosity(String level) async {
    final preferences = await sharedPreferencesCompleter.future;
    await preferences?.setString(
      'logVerbosity',
      level == 'detail' ? 'detail' : 'brief',
    );
  }

  /// 导出游标（已交付位置，JSON 串）。编码/解码在 `log_cursor.dart`。
  /// 只在交付成功（保存成功 / 上传回读通过）后写入；删除全部日志时一并清掉。
  Future<String?> getLogExportCursor() async {
    final preferences = await sharedPreferencesCompleter.future;
    return preferences?.getString('logExportCursor');
  }

  Future<void> setLogExportCursor(String raw) async {
    final preferences = await sharedPreferencesCompleter.future;
    await preferences?.setString('logExportCursor', raw);
  }

  Future<void> clearLogExportCursor() async {
    final preferences = await sharedPreferencesCompleter.future;
    await preferences?.remove('logExportCursor');
  }

  /// 自动上传开关（默认**关**）。开关 ≠ 同意：默认值必须是关，
  /// 且只在已配置 WebDAV 时才真的会传（没配置就静静待着）。
  Future<bool> getLogAutoUpload() async {
    final preferences = await sharedPreferencesCompleter.future;
    return preferences?.getBool('logAutoUpload') ?? false;
  }

  Future<void> setLogAutoUpload(bool value) async {
    final preferences = await sharedPreferencesCompleter.future;
    await preferences?.setBool('logAutoUpload', value);
  }

  /// 自动上传已完成的日期（`YYYY-MM-DD`），避免每 30 分钟重复传同一份。
  Future<String?> getLogAutoUploadDay() async {
    final preferences = await sharedPreferencesCompleter.future;
    return preferences?.getString('logAutoUploadDay');
  }

  Future<void> setLogAutoUploadDay(String day) async {
    final preferences = await sharedPreferencesCompleter.future;
    await preferences?.setString('logAutoUploadDay', day);
  }

  /// 最近一次交付（分享/保存/上传）的结果，JSON 串；编码在 log_delivery_manager。
  Future<String?> getLastLogDelivery() async {
    final preferences = await sharedPreferencesCompleter.future;
    return preferences?.getString('lastLogDelivery');
  }

  Future<void> setLastLogDelivery(String raw) async {
    final preferences = await sharedPreferencesCompleter.future;
    await preferences?.setString('lastLogDelivery', raw);
  }

  /// 意图镜像：原生开机路径（系统「始终开启的 VPN」）不经过 Dart，
  /// 只能从 SharedPreferences 读「是否还有出口启用」。
  Future<void> saveNetworkIntent(String intentJson) async {
    final sharedPreferences = await sharedPreferencesCompleter.future;
    await sharedPreferences?.setString('networkIntent', intentJson);
  }

  Future<void> saveShareState(SharedState shareState) async {
    final preferences = await sharedPreferencesCompleter.future;
    await preferences?.setString('sharedState', json.encode(shareState));
  }

  Future<Map<String, Object?>?> getConfigMap() async {
    try {
      final preferences = await sharedPreferencesCompleter.future;
      final configString = preferences?.getString(configKey);
      if (configString == null) return null;
      final Map<String, Object?>? configMap = json.decode(configString);
      return configMap;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, Object?>?> getClashConfigMap() async {
    try {
      final preferences = await sharedPreferencesCompleter.future;
      final clashConfigString = preferences?.getString(clashConfigKey);
      if (clashConfigString == null) return null;
      return json.decode(clashConfigString);
    } catch (_) {
      return null;
    }
  }

  Future<void> clearClashConfig() async {
    try {
      final preferences = await sharedPreferencesCompleter.future;
      await preferences?.remove(clashConfigKey);
      return;
    } catch (_) {
      return;
    }
  }

  Future<Config?> getConfig() async {
    final configMap = await getConfigMap();
    if (configMap == null) {
      return null;
    }
    return Config.fromJson(configMap);
  }

  Future<bool> saveConfig(Config config) async {
    final preferences = await sharedPreferencesCompleter.future;
    return preferences?.setString(configKey, json.encode(config)) ?? false;
  }

  Future<void> clearPreferences() async {
    final sharedPreferencesIns = await sharedPreferencesCompleter.future;
    await sharedPreferencesIns?.clear();
  }
}

final preferences = Preferences();
