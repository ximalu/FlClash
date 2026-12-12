import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/models.dart';

import 'desktop/model.dart';
import 'method.dart';

mixin CoreInterface {
  Future<CoreLifecycleResult> start();

  Future<CoreLifecycleResult> restart();

  Future<CoreLifecycleResult> stop();

  Future<CoreLifecycleResult> close();

  Future<bool> init(InitParams params);

  Future<bool> get isInit;

  Future<bool> forceGc();

  Future<String> validateConfig(String path);

  Future<Map<String, dynamic>> getConfig(String path);

  Future<Delay> asyncTestDelay(String url, String proxyName);

  Future<String> updateConfig(UpdateParams updateParams);

  Future<String> setupConfig(SetupParams setupParams);

  Future<ProxiesData> getProxies();

  Future<String> changeProxy(ChangeProxyParams changeProxyParams);

  Future<bool> startListener();

  Future<bool> stopListener();

  Future<List<ExternalProvider>> getExternalProviders();

  Future<ExternalProvider?> getExternalProvider(String externalProviderName);

  Future<String> updateGeoData(String type);

  Future<String> sideLoadExternalProvider({
    required String providerName,
    required String data,
  });

  Future<String> updateExternalProvider(String providerName);

  FutureOr<Traffic> getTraffic(bool onlyStatisticsProxy);

  FutureOr<Traffic> getTotalTraffic(bool onlyStatisticsProxy);

  FutureOr<String> getCountryCode(String ip);

  FutureOr<int> getMemory();

  FutureOr<void> resetTraffic();

  FutureOr<void> startLog();

  FutureOr<void> stopLog();

  Future<bool> crash();

  FutureOr<List<TrackerInfo>> getConnections();

  FutureOr<bool> closeConnection(String id);

  FutureOr<String> clearEffect(int profileId);

  FutureOr<bool> closeConnections();

  FutureOr<bool> resetConnections();

  Future<Map<String, dynamic>> getZeroTierStatus();

  /// 主动重建 ZT 物理 UDP socket。Android 换网（WiFi↔蜂窝）后旧 socket
  /// 既发不出去也收不到，只能换 fd；watchdog 的零入站判定是兜底。
  FutureOr<bool> rebuildZeroTierSocket();

  /// 换网后重建整个 ZT Node（清掉对端旧路径）= 人为制造一次冷启动。
  /// 实机：冷启动 <30s 连上；只换 socket 要等路径过期约 4 分钟。
  FutureOr<bool> restartZeroTierNode();

  /// 清空本机日志文件（datapath + events）。只在导出文件已落盘 / 上传成功后调用，
  /// 让每次导出只包含上次导出之后的新内容（#79，2026-12-03）。
  FutureOr<bool> resetLogs();

  /// 删除**全部**本地日志（隐私入口）：旧滚动文件 + logs/live + logs/archive +
  /// logs/export。原生侧先关日志管线再删，避免删完又被写端重建。
  /// 删除后本次运行不再记录日志，重新连接 VPN 后恢复。
  FutureOr<bool> wipeLogs();

  /// 自动日归档（懒补做 + 7 天保留）。幂等：已有日包的日期直接跳过。
  /// 归档哪一天由原生侧按自然日计算，与调用时刻无关；失败不会删任何证据。
  FutureOr<bool> archiveDays({
    required String appVersion,
    required String platform,
  });

  /// 日志容量预算（字节）：只写入 Go 侧，**下一次打开日志管线时**生效
  /// （热改预算要重开正在写的文件句柄，不值得）。返回 Go 侧钳制后的生效值。
  /// 0 或负数 = 恢复默认（64 MiB）。档位是 UI 的事，Go 只做 8–512 MiB 钳制。
  FutureOr<int> setLogBudget(int bytes);

  /// 日志库占用快照（只读，不触发清理）。
  /// 键：liveBytes/archiveBytes/limitBytes/archives/oldestDay/newestDay/exceeded。
  FutureOr<Map<String, dynamic>> logStats();

  /// 把设备时区偏移（分钟，东八区 = 480）推给 Go，固定本次运行的日志日界。
  /// 只影响分卷/日包的「日」边界；行首时间始终是 UTC。
  FutureOr<bool> setLogTimezone(int offsetMin);

  /// 采集档位（brief/detail）：下次打开日志管线生效，返回 Go 侧生效值。
  FutureOr<String> setLogVerbosity(String level);

  /// 组网偏好（A1/A2）：只改 `zerotier.json` 里给出的字段。
  /// 关掉组网不清 network-id；改 ID 也不改「已停用」。下次启动 VPN 生效。
  FutureOr<bool> setZeroTierConfig({String? networkId, bool? enabled});
}

