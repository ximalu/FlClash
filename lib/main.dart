import 'dart:async';
import 'dart:io';

import 'package:fl_clash/pages/error.dart';
import 'package:fl_clash/state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rust_api/rust_api.dart';

import 'application.dart';
import 'manager/manager.dart';
import 'providers/log_library.dart';
import 'providers/network.dart';
import 'common/common.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    if (system.isDesktop) {
      await RustLib.init();
    }
    final version = await system.init();
    final container = await globalState.init(version);
    HttpOverrides.global = FlClashHttpOverrides();
    runApp(
      UncontrolledProviderScope(
        container: container,
        child: const Application(),
      ),
    );
    // 启动偏好：不阻塞首帧，失败只记日志。
    unawaited(maybeRestoreVpnOnLaunch(container));
    // 日志设置（容量预算 + 设备时区）：core 已连上时立刻推给 Go；
    // 没连上也无害 —— CoreLib.start() 在 VPN 启动前会再推一次。
    unawaited(pushLogSettingsToCore());
    // 自动日归档：启动时懒补做一次，之后每 30 分钟看一次（正确性在 Go 侧）。
    unawaited(LogArchiver.start());
    // 日志交付：自动上传（默认关）+ 交付记录。与归档同节拍，互不影响。
    unawaited(LogDeliveryManager.start());
  } catch (e, s) {
    runApp(
      MaterialApp(
        home: InitErrorScreen(error: e, stack: s),
      ),
    );
  }
}
