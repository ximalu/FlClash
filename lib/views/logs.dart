import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/dav_client.dart';
import 'package:fl_clash/core/controller.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/manager/manager.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:super_sliver_list/super_sliver_list.dart';

/// 日志页的两个来源。分开的理由（2026-11-27）：
/// 以前 ZeroTier 事件与 mihomo 连接日志共用一条流、一个缓冲。实测一份 29 分钟的
/// 导出里 `[TCP]` 470 行、ZT 事件只有 274 行 —— 业务日志把 ZT 证据挤到只剩
/// 20–30 分钟，而这恰好是换网排障最需要的那段历史。现在 ZT 事件从 core 独立
/// 推上来（ztLog 事件），有自己的 5000 条缓冲，不再被顶掉。
enum _LogScope { zeroTier, other }

class LogsView extends ConsumerStatefulWidget {
  const LogsView({super.key});

  @override
  ConsumerState<LogsView> createState() => _LogsViewState();
}

class _LogsViewState extends ConsumerState<LogsView> {
  final _logsStateNotifier = ValueNotifier<LogsState>(const LogsState());
  late ScrollController _scrollController;

  List<Log> _logs = [];

  /// 上次交付的结果（分享/保存/上传）。失败时状态条上给重试入口。
  LogDeliveryRecord? _lastDelivery;

  /// 默认停在 ZeroTier 页签：排障时先看它，而不必在几千行业务日志里翻。
  _LogScope _scope = _LogScope.zeroTier;

  @override
  void initState() {
    super.initState();
    _logs = ref.read(logsProvider).list;
    _scrollController = ScrollController(initialScrollOffset: double.maxFinite);
    _logsStateNotifier.value = _logsStateNotifier.value.copyWith(logs: _logs);
    ref.listenManual(logsProvider.select((state) => VM(state.list)), (
      prev,
      next,
    ) {
      if (prev != next) {
        final isEquality = logListEquality.equals(prev?.a, next.a);
        if (!isEquality) {
          _logs = next.a;
          updateLogsThrottler();
        }
      }
    });
    unawaited(_refreshDelivery());
  }

  /// 重新读一次交付记录（上次成没成、什么时候）。
  Future<void> _refreshDelivery() async {
    final record = await LogDeliveryManager.lastRecord();
    if (!mounted) return;
    setState(() => _lastDelivery = record);
  }

  void _onSearch(String value) {
    _logsStateNotifier.value = _logsStateNotifier.value.copyWith(query: value);
  }

  void _onKeywordsUpdate(List<String> keywords) {
    _logsStateNotifier.value = _logsStateNotifier.value.copyWith(
      keywords: keywords,
    );
  }