abstract class CoreHandlerInterface with CoreInterface {
  Future<T?> _invokeMethod<T>({
    required CoreMethod method,
    Object? arguments,
    Duration? timeout,
  }) async {
    return await utils.handleWatch(
      onStart: () {
        commonPrint.log(
          'Invoke method ${method.name} ${DateTime.now()} $arguments',
        );
      },
      function: () async {
        return invokeMethod<T>(
          method: method,
          arguments: arguments,
          timeout: timeout,
        );
      },
      onEnd: (result, elapsedMilliseconds) {
        commonPrint.log(
          'Invoke method ${method.name} completed in ${elapsedMilliseconds}ms',
        );
      },
    );
  }

  Future<T?> invokeMethod<T>({
    required CoreMethod method,
    Object? arguments,
    Duration? timeout,
  });

  @override
  Future<bool> init(InitParams params) async {
    return await _invokeMethod<bool>(
          method: CoreMethod.initClash,
          arguments: params.toJson(),
        ) ??
        false;
  }

  @override
  Future<bool> get isInit async {
    return await _invokeMethod<bool>(method: CoreMethod.getIsInit) ?? false;
  }

  @override
  Future<bool> forceGc() async {
    return await _invokeMethod<bool>(method: CoreMethod.forceGc) ?? false;
  }

  @override
  Future<String> validateConfig(String path) async {
    return await _invokeMethod<String>(
          method: CoreMethod.validateConfig,
          arguments: path,
        ) ??
        '';
  }

  @override
  Future<String> updateConfig(UpdateParams updateParams) async {
    return await _invokeMethod<String>(
          method: CoreMethod.updateConfig,
          arguments: updateParams.toJson(),
        ) ??
        '';
  }

  @override
  Future<Map<String, dynamic>> getConfig(String path) async {
    final result = await _invokeMethod<Map<String, dynamic>>(
      method: CoreMethod.getConfig,
      arguments: path,
    );
    if (result == null) {
      throw const CoreMethodException(
        code: 'empty_result',
        message: 'Core returned an empty config result',
      );
    }
    return result;
  }

  @override
  Future<String> setupConfig(SetupParams setupParams) async {
    return await _invokeMethod<String>(
          method: CoreMethod.setupConfig,
          arguments: setupParams.toJson(),
        ) ??
        '';
  }

  @override
  Future<bool> crash() async {
    return await _invokeMethod<bool>(method: CoreMethod.crash) ?? false;
  }

  @override
  Future<ProxiesData> getProxies() async {
    final data = await _invokeMethod<Map<String, dynamic>>(
      method: CoreMethod.getProxies,
    );
    return data != null
        ? ProxiesData.fromJson(data)
        : const ProxiesData(proxies: {}, all: []);
  }

  @override
  Future<String> changeProxy(ChangeProxyParams changeProxyParams) async {
    return await _invokeMethod<String>(
          method: CoreMethod.changeProxy,
          arguments: changeProxyParams.toJson(),
        ) ??
        '';
  }

