import 'dart:async';
import 'dart:io';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/l10n/l10n.dart';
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

import 'tools/log_settings_page.dart';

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
        content: Text(appLocalizations.logDeleteAllConfirmDetail),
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
  /// 构建逻辑已抽到 `common/log_export.dart:buildArchive`（可测）。
  /// 与手动上传刻意分开：范围是整天、exportTrigger=archive，且**不删 live、
  /// 不动内存缓冲、不推进游标** —— 归档成功不代表实时证据可以清理。
  Future<File?> _buildArchiveFile(DateTime dayUtc) async {
    final info = globalState.packageInfo;
    return buildArchive(
      homeDir: await appPath.homeDirPath,
      localDay: dayUtc,
      offsetMin: DateTime.now().timeZoneOffset.inMinutes,
      verbosity: await Preferences().getLogVerbosity(),
      appVersion: info.fullVersion,
      packageName: info.packageName,
      platform:
          '${Platform.operatingSystem} ${Platform.operatingSystemVersion}',
      exportedAt: DateTime.now(),
    );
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

  /// 默认导出：构建逻辑在 `common/log_export.dart:buildExport`（可测），
  /// 这里只负责把“当前上下文”翻译成请求，并把结果（含基线游标）交给 UI 层。
  Future<ExportResult> _buildExportFile() async {
    final now = DateTime.now();
    final info = globalState.packageInfo;
    final home = await appPath.homeDirPath;
    final toUtc = now.toUtc();
    final aux = <ExportAux>[];
    for (final entry in const [
      ('zt-events.log', 'ZT events log'),
      ('zt-events.log.1', 'ZT events log (prev)'),
      ('app-diag.log', 'App/network diag snapshots'),
    ]) {
      final text = await _readAuxText(entry.$1);
      if (text != null) {
        aux.add(ExportAux(entry.$1, entry.$2, text));
      }
    }
    return buildExport(
      ExportRequest(
        homeDir: home,
        scopeName: _scope == _LogScope.zeroTier ? 'zeroTier' : 'other',
        bufferLogs: _currentLogs,
        aux: aux,
        fromUtc: toUtc.subtract(const Duration(hours: 12)),
        toUtc: toUtc,
        offsetMin: now.timeZoneOffset.inMinutes,
        verbosity: await Preferences().getLogVerbosity(),
        appVersion: info.fullVersion,
        packageName: info.packageName,
        platform:
            '${Platform.operatingSystem} ${Platform.operatingSystemVersion}',
        exportedAt: now,
        cursor: ExportCursor.decode(await Preferences().getLogExportCursor()),
      ),
    );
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
    final appLocalizations = context.appLocalizations;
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
          error: ok ? null : appLocalizations.shareSheetNotStarted,
        ),
      );
      if (!ok) {
        throw StateError('share sheet not started');
      }
      return true;
    }, title: appLocalizations.shareLogsTitle);
    unawaited(_refreshDelivery());
    if (res != true) return;
    await _commitExportCursor(artifact);
    if (!mounted) return;
    context.showNotifier(
      appLocalizations.logSharedToSystem(name ?? '', _fmtSize(size)),
    );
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
    final appLocalizations = context.appLocalizations;
    final record = _lastDelivery;
    if (record == null) return const SizedBox.shrink();
    String two(int v) => v.toString().padLeft(2, '0');
    final time =
        '${record.at.year.toString().padLeft(4, '0')}-${two(record.at.month)}-'
        '${two(record.at.day)} ${two(record.at.hour)}:${two(record.at.minute)}';
    final canRetry = !record.ok && record.kind.contains('upload');
    final text = record.ok
        ? appLocalizations.lastDelivery(
            record.file,
            _fmtSize(record.size),
            time,
          )
        : '${appLocalizations.lastDeliveryFailed(_kindLabel(appLocalizations, record.kind), time)}'
              '${record.error == null ? '' : appLocalizations.lastDeliveryError(record.error!)}';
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
            TextButton(
              onPressed: _retryDelivery,
              child: Text(appLocalizations.retry),
            ),
        ],
      ),
    );
  }

  String _kindLabel(AppLocalizations appLocalizations, String kind) =>
      switch (kind) {
        'share' => appLocalizations.share,
        'save' => appLocalizations.exportText,
        'archive-upload' => appLocalizations.dayArchiveUpload,
        'auto-upload' => appLocalizations.autoUpload,
        _ => appLocalizations.upload,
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
      actions: [
        IconButton(
          tooltip: appLocalizations.logSettings,
          icon: const Icon(Icons.tune),
          onPressed: () {
            showExtend(
              context,
              props: const ExtendProps(blur: false, forceFull: true),
              builder: (_) => const LogSettingsPage(),
            );
          },
        ),
      ],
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
                  tooltip: appLocalizations.share,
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

typedef _ExportArtifact = ExportResult;

String _fmtSize(int bytes) {
  if (bytes <= 0) return '0 MB';
  final mib = bytes / (1 << 20);
  if (mib >= 100) return '${mib.round()} MB';
  return '${mib.toStringAsFixed(1)} MB';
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