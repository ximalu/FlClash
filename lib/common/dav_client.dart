import 'dart:async';
import 'dart:io' as io;

import 'package:dio/io.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/models.dart';
import 'package:flutter/foundation.dart';
import 'package:webdav_client/webdav_client.dart';

typedef DAVClientFactory = DAVClient Function(DAVProps props);

class DAVClient {
  late Client client;
  late String fileName;

  DAVClient(DAVProps dav) {
    client = newClient(dav.uri, user: dav.user, password: dav.password);
    // VPN 运行时 lib/common/http.dart 的全局 HttpOverrides 会把所有 Dart 请求送进
    // mihomo 的本地 HTTP 代理；mihomo 走物理网络、看不到 ZT 网段，访问 ZT 私网上的
    // WebDAV（如 i3 192.168.196.81:18081）必定拿到 502 Bad Gateway。
    // 这里强制 DIRECT：socket 不经代理也不 protect，流量进入自己的 TUN，由 Flow
    // Router 按 ZT managed routes 分流；公网 WebDAV 照旧 TUN -> mihomo。
    client.c.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () {
        final httpClient = io.HttpClient();
        httpClient.findProxy = (_) => 'DIRECT';
        return httpClient;
      },
    );
    fileName = dav.fileName;
    client.setHeaders({'accept-charset': 'utf-8', 'Content-Type': 'text/xml'});
    client.setConnectTimeout(8000);
    client.setSendTimeout(60000);
    client.setReceiveTimeout(60000);
  }

  Future<bool> ping() async {
    try {
      await client.ping();
      return true;
    } catch (_) {
      return false;
    }
  }

  String get root => '/$appName';

  String get backupFile => '$root/$fileName';

  Future<bool> backup(String localFilePath) async {
    await client.mkdir(root);
    await client.writeFromFile(localFilePath, backupFile);
    return true;
  }

  /// 上传日志到 `<root>/logs/`（2026-12-03）。
  ///
  /// i3 侧 rclone combine 已加 `FlClashTier=/home/ximalu/inbox/flclashtier`，
  /// 所以 `/FlClashTier/logs/x.log.gz` 会落在 i3 的 ~/inbox/flclashtier/logs/，
  /// 由取件脚本每小时拉走。mkdir 对已存在目录会报错，忽略即可。
  Future<bool> uploadLog(String localFilePath, String fileName) async {
    final logsDir = '$root/logs';
    try {
      await client.mkdir(root);
    } catch (_) {}
    try {
      await client.mkdir(logsDir);
    } catch (_) {}
    final remotePath = '$logsDir/$fileName';
    await client.writeFromFile(localFilePath, remotePath);
    // 回读校验（#79）：调用方要靠这个结果决定「本机日志能不能清」，
    // 所以不能只看 PUT 有没有抛异常 —— 远端真的存在且字节数一致才算已存档。
    final remote = await client.readProps(remotePath);
    final localSize = await io.File(localFilePath).length();
    final remoteSize = remote.size;
    if (remoteSize != null && remoteSize != localSize) {
      throw StateError(
        'remote "$remotePath" size $remoteSize != local $localSize',
      );
    }
    return true;
  }

  Future<bool> restore() async {
    await client.mkdir(root);
    final backupFilePath = await appPath.backupFilePath;
    await client.read2File(backupFile, backupFilePath);
    return true;
  }
}

class DAVConnectionController extends ValueNotifier<bool?> {
  DAVConnectionController({DAVClientFactory? createClient})
    : _createClient = createClient ?? DAVClient.new,
      super(null);

  final DAVClientFactory _createClient;

  DAVProps? _lastProps;
  bool _hasUpdated = false;
  int _requestId = 0;
  bool _disposed = false;

  DAVClient? client;

  Future<void> update(DAVProps? props) async {
    final nextClient = props == null ? null : _createClient(props);
    client = nextClient;

    final rawProps = props?.copyWith(fileName: '');
    final rawLastProps = _lastProps?.copyWith(fileName: '');
    final isSameCredentials = _hasUpdated && rawProps == rawLastProps;
    _lastProps = props;
    _hasUpdated = true;
    if (isSameCredentials) {
      return;
    }

    final requestId = ++_requestId;
    value = null;
    final result = await nextClient?.ping() ?? false;
    if (!_disposed && requestId == _requestId) {
      value = result;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _requestId++;
    super.dispose();
  }
}