  @override
  Future<List<ExternalProvider>> getExternalProviders() async {
    final data = await _invokeMethod<List<dynamic>>(
      method: CoreMethod.getExternalProviders,
    );
    return data
            ?.whereType<Map>()
            .map(
              (item) =>
                  ExternalProvider.fromJson(Map<String, Object?>.from(item)),
            )
            .toList() ??
        [];
  }

  @override
  Future<ExternalProvider?> getExternalProvider(
    String externalProviderName,
  ) async {
    final data = await _invokeMethod<Map<String, dynamic>>(
      method: CoreMethod.getExternalProvider,
      arguments: externalProviderName,
    );
    return data == null ? null : ExternalProvider.fromJson(data);
  }

  @override
  Future<String> updateGeoData(String type) async {
    return await _invokeMethod<String>(
          method: CoreMethod.updateGeoData,
          arguments: type,
        ) ??
        '';
  }

  @override
  Future<String> sideLoadExternalProvider({
    required String providerName,
    required String data,
  }) async {
    return await _invokeMethod<String>(
          method: CoreMethod.sideLoadExternalProvider,
          arguments: {'providerName': providerName, 'data': data},
        ) ??
        '';
  }

  @override
  Future<String> updateExternalProvider(String providerName) async {
    return await _invokeMethod<String>(
          method: CoreMethod.updateExternalProvider,
          arguments: providerName,
        ) ??
        '';
  }

  @override
  Future<List<TrackerInfo>> getConnections() async {
    final data = await _invokeMethod<Map<String, dynamic>>(
      method: CoreMethod.getConnections,
    );
    final connections = data?['connections'];
    if (connections is! List) {
      return [];
    }
    return connections
        .whereType<Map>()
        .map((item) => TrackerInfo.fromJson(Map<String, Object?>.from(item)))
        .toList();
  }

  @override
  Future<bool> closeConnections() async {
    return await _invokeMethod<bool>(method: CoreMethod.closeConnections) ??
        false;
  }

  @override
  Future<bool> resetConnections() async {
    return await _invokeMethod<bool>(method: CoreMethod.resetConnections) ??
        false;
  }

  @override
  Future<bool> closeConnection(String id) async {
    return await _invokeMethod<bool>(
          method: CoreMethod.closeConnection,
          arguments: id,
        ) ??
        false;
  }

  @override
  Future<Traffic> getTotalTraffic(bool onlyStatisticsProxy) async {
    final data = await _invokeMethod<Map<String, dynamic>>(
      method: CoreMethod.getTotalTraffic,
      arguments: onlyStatisticsProxy,
    );
    return data == null ? const Traffic() : Traffic.fromJson(data);
  }

  @override
  Future<Traffic> getTraffic(bool onlyStatisticsProxy) async {
    final data = await _invokeMethod<Map<String, dynamic>>(
      method: CoreMethod.getTraffic,
      arguments: onlyStatisticsProxy,
    );
    return data == null ? const Traffic() : Traffic.fromJson(data);
  }

  @override
  Future<String> clearEffect(int profileId) async {
    return await _invokeMethod<String>(
          method: CoreMethod.clearEffect,
          arguments: profileId,
        ) ??
        '';
  }

  @override
  FutureOr<void> resetTraffic() {
    _invokeMethod(method: CoreMethod.resetTraffic);
  }

  @override
  FutureOr<void> startLog() {
    _invokeMethod(method: CoreMethod.startLog);
  }

  @override
  FutureOr<void> stopLog() {
    _invokeMethod<bool>(method: CoreMethod.stopLog);
  }

  @override
  Future<bool> startListener() async {
    return await _invokeMethod<bool>(method: CoreMethod.startListener) ?? false;
  }

  @override
  Future<bool> stopListener() async {
    return await _invokeMethod<bool>(method: CoreMethod.stopListener) ?? false;
  }