  @override
  void dispose() {
    _logsStateNotifier.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  /// 内存缓冲也要裁：`coreController.resetLogs()` 只清磁盘文件，导出正文读的是
  /// 内存列表。不裁的话下一份导出仍带整条缓冲（ZT ≈ 12 h），相邻两份大面积重叠。
  /// 保留 [logExportOverlap] 作衔接段。
  void _retainRecentMemoryLogs() {
    if (_scope == _LogScope.zeroTier) {
      ref.read(ztLogsProvider.notifier).retainRecent();
      return;
    }
    ref.read(logsProvider.notifier).retainRecent();
    _logs = ref.read(logsProvider).list;
    _logsStateNotifier.value = _logsStateNotifier.value.copyWith(logs: _logs);
  }

  /// 当前页签的内存列表（导出与清空都按页签作用）。
  List<Log> get _currentLogs => _scope == _LogScope.zeroTier
      ? ref.read(ztLogsProvider).list
      : _logsStateNotifier.value.list;

  /// 删除**全部**本地日志（隐私入口）。
  ///
  /// 为什么不能在这里递归删除：新分卷由原生写端持有句柄，删完下一行写入会把它重建
  /// 出来，用户会看到「已删除」之后又出现文件。原生侧的顺序是「先关管线 → 清旧存储
  /// → 删三个目录」，本方法只负责发指令和清界面列表。
  Future<void> _handleDeleteAllLogs() async {
    final appLocalizations = context.appLocalizations;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(appLocalizations.deleteAllLogs),
        // 评审 P1（2026-12-12）：只说“不可恢复”不够，必须列清是哪四类。
        content: const Text(
          '将删除：\n'
          '· 滚动日志（zt-events.log 及 .1 历史档）\n'
          '· 12 小时分卷（logs/live）\n'
          '· 日归档（logs/archive）\n'
          '· 导出包（logs/export）\n\n'
          '不可恢复。导出游标一并清零；删除后仍会继续记录新日志。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(appLocalizations.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(appLocalizations.delete),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final done = await coreController.wipeLogs();
    // 库已清空：游标指向的分卷不存在了，不清掉会让下一份导出从“不存在的
    // 第 N 行”开始，白读一遍。
    if (done) {
      await Preferences().clearLogExportCursor();
    }
    // 原生删完之后，界面上的列表也要清 —— 否则用户看到的是已删的条目。
    ref.read(ztLogsProvider.notifier).clear();
    final notifier = ref.read(logsProvider.notifier);
    notifier.value = FixedList(notifier.value.maxLength);
    _logs = [];
    _logsStateNotifier.value = _logsStateNotifier.value.copyWith(
      logs: const [],
    );
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
    if (!mounted) return;
    context.showNotifier(
      done ? appLocalizations.deleteAllLogs : appLocalizations.tip,
    );
  }

  /// 日归档：按 archiveDate 导出**完整一天**的分卷。
  ///
  /// 与手动上传刻意分开：时间范围不同（整天 vs 最近 12h）、exportTrigger 不同
  /// （archive vs manual），而且归档**不删 live、不动内存缓冲** —— 归档成功不代表
  /// 实时证据可以清理。
  Future<File?> _buildArchiveFile(DateTime dayUtc) async {
    final home = await appPath.homeDirPath;
    String two(int v) => v.toString().padLeft(2, '0');
    final day =
        '${dayUtc.year.toString().padLeft(4, '0')}-${two(dayUtc.month)}-${two(dayUtc.day)}';
    // 已经有日包就直接用它：它就是完整日包，不必再从 live 重压一遍
    // （而且 live 被清掉后也只剩它）。
    final existing = File('$home/logs/archive/$day.log.gz');
    if (await existing.exists() && await existing.length() > 0) {
      return existing;
    }
    final segs = await collectDaySegments(
      Directory('$home/logs/live'),
      dayUtc,
      offsetMin: DateTime.now().timeZoneOffset.inMinutes,
    );
    if (segs.isEmpty) return null;
    final info = globalState.packageInfo;
    final verbosity = await Preferences().getLogVerbosity();
    final b = StringBuffer()
      ..writeln('===== FlClashTier log export =====')
      ..writeln('appVersion: ${info.fullVersion}')
      ..writeln('packageName: ${info.packageName}')
      ..writeln('exportedAt: ${DateTime.now().showFull}')
      ..writeln('scope: archive')
      ..writeln(
        'platform: ${Platform.operatingSystem} ${Platform.operatingSystemVersion}',
      )
      ..writeln('tzOffset: ${_tzOffsetLabel()}')
      ..writeln('archiveDate: $day')
      ..writeln('logFormatVersion: 3')
      ..writeln('logVerbosity: $verbosity')
      ..writeln('liveCount: ${segs.length}');
    for (final seg in segs) {
      final (first, last) = seg.range;
      b.writeln('live: ${seg.name} bytes=${seg.bytes} first=$first last=$last');
    }
    b.writeln('exportTrigger: archive');
    b.writeln('===== end of header =====');
    for (final seg in segs) {
      b.write('\n\n===== live: ${seg.name} =====\n${seg.text}');
    }

    final exportDir = Directory('$home/logs/export');
    await exportDir.create(recursive: true);
    final plain = File('${exportDir.path}/.FlClashTier-archive-$day.log');
    await plain.safeWriteAsString(b.toString());
    final gz = File('${exportDir.path}/FlClashTier-archive-$day.log.gz');
    if (await gz.exists()) {
      await gz.safeDelete();
    }
    await plain.openRead().transform(gzip.encoder).pipe(gz.openWrite());
    await plain.safeDelete();
    return gz;
  }

  Future<void> _handleArchiveToWebDav() async {
    final appLocalizations = context.appLocalizations;
    final dav = ref.read(davSettingProvider);
    if (dav == null || dav.uri.trim().isEmpty || dav.user.trim().isEmpty) {
      context.showNotifier(appLocalizations.pleaseBindWebDAV);
      return;
    }
    final home = await appPath.homeDirPath;
    final days = await availableArchiveDays(
      Directory('$home/logs/live'),
      archiveDir: Directory('$home/logs/archive'),
      offsetMin: DateTime.now().timeZoneOffset.inMinutes,
    );
    if (!mounted) return;
    if (days.isEmpty) {
      context.showNotifier(appLocalizations.archiveNoDays);
      return;
    }
    String two(int v) => v.toString().padLeft(2, '0');
    String label(DateTime d) =>
        '${d.year}-${two(d.month)}-${two(d.day)}';
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(appLocalizations.archiveSelectDay),
        children: [
          for (final d in days.take(7))
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, d),
              child: Text(label(d)),
            ),
        ],
      ),
    );
    if (picked == null || !mounted) return;

    _showProgressDialog(appLocalizations.uploadingLogs);
    var closed = false;
    void closeDialog() {
      if (closed) return;
      closed = true;
      final navigator = Navigator.of(context, rootNavigator: true);
      if (navigator.canPop()) {
        navigator.pop();
      }
    }

    try {
      final file = await _buildArchiveFile(picked);
      if (file == null) {
        closeDialog();
        if (mounted) context.showNotifier(appLocalizations.archiveNoDays);
        return;
      }
      final remote = _remoteArchiveName(picked);
      final size = await file.length();
      await DAVClient(dav).uploadLog(file.path, remote);
      await LogDeliveryManager.record(
        LogDeliveryRecord(
          kind: 'archive-upload',
          file: remote,
          size: size,
          at: DateTime.now(),
          ok: true,
        ),
      );
      unawaited(_refreshDelivery());
      closeDialog();
      if (!mounted) return;
      context.showNotifier(
        '${appLocalizations.uploadSuccess}：$remote（${_fmtSize(size)}）',
      );
      // 归档成功**不**调用 resetLogs / _retainRecentMemoryLogs：
      // 那是「手动上传」的语义，归档不能删除 live 证据。
    } catch (e) {
      await LogDeliveryManager.record(
        LogDeliveryRecord(
          kind: 'archive-upload',
          file: _remoteArchiveName(picked),
          size: 0,
          at: DateTime.now(),
          ok: false,
          error: '$e',
        ),
      );
      unawaited(_refreshDelivery());
      closeDialog();
      if (!mounted) return;
      final isNetwork = e is TimeoutException || e is SocketException;
      globalState.showMessage(
        title: appLocalizations.tip,
        message: TextSpan(
          text: isNetwork
              ? appLocalizations.networkUnreachable
              : appLocalizations.uploadFailed,
        ),
      );
    }
  }

  String _remoteArchiveName(DateTime dayUtc) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '$appName-archive-${dayUtc.year}-${two(dayUtc.month)}-${two(dayUtc.day)}.log.gz';
  }

  /// 导出内容（明文）+ 压缩产物（.gz）。保存与上传两个入口共用，避免两套打包逻辑。
  ///
  /// 返回包里带上了本次实际交付的分卷与基线游标：交付成功后才推进游标，
  /// 失败什么都不动（[`_commitExportCursor`]）。
  Future<_ExportArtifact> _buildExportFile() async {
    final filteredLogs = _currentLogs;
    final scopeName = _scope == _LogScope.zeroTier ? 'zeroTier' : 'other';
    final cursor = ExportCursor.decode(
      await Preferences().getLogExportCursor(),
    );
    // 0.9.37：先把 aux 文件读成结构化条目，文件头才能给出每个文件的
    // bytes / first / last —— 「这份导出里每个来源到底覆盖到哪一刻」必须
    // 一眼可见，否则切窗又得靠猜（四天历史混进一份导出就是这么发生的）。
    // 以下都是 <home>/logs/ 下的落盘文件：内存缓冲会滚动丢弃，这些文件保存
    // 更长的历史。**每个文件都连 .1 历史档一起导出** —— 只有当前文件时，
    // 滚动一次前半段就永久拿不到了（2026-11-27 实测：diag 段只覆盖 28–34 分钟）。
    // 新分卷（logs/live/*）：最近 12 小时的实时证据。窗口用 UTC 计算 —— 文件名里
    // 的日期/半卷就是 UTC（Android 上 Go 的 Local 就是 UTC），两边必须同一基准。
    final toUtc = DateTime.now().toUtc();
    final fromUtc = toUtc.subtract(const Duration(hours: 12));
    final home = await appPath.homeDirPath;
    // 读两遍：上传的一瞬可能正好跨过 12:00，新半卷在「列目录之后、读取之前」出现。
    final liveSegments = await collectLiveSegments(
      Directory('$home/logs/live'),
      fromUtc: fromUtc,
      toUtc: toUtc,
      offsetMin: DateTime.now().timeZoneOffset.inMinutes,
    );
    // 游标裁剪：默认导出只带「自上次成功交付以来」的新行；没有游标
    // （首次导出 / 刚清空过库）就是最近 12 h 全量。按天导出不走这条路径，
    // 所以重取历史永远不会把游标推回去。
    final delivered = trimDelivered(liveSegments, cursor);
    final auxLogs = <_AuxLog>[];
    for (final entry in const [
      ('zt-events.log', 'ZT events log'),
      ('zt-events.log.1', 'ZT events log (prev)'),
      ('app-diag.log', 'App/network diag snapshots'),
    ]) {
      final text = await _readAuxText(entry.$1);
      if (text != null) {
        auxLogs.add(_AuxLog(entry.$1, entry.$2, text));
      }
    }
    var logString = _buildExportHeader(
      filteredLogs,
      scopeName,
      auxLogs,
      delivered,
      cursor,
      await Preferences().getLogVerbosity(),
    );
    logString += await encodeLogsTask(filteredLogs);
    for (final aux in auxLogs) {
      logString += '\n\n===== ${aux.title} =====\n${aux.text}';
    }
    for (final seg in delivered) {
      logString += '\n\n===== live: ${seg.segment.name} =====\n${seg.segment.text}';
    }
    // 导出的完整包写在 App 私有 logs/export/（持久目录，不是 tmp）：
    // 即使保存到本地或上传 WebDAV 失败，这份文件仍留在手机上，可以再导一次；
    // 也正因为它在，「清空滚动日志」不会让数据消失（#79）。
    final exportDir = Directory('$home/logs/export');
    await exportDir.create(recursive: true);
    final now = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    final stamp =
        '${now.year}${two(now.month)}${two(now.day)}'
        '_${two(now.hour)}${two(now.minute)}${two(now.second)}';
    final plain = File('${exportDir.path}/.FlClashTier_$stamp.log');
    await plain.safeWriteAsString(logString);
    // 2026-12-03：导出即压缩。日志是纯文本，实测 18.9 MB → 1.2 MB（≈16:1），
    // 上传时这是整条链路最慢的一步。流式压缩，不把 19 MB 整个读进内存。
    final gzFile = File('${exportDir.path}/FlClashTier_$stamp.log.gz');
    if (await gzFile.exists()) {
      await gzFile.safeDelete();
    }
    await plain.openRead().transform(gzip.encoder).pipe(gzFile.openWrite());
    await plain.safeDelete();
    await _pruneExportDir(exportDir);
    return _ExportArtifact(
      file: gzFile,
      segments: delivered,
      baseCursor: cursor,
    );
  }

  /// 导出包只留最近 10 份（约 10–15 MB），更旧的自动删除。
  Future<void> _pruneExportDir(Directory dir) async {
    try {
      final gzs = (await dir.list().toList())
          .whereType<File>()
          .where((f) => f.path.endsWith('.log.gz'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
      while (gzs.length > 10) {
        await gzs.removeAt(0).safeDelete();
      }
    } catch (_) {}
  }

  Future<void> _handleExport() async {
    final appLocalizations = context.appLocalizations;
    _ExportArtifact? artifact;
    String? savedName;
    var savedSize = 0;
    final res = await globalState.safeRun<bool>(() async {
      final built = await _buildExportFile();
      artifact = built;
      savedName = built.file.uri.pathSegments.last;
      savedSize = await built.file.length();
      final bytes = await built.file.readAsBytes();
      return await picker.saveFile('${utils.logFile}.gz', bytes) != null;
    }, title: appLocalizations.exportLogs);
    if (res != true || !mounted) return;
    // 真正交付成功（保存框返回了路径）才推进游标：取消/失败一律不动，
    // 下次导出还会带同一段 —— 宁可重复交付，不能漏行。
    await _commitExportCursor(artifact);
    await LogDeliveryManager.record(
      LogDeliveryRecord(
        kind: 'save',
        file: savedName ?? '',
        size: savedSize,
        at: DateTime.now(),
        ok: true,
      ),
    );
    unawaited(_refreshDelivery());
    if (!mounted) return;
    // 2026-12-03：成功后不再弹需要点「确定」的模态框（系统保存框已确认过一次），
    // 改用底部状态条，自动消失。2026-12-12：条上带文件名与大小 —— 用户要能找到它。
    context.showNotifier(
      '${appLocalizations.exportSuccess}：$savedName（${_fmtSize(savedSize)}）',
    );
    // 提示之后才清空本机日志，下一次导出只含新增内容（#79）。
    unawaited(coreController.resetLogs());
    _retainRecentMemoryLogs();
  }

  /// 分享导出包 —— 普通用户唯一可行的交付路径（不需要 WebDAV）。
  ///
  /// 成功判据是**原生真的拉起了分享面板**；对方是否收到拿不到回执，
  /// 所以记录里只写「已交给系统分享」，不写“对方已收到”。
  Future<void> _handleShare() async {
    final client = app;
    if (client == null) return;
    _ExportArtifact? artifact;
    String? name;
    var size = 0;
    final res = await globalState.safeRun<bool>(() async {
      final built = await _buildExportFile();
      artifact = built;
      name = built.file.uri.pathSegments.last;
      size = await built.file.length();
      final ok = await client.shareFile(
        path: built.file.path,
        mime: 'application/gzip',
      );
      await LogDeliveryManager.record(
        LogDeliveryRecord(
          kind: 'share',
          file: name ?? '',
          size: size,
          at: DateTime.now(),
          ok: ok,
          error: ok ? null : '分享面板未拉起',
        ),
      );
      if (!ok) {
        throw StateError('share sheet not started');
      }
      return true;
    }, title: '分享日志');
    unawaited(_refreshDelivery());
    if (res != true) return;
    await _commitExportCursor(artifact);
    if (!mounted) return;
    context.showNotifier('已交给系统分享：$name（${_fmtSize(size)}）');
    unawaited(coreController.resetLogs());
    _retainRecentMemoryLogs();
  }

  /// 导出并直接上传到备份里配置的 WebDAV（i3: /FlClashTier/logs/<文件名>.log.gz）。
  Future<void> _handleExportToWebDav() async {
    final appLocalizations = context.appLocalizations;
    final dav = ref.read(davSettingProvider);
    if (dav == null || dav.uri.trim().isEmpty || dav.user.trim().isEmpty) {
      context.showNotifier(appLocalizations.pleaseBindWebDAV);
      return;
    }
    _showProgressDialog(appLocalizations.uploadingLogs);
    var closed = false;
    void closeDialog() {
      if (closed) return;
      closed = true;
      final navigator = Navigator.of(context, rootNavigator: true);
      if (navigator.canPop()) {
        navigator.pop();
      }
    }

    try {
      final artifact = await _buildExportFile();
      final remote = _remoteLogName();
      final size = await artifact.file.length();
      await DAVClient(dav).uploadLog(artifact.file.path, remote);
      await _commitExportCursor(artifact);
      await LogDeliveryManager.record(
        LogDeliveryRecord(
          kind: 'upload',
          file: remote,
          size: size,
          at: DateTime.now(),
          ok: true,
        ),
      );
      unawaited(_refreshDelivery());
      closeDialog();
      if (!mounted) return;
      context.showNotifier(
        '${appLocalizations.uploadSuccess}：$remote（${_fmtSize(size)}）',
      );
      // 先提示上传成功，再清空本机日志（#79）：提示与清空分开，避免清理失败时
      // 用户看到「已清空」却不知道对端到底有没有收到。
      unawaited(coreController.resetLogs());
      _retainRecentMemoryLogs();
    } catch (e) {
      // 失败也入库：日志页据此显示「上次上传失败 + 重试」，
      // 不再只弹一次提示就没了（评审 P1，2026-12-12）。
      await LogDeliveryManager.record(
        LogDeliveryRecord(
          kind: 'upload',
          file: _remoteLogName(),
          size: 0,
          at: DateTime.now(),
          ok: false,
          error: '$e',
        ),
      );
      unawaited(_refreshDelivery());
      closeDialog();
      if (!mounted) return;
      final isNetwork = e is TimeoutException || e is SocketException;
      globalState.showMessage(
        title: appLocalizations.tip,
        message: TextSpan(
          text: isNetwork
              ? appLocalizations.networkUnreachable
              : appLocalizations.uploadFailed,
        ),
      );
    }
  }


  /// 交付成功后推进并落盘游标。失败只吞掉：游标落后最多导致下次重复交付，
  /// 不会丢数据 —— 这是选错了方向代价更小的那一边。
  Future<void> _commitExportCursor(_ExportArtifact? artifact) async {
    if (artifact == null) return;
    try {
      final next = advanceCursor(artifact.baseCursor, artifact.segments);
      await Preferences().setLogExportCursor(next.encode());
    } catch (_) {}
  }

  /// 远端文件名带时分：同一天可能导出多份（白天 / 夜间各一份），同名会互相覆盖。
  String _remoteLogName() {
    final now = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${appName}_${now.year}-${two(now.month)}-${two(now.day)}_'
        '${two(now.hour)}${two(now.minute)}.log.gz';
  }

  void _showProgressDialog(String text) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(
            children: [
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
              const SizedBox(width: 16),
              Expanded(child: Text(text)),
            ],
          ),
        ),
      ),
    );
  }

  /// 导出日志的文件头（2026-11-27 用户提出：日志必须自带版本）。
  ///
  /// 以前每份日志都要靠 patchLevel、某几条新增日志去反推「这是哪个版本」，
  /// 装错版本时会直接影响所有结论。这里把版本号、导出时间、页签、内存缓冲覆盖
  /// 范围写在最前面 —— 第一眼就知道「这份日志属于哪个 APK、哪一段、哪个来源」。
  String _buildExportHeader(
    List<Log> logs,
    String scopeName,
    List<_AuxLog> auxLogs,
    List<DeliveredSegment> live,
    ExportCursor cursor,
    String verbosity,
  ) {
    final info = globalState.packageInfo;
    final buffer = StringBuffer()
      ..writeln('===== FlClashTier log export =====')
      ..writeln('appVersion: ${info.fullVersion}')
      ..writeln('packageName: ${info.packageName}')
      ..writeln('exportedAt: ${DateTime.now().showFull}')
      ..writeln('scope: $scopeName')
      ..writeln(
        'platform: ${Platform.operatingSystem} ${Platform.operatingSystemVersion}',
      )
      // 行首时间始终是 UTC；这行记的是“日界/日包按哪个时区切”。
      ..writeln('tzOffset: ${_tzOffsetLabel()}')
      ..writeln('bufferEntries: ${logs.length}');
    if (logs.isNotEmpty) {
      buffer
        ..writeln('bufferFirst: ${logs.first.dateTime}')
        ..writeln('bufferLast: ${logs.last.dateTime}');
    }
    // 每个 aux 文件一行：bytes / lines / first / last。文件不存在就不写行，
    // 但体现在 auxCount 上 —— 「没有这个文件」与「文件是空的」不许混为一谈。
    buffer.writeln('auxCount: ${auxLogs.length}');
    for (final aux in auxLogs) {
      buffer.writeln(aux.summaryLine());
    }
    // 新分卷（logs/live/*）：0.9.45 起的结构化事实来源。与旧滚动文件并存 ——
    // 旧文件是尚未迁移的原始明细，分卷是事实 + incident 段；两边都要带上。
    buffer.writeln('logFormatVersion: 3');
    // 档位：导出的正文必须与这行一致（评审 P0-1 的反例是开关开而仍写 brief）。
    buffer.writeln('logVerbosity: $verbosity');
    // 游标：这份包从「上次成功交付之后」开始；没有游标时就是最近 12 h。
    // 研究侧靠 exportSince + cursorFrom 判断相邻两份包是否衔接，不必猜。
    buffer.writeln('exportSince: ${cursor.isEmpty ? 'last-12h' : 'cursor'}');
    for (final e in cursor.streams.entries) {
      buffer.writeln(
        'cursorFrom: ${e.key} ${e.value.seg} line=${e.value.line}',
      );
    }
    final unverified = live
        .where((d) => d.segment.unverified)
        .map((d) => d.segment.name)
        .toList(growable: false);
    if (unverified.isNotEmpty) {
      // 与 Go 日包同名字段：研究侧一眼区分“确实覆盖”与“无法判定”。
      buffer.writeln('unverifiedSegments: ${unverified.join(',')}');
    }
    buffer.writeln('liveCount: ${live.length}');
    for (final d in live) {
      final seg = d.segment;
      final (first, last) = seg.range;
      buffer.writeln(
        'live: ${seg.name} bytes=${seg.bytes} first=$first last=$last '
        'fromLine=${d.startLine}',
      );
    }
    buffer.writeln('===== end of header =====');
    return buffer.toString();
  }

  /// 读一个 aux 文件；不存在或读失败返回 null（与「存在但为空」区分）。
  Future<String?> _readAuxText(String name) async {
    try {
      final home = await appPath.homeDirPath;
      final file = File('$home/logs/$name');
      if (!await file.exists()) return null;
      return await file.readAsString();
    } catch (_) {
      return null;
    }
  }

  void updateLogsThrottler() {
    throttler.call(FunctionTag.logs, () {
      if (!mounted) {
        return;
      }
      final isEquality = logListEquality.equals(
        _logs,
        _logsStateNotifier.value.logs,
      );
      if (isEquality) {
        return;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _logsStateNotifier.value = _logsStateNotifier.value.copyWith(
            logs: _logs,
          );
        }
      });
    }, duration: commonDuration);
  }

  Widget _buildScopeBar(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          SegmentedButton<_LogScope>(
            segments: [
              ButtonSegment(
                value: _LogScope.zeroTier,
                label: Text(appLocalizations.zeroTier),
              ),
              ButtonSegment(
                value: _LogScope.other,
                label: Text(appLocalizations.other),
              ),
            ],
            selected: {_scope},
            showSelectedIcon: false,
            onSelectionChanged: (values) {
              setState(() => _scope = values.first);
            },
          ),
        ],
      ),
    );
  }

  List<Widget> _buildItems(
    BuildContext context,
    List<Log> logs,
    bool filterable,
  ) {
    return logs
        .map<Widget>(
          (log) => LogItem(
            key: Key('${log.dateTime}-${log.payload.hashCode}'),
            log: log,
            onClick: filterable
                ? (value) {
                    context.commonScaffoldState?.addKeyword(value);
                  }
                : null,
          ),
        )
        .separated(const Divider(height: 0))
        .toList();
  }

  Widget _buildList(
    BuildContext context, {
    required List<Log> logs,
    required bool autoScrollToEnd,
    required bool filterable,
  }) {
    final appLocalizations = context.appLocalizations;
    if (logs.isEmpty) {
      return NullStatus(
        illustration: const LogEmptyIllustration(),
        label: appLocalizations.nullTip(appLocalizations.logs),
      );
    }
    final items = _buildItems(context, logs, filterable);
    return Align(
      alignment: Alignment.topCenter,
      child: ScrollToEndBox(
        onCancelToEnd: () {
          _logsStateNotifier.value = _logsStateNotifier.value.copyWith(
            autoScrollToEnd: false,
          );
        },
        controller: _scrollController,
        enable: autoScrollToEnd,
        dataSource: logs,
        child: CommonScrollBar(
          controller: _scrollController,
          child: SuperListView.builder(
            physics: const NextClampingScrollPhysics(),
            reverse: true,
            shrinkWrap: true,
            controller: _scrollController,
            itemBuilder: (_, index) {
              return items[index];
            },
            itemCount: items.length,
          ),
        ),
      ),
    );
  }

  /// 交付状态条（2026-12-12）：上次成没成、什么时候；失败且是上传类时给重试。
  ///
  /// 为何不弹框：交付失败往往是“当时没网”，用户回到页面才关心；
  /// 一次性弹框看不到历史，也没法重试。
  Widget _buildDeliveryBar(BuildContext context) {
    final record = _lastDelivery;
    if (record == null) return const SizedBox.shrink();
    String two(int v) => v.toString().padLeft(2, '0');
    final time =
        '${record.at.year.toString().padLeft(4, '0')}-${two(record.at.month)}-'
        '${two(record.at.day)} ${two(record.at.hour)}:${two(record.at.minute)}';
    final canRetry = !record.ok && record.kind.contains('upload');
    final text = record.ok
        ? '上次交付：${record.file}（${_fmtSize(record.size)}）· $time'
        : '上次${_kindLabel(record.kind)}失败（$time）'
              '${record.error == null ? '' : '：${record.error}'}';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
      child: Row(
        children: [
          Icon(
            record.ok ? Icons.check_circle_outline : Icons.error_outline,
            size: 16,
            color: record.ok ? null : Theme.of(context).colorScheme.error,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.textTheme.bodySmall?.copyWith(
                color: record.ok ? null : Theme.of(context).colorScheme.error,
              ),
            ),
          ),
          if (canRetry)
            TextButton(onPressed: _retryDelivery, child: const Text('重试')),
        ],
      ),
    );
  }

  String _kindLabel(String kind) => switch (kind) {
    'share' => '分享',
    'save' => '导出',
    'archive-upload' => '日包上传',
    'auto-upload' => '自动上传',
    _ => '上传',
  };

  void _retryDelivery() {
    final record = _lastDelivery;
    if (record == null) return;
    if (record.kind == 'archive-upload') {
      unawaited(_handleArchiveToWebDav());
      return;
    }
    unawaited(_handleExportToWebDav());
  }

  @override
  Widget build(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    // 没配 WebDAV 就不现云按钮（评审 P0-3）：点了只说“请先绑定”是死路。
    final dav = ref.watch(davSettingProvider);
    final davReady =
        dav != null && dav.uri.trim().isNotEmpty && dav.user.trim().isNotEmpty;
    return CommonScaffold(
      onKeywordsUpdate: _onKeywordsUpdate,
      searchState: AppBarSearchState(onSearch: _onSearch),
      title: appLocalizations.logs,
      floatingActionButton: ValueListenableBuilder(
        valueListenable: _logsStateNotifier,
        builder: (_, state, _) {
          final autoScrollToEnd = state.autoScrollToEnd;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              FloatingActionButton.small(
                heroTag: 'delete_all_logs',
                tooltip: appLocalizations.deleteAllLogs,
                onPressed: _handleDeleteAllLogs,
                child: const Icon(Icons.delete_forever_outlined),
              ),
              const SizedBox(height: 12),
              if (davReady) ...[
                FloatingActionButton.small(
                  heroTag: 'archive_logs',
                  tooltip: appLocalizations.archiveLogs,
                  onPressed: _handleArchiveToWebDav,
                  child: const Icon(Icons.archive_outlined),
                ),
                const SizedBox(height: 12),
              ],
              FloatingActionButton.small(
                heroTag: 'export_logs',
                tooltip: appLocalizations.exportLogs,
                onPressed: _handleExport,
                child: const Icon(Icons.save_as_outlined),
              ),
              const SizedBox(height: 12),
              // 分享：普通用户唯一不需要配 WebDAV 的交付路径。
              if (app != null) ...[
                FloatingActionButton.small(
                  heroTag: 'share_logs',
                  tooltip: '分享',
                  onPressed: _handleShare,
                  child: const Icon(Icons.share_outlined),
                ),
                const SizedBox(height: 12),
              ],
              if (davReady) ...[
                FloatingActionButton.small(
                  heroTag: 'upload_logs',
                  tooltip: appLocalizations.uploadLogs,
                  onPressed: _handleExportToWebDav,
                  child: const Icon(Icons.cloud_upload_outlined),
                ),
                const SizedBox(height: 12),
              ],
              FadeRotationScaleBox(
                child: FloatingActionButton(
                  key: ValueKey(autoScrollToEnd),
                  onPressed: () {
                    _logsStateNotifier.value = _logsStateNotifier.value.copyWith(
                      autoScrollToEnd: !_logsStateNotifier.value.autoScrollToEnd,
                    );
                  },
                  child: autoScrollToEnd
                      ? const Icon(Icons.block)
                      : const Icon(Icons.vertical_align_top),
                ),
              ),
            ],
          );
        },
      ),
      body: Column(
        children: [
          _buildScopeBar(context),
          _buildDeliveryBar(context),
          Expanded(
            child: _scope == _LogScope.zeroTier
                ? ValueListenableBuilder<LogsState>(
                    valueListenable: _logsStateNotifier,
                    builder: (context, state, _) {
                      // ZeroTier 页签不套搜索过滤：它的价值就是「完整时间线」，
                      // 过滤后容易误判成「这段时间什么都没发生」。
                      return _buildList(
                        context,
                        logs: ref.watch(ztLogsProvider).list,
                        autoScrollToEnd: state.autoScrollToEnd,
                        filterable: false,
                      );
                    },
                  )
                : ValueListenableBuilder<LogsState>(
                    valueListenable: _logsStateNotifier,
                    builder: (context, state, _) {
                      return _buildList(
                        context,
                        logs: state.list,
                        autoScrollToEnd: state.autoScrollToEnd,
                        filterable: true,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// 一次默认导出的产物：文件 + 本次实际交付的分卷 + 基线游标。
/// 游标要等「保存成功 / 上传回读通过」才推进，所以三者必须一起传出去。
class _ExportArtifact {
  const _ExportArtifact({
    required this.file,
    required this.segments,
    required this.baseCursor,
  });

  final File file;
  final List<DeliveredSegment> segments;
  final ExportCursor baseCursor;
}

/// 文件大小的人读格式（MB，>100 取整）。
String _fmtSize(int bytes) {
  if (bytes <= 0) return '0 MB';
  final mib = bytes / (1 << 20);
  if (mib >= 100) return '${mib.round()} MB';
  return '${mib.toStringAsFixed(1)} MB';
}

/// 导出头里的时区标注：`+08:00 (480 min)`。
/// 日界/日包按它切，行首时间仍是 UTC（两者不许混为一谈）。
String _tzOffsetLabel() {
  final minutes = DateTime.now().timeZoneOffset.inMinutes;
  final abs = minutes.abs();
  final sign = minutes < 0 ? '-' : '+';
  String two(int v) => v.toString().padLeft(2, '0');
  return '$sign${two(abs ~/ 60)}:${two(abs % 60)} ($minutes min)';
}

/// 一个被导出的 aux 文件：名字、区块标题、正文，以及由正文扫描出的覆盖范围。
/// 头部的 `bytes / lines / first / last` 全部来自这里，取不到就写 `-`，不编造。
class _AuxLog {
  _AuxLog(this.name, this.title, this.text);

  final String name;
  final String title;
  final String text;

  late final (String, String) _range = _scanRange();

  String summaryLine() =>
      'aux: $name bytes=${utf8.encode(text).length} '
      'lines=${const LineSplitter().convert(text).length} '
      'first=${_range.$1} last=${_range.$2}';

  /// 首/末条时间戳：zt-events / datapath 行首是 `YYYY-MM-DD HH:MM:SSZ`，
  /// app-diag 是 JSON 里的 `"t":"..."`。
  (String, String) _scanRange() {
    String? first;
    String? last;
    for (final line in const LineSplitter().convert(text)) {
      final ts = _timestampOf(line);
      if (ts == null) continue;
      first ??= ts;
      last = ts;
    }
    return (first ?? '-', last ?? '-');
  }

  String? _timestampOf(String line) {
    final linePrefix = RegExp(
      r'^(\d{4}-\d{2}-\d{2}[ T]\d{2}:\d{2}:\d{2}(?:\.\d+)?(?:Z|[+-]\d{2}:?\d{2})?)',
    ).firstMatch(line);
    if (linePrefix != null) return linePrefix.group(1);
    final jsonTs = RegExp(r'"t"\s*:\s*"([^"]+)"').firstMatch(line);
    return jsonTs?.group(1);
  }
}

class LogItem extends StatelessWidget {
  final Log log;
  final Function(String)? onClick;

  const LogItem({super.key, required this.log, this.onClick});

  @override
  Widget build(BuildContext context) {
    return ListItem(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      onTap: () {},
      title: SelectableText(
        log.payload,
        style: context.textTheme.bodyLarge?.copyWith(
          color: log.logLevel.color(context),
        ),
      ),
      subtitle: Column(
        children: [
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              CommonChip(
                onPressed: () {
                  if (onClick == null) return;
                  onClick!(log.logLevel.name);
                },
                label: log.logLevel.name,
              ),
              Text(
                log.dateTime,
                style: context.textTheme.bodySmall?.copyWith(
                  color: context.colorScheme.onSurface.opacity80,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}