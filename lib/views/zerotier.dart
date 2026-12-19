import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/core.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/network_state.dart';
import 'package:fl_clash/providers/network.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/views/logs.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

class ZeroTierView extends ConsumerStatefulWidget {
  const ZeroTierView({super.key});

  @override
  ConsumerState<ZeroTierView> createState() => _ZeroTierViewState();
}

class _ZeroTierViewState extends ConsumerState<ZeroTierView> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  String _status = '';
  String _savedNwid = '';
  bool _enabled = true;
  Timer? _pollTimer;

  static final _validNWID = RegExp(r'^[0-9a-fA-F]{16}$');

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocusChange);
    _load();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(networkStateProvider.notifier).refreshNow());
    });
    _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!mounted) return;
      unawaited(ref.read(networkStateProvider.notifier).refreshNow());
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _focus.removeListener(_onFocusChange);
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<File> _configFile() async {
    final dir = await appPath.homeDirPath;
    return File(p.join(dir, 'zerotier.json'));
  }

  Future<void> _load() async {
    var nwid = '';
    var enabled = true;
    try {
      final file = await _configFile();
      if (await file.exists()) {
        final json =
            jsonDecode(await file.readAsString()) as Map<String, dynamic>;
        nwid = ((json['network-id'] as String?) ?? '').trim();
        final raw = json['enabled'];
        enabled = raw is bool ? raw : true;
      }
    } catch (_) {
      // 文件缺失/损坏 → 视为未配置
    }
    _controller.text = nwid;
    _savedNwid = nwid;
    _enabled = enabled;
    _status = '';
    if (mounted) setState(() {});
  }

  void _onFocusChange() {
    if (!_focus.hasFocus) _save(_controller.text);
  }

  Future<void> _save(String value) async {
    final appLocalizations = currentAppLocalizations;
    final nwid = value.trim();
    if (nwid == _savedNwid) return;
    if (nwid.isNotEmpty && !_validNWID.hasMatch(nwid)) {
      setState(() {
        _status = appLocalizations.zeroTierStatusInvalid(nwid.length);
      });
      return;
    }
    final ok = await coreController.setZeroTierConfig(networkId: nwid);
    if (!mounted) return;
    if (ok) {
      setState(() {
        _savedNwid = nwid;
        _status = '';
      });
      context.showNotifier(appLocalizations.savedNextVpnStart);
      unawaited(ref.read(networkStateProvider.notifier).refreshNow());
    } else {
      setState(() {
        _status = appLocalizations.zeroTierStatusSaveFailed;
      });
    }
  }

  Future<void> _setEnabled(bool value) async {
    await ref
        .read(networkStateProvider.notifier)
        .setExitEnabled(zerotier: true, enabled: value);
    if (!mounted) return;
    setState(() {
      _enabled = value;
    });
  }

  void _openRealtime() {
    Navigator.of(context).maybePop();
    ref.read(currentPageLabelProvider.notifier).toPage(PageLabel.network);
  }

  void _openLogs() {
    showExtend(
      context,
      props: const ExtendProps(blur: false, forceFull: true),
      builder: (_) => const LogsView(),
    );
  }

  FeatureEffectTiming? _pendingTiming({
    required bool vpnActive,
    required String liveId,
  }) {
    if (_savedNwid.isEmpty || !_enabled) return null;
    if (!vpnActive) return FeatureEffectTiming.nextVpnStart;
    if (liveId.isNotEmpty && liveId != _savedNwid) {
      return FeatureEffectTiming.restartVpn;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    final theme = Theme.of(context);
    final networkState = ref.watch(networkStateProvider);
    final liveId = networkState.networkId.trim();
    final vpnActive =
        networkState.vpn == VpnStatus.on ||
        networkState.vpn == VpnStatus.connecting;
    final enabled = _enabled && _savedNwid.isNotEmpty;
    final pendingTiming = _pendingTiming(vpnActive: vpnActive, liveId: liveId);
    return BaseScaffold(
      title: appLocalizations.zeroTierGroup,
      body: RefreshIndicator(
        onRefresh: () => ref.read(networkStateProvider.notifier).refreshNow(),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: _ZeroTierStatusCard(
                state: networkState,
                savedNwid: _savedNwid,
                enabled: enabled,
                onEnabledChanged: _savedNwid.isEmpty ? null : _setEnabled,
              ),
            ),
            ListTile(
              leading: const Icon(Icons.speed),
              title: Text(appLocalizations.zeroTierViewRealtime),
              trailing: const Icon(Icons.chevron_right),
              onTap: _openRealtime,
            ),
            const Divider(height: 0),
            ListTile(
              leading: const Icon(Icons.article),
              title: Text(appLocalizations.zeroTierViewLogs),
              trailing: const Icon(Icons.chevron_right),
              onTap: _openLogs,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
              child: Text(
                appLocalizations.networkConfig,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: context.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                appLocalizations.zeroTierIntro,
                style: theme.textTheme.bodySmall,
              ),
            ),
            ListTile(
              title: const Text('ZeroTier Network ID'),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Focus(
                    focusNode: _focus,
                    child: TextField(
                      controller: _controller,
                      onChanged: (_) {
                        if (_status.isNotEmpty) {
                          setState(() {
                            _status = '';
                          });
                        }
                      },
                      decoration: InputDecoration(
                        hintText: appLocalizations.zeroTierNetworkIdHint,
                        isDense: true,
                        border: const OutlineInputBorder(),
                      ),
                      style: theme.textTheme.bodyMedium,
                      textInputAction: TextInputAction.done,
                      onSubmitted: _save,
                      onEditingComplete: () => _save(_controller.text),
                      onTapOutside: (_) => _focus.unfocus(),
                    ),
                  ),
                  if (pendingTiming != null) ...[
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: EffectTimingBadge(timing: pendingTiming),
                    ),
                  ],
                  if (_status.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      _status,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: context.colorScheme.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Divider(height: 0),
            ExpansionTile(
              title: Text(appLocalizations.zeroTierGuideTitle),
              childrenPadding: const EdgeInsets.only(bottom: 12),
              children: [
                _StepText(appLocalizations.zeroTierStep1),
                _StepText(appLocalizations.zeroTierStep2),
                _StepText(appLocalizations.zeroTierStep3),
                _StepText(appLocalizations.zeroTierStep4),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ZeroTierStatusCard extends StatelessWidget {
  final NetworkState state;
  final String savedNwid;
  final bool enabled;
  final ValueChanged<bool>? onEnabledChanged;

  const _ZeroTierStatusCard({
    required this.state,
    required this.savedNwid,
    required this.enabled,
    required this.onEnabledChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final scheme = context.colorScheme;
    final textTheme = context.textTheme;
    final exit = state.zerotier;
    final vpnActive =
        state.vpn == VpnStatus.on || state.vpn == VpnStatus.connecting;
    final lines = <String>[];
    late String badge;
    late Color tone;
    if (savedNwid.isEmpty) {
      badge = l10n.zeroTierUnconfigured;
      tone = scheme.outline;
      lines.add(l10n.zeroTierStatusUnconfigured);
    } else if (!enabled) {
      badge = l10n.networkNotEnabled;
      tone = scheme.tertiary;
      lines.add(l10n.zeroTierStatusDisabled(savedNwid));
      lines.add(l10n.networkZtDisabledLine);
    } else if (!vpnActive) {
      badge = l10n.networkStopped;
      tone = scheme.outline;
      lines.add(l10n.zeroTierStatusWaitingVpn(savedNwid));
    } else {
      switch (exit.status) {
        case ExitRunStatus.starting:
          badge = l10n.networkStarting;
          tone = scheme.tertiary;
          lines.add(l10n.networkZtStarting);
        case ExitRunStatus.notEnabled:
          badge = l10n.networkNotEnabled;
          tone = scheme.tertiary;
          lines.add(l10n.networkZtDisabledLine);
        case ExitRunStatus.error:
          badge = l10n.networkStartFailed;
          tone = scheme.error;
        case ExitRunStatus.stopped:
          badge = l10n.networkStopped;
          tone = scheme.outline;
        case ExitRunStatus.running:
          final ip = state.ztIp;
          if (state.linkHealth == LinkHealth.stalled) {
            badge = l10n.networkLinkDown;
            tone = scheme.error;
            if (state.silentForMs != null && state.wireTxSinceRx != null) {
              lines.add(
                l10n.networkZtLinkStalled(
                  (state.silentForMs! / 1000).round(),
                  state.wireTxSinceRx!,
                ),
              );
            }
            if (state.selfHealCount != null &&
                state.selfHealCount! >= state.selfHealMax) {
              lines.add(l10n.networkZtHealExhausted);
            }
          } else if (state.linkHealth == LinkHealth.rebuilding &&
              state.selfHealCount != null) {
            badge = l10n.networkStarting;
            tone = scheme.tertiary;
            lines.add(
              l10n.networkZtRebuilding(state.selfHealCount!, state.selfHealMax),
            );
          } else if (ip == null || ip.isEmpty) {
            badge = l10n.networkWaitingConfig;
            tone = scheme.tertiary;
            final id = state.networkId.isNotEmpty
                ? state.networkId
                : savedNwid;
            lines.add(l10n.networkZtWaitingIp(_shortHex(id)));
            lines.add(l10n.networkZtWaitingHint);
          } else {
            badge = l10n.networkRunning;
            tone = scheme.primary;
          }
          if (ip != null && ip.isNotEmpty) {
            final node = state.nodeAddress.isEmpty ? '—' : state.nodeAddress;
            lines.add(l10n.zeroTierNodeSummary(node, ip));
            final id = state.networkId.isNotEmpty
                ? state.networkId
                : savedNwid;
            final peers = state.peersTotal ?? state.peers?.length;
            lines.add(l10n.zeroTierNetworkSummary(id, peers ?? '—'));
            final trafficLine = exit.trafficLine;
            if (trafficLine != null && trafficLine.isNotEmpty) {
              lines.add(trafficLine);
            }
          }
      }
    }
    final lastError = state.lastError;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.circle, size: 10, color: tone),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    badge,
                    style: textTheme.titleMedium?.copyWith(color: tone),
                  ),
                ),
              ],
            ),
            if (lines.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6, right: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final line in lines)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text(
                          line,
                          style: textTheme.bodySmall?.copyWith(
                            color: scheme.outline,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            if (lastError != null)
              Padding(
                padding: const EdgeInsets.only(top: 4, right: 8),
                child: Text(
                  l10n.networkStartFailedWithError(lastError),
                  style: textTheme.bodySmall?.copyWith(color: scheme.error),
                ),
              ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.zeroTierEnableLabel,
                    style: textTheme.bodyMedium,
                  ),
                ),
                Switch(
                  value: enabled,
                  onChanged: onEnabledChanged,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String _shortHex(String value) {
  if (value.length <= 12) return value;
  return '${value.substring(0, 12)}…';
}

class _StepText extends StatelessWidget {
  const _StepText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Text(text, style: Theme.of(context).textTheme.bodySmall),
    );
  }
}