  @override
  Future<Delay> asyncTestDelay(String url, String proxyName) async {
    final delayParams = {
      'proxy-name': proxyName,
      'timeout': httpTimeoutDuration.inMilliseconds,
      'test-url': url,
    };
    final data = await _invokeMethod<Map<String, dynamic>>(
      method: CoreMethod.asyncTestDelay,
      arguments: delayParams,
      timeout: const Duration(seconds: 6),
    );
    return data == null
        ? Delay(name: proxyName, value: -1, url: url)
        : Delay.fromJson(data);
  }

  @override
  Future<String> getCountryCode(String ip) async {
    return await _invokeMethod<String>(
          method: CoreMethod.getCountryCode,
          arguments: ip,
        ) ??
        '';
  }

  @override
  Future<int> getMemory() async {
    return await _invokeMethod<int>(method: CoreMethod.getMemory) ?? 0;
  }

  @override
  Future<Map<String, dynamic>> getZeroTierStatus() async {
    final data = await _invokeMethod<Map<String, dynamic>>(
      method: CoreMethod.getZeroTierStatus,
    );
    return data ?? const {'state': 'STOPPED'};
  }

  @override
  Future<bool> rebuildZeroTierSocket() async {
    final data = await _invokeMethod<bool>(
      method: CoreMethod.rebuildZeroTierSocket,
      timeout: const Duration(seconds: 5),
    );
    return data ?? false;
  }

  @override
  Future<bool> restartZeroTierNode() async {
    final data = await _invokeMethod<bool>(
      method: CoreMethod.restartZeroTierNode,
      timeout: const Duration(seconds: 15),
    );
    return data ?? false;
  }

  @override
  Future<bool> resetLogs() async {
    final data = await _invokeMethod<bool>(
      method: CoreMethod.resetLogs,
      timeout: const Duration(seconds: 5),
    );
    return data ?? false;
  }

  @override
  Future<bool> wipeLogs() async {
    final data = await _invokeMethod<bool>(
      method: CoreMethod.wipeLogs,
      timeout: const Duration(seconds: 15),
    );
    return data ?? false;
  }

  @override
  Future<bool> archiveDays({
    required String appVersion,
    required String platform,
  }) async {
    final data = await _invokeMethod<bool>(
      method: CoreMethod.archiveDays,
      arguments: {'appVersion': appVersion, 'platform': platform},
      timeout: const Duration(seconds: 60),
    );
    return data ?? false;
  }

  @override
  Future<int> setLogBudget(int bytes) async {
    final data = await _invokeMethod<int>(
      method: CoreMethod.setLogBudget,
      arguments: {'bytes': bytes},
      timeout: const Duration(seconds: 5),
    );
    return data ?? 0;
  }

  @override
  Future<Map<String, dynamic>> logStats() async {
    final data = await _invokeMethod<Map<String, dynamic>>(
      method: CoreMethod.logStats,
      timeout: const Duration(seconds: 10),
    );
    return data ?? const {};
  }

  @override
  Future<bool> setLogTimezone(int offsetMin) async {
    final data = await _invokeMethod<bool>(
      method: CoreMethod.setLogTimezone,
      arguments: {'offsetMin': offsetMin},
      timeout: const Duration(seconds: 5),
    );
    return data ?? false;
  }

  @override
  Future<String> setLogVerbosity(String level) async {
    final data = await _invokeMethod<String>(
      method: CoreMethod.setLogVerbosity,
      arguments: {'level': level},
      timeout: const Duration(seconds: 5),
    );
    return data ?? '';
  }

  @override
  Future<bool> setZeroTierConfig({String? networkId, bool? enabled}) async {
    final arguments = <String, Object?>{};
    if (networkId != null) arguments['networkId'] = networkId;
    if (enabled != null) arguments['enabled'] = enabled;
    final data = await _invokeMethod<bool>(
      method: CoreMethod.setZeroTierConfig,
      arguments: arguments,
      timeout: const Duration(seconds: 5),
    );
    return data ?? false;
  }
}
