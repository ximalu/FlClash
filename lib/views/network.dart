import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/network_state.dart';
import 'package:fl_clash/providers/network.dart';
import 'package:fl_clash/providers/state.dart';
import 'package:fl_clash/providers/ui_schema.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/ui_cards.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 静态原型：数据全部来自 providers/network.dart 的演示实现。
///
/// 界面规范：kb/projects/flclashtier/network-ui-states.md
/// 状态模型：kb/projects/flclashtier/network-state-model.md
///
/// 本页只消费 NetworkState，不读 core（原则 P4）。
/// 文案已 l10n 化。0.9.17 起 S0–S7 演示场景、原型横幅、调试切换菜单
/// 与全部假数据行都已删除——它们对真实用户是负价值（假数据会被当真）。
class NetworkView extends ConsumerWidget {
  const NetworkView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.appLocalizations;
    final state = ref.watch(networkStateProvider);
    final uiState = deriveUiState(state);
    // schema 插拔点：ui.json 里有 network 页就用 schema 渲，否则走下面的原生布局。
    final page = ref.watch(uiSchemaProvider).value?.schema.page('network');
    if (page != null) {
      return CommonScaffold(
        title: l10n.network,
        body: RefreshIndicator(
          onRefresh: () => ref.read(networkStateProvider.notifier).retest(),
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              UiPageBody(
                page: page,
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
              ),
            ],
          ),
        ),
      );
    }
    return CommonScaffold(
      title: l10n.network,
      // 手动刷新改为下拉：常驻的刷新图标是冗余入口（探针本身已经是
      // 10s 周期任务），下拉是列表页更自然的手势。
      body: RefreshIndicator(
        onRefresh: () => ref.read(networkStateProvider.notifier).retest(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
          children: [
          _SectionTitle(l10n.networkVpnService),
          _ServiceCard(state: state),
          const SizedBox(height: 24),
          _SectionTitle(l10n.networkExits),
          _ExitCard(
            state: state,
            exit: state.mihomo,
            uiState: uiState,
            isZeroTier: false,
          ),
          const SizedBox(height: 8),
          _ExitCard(
            state: state,
            exit: state.zerotier,
            uiState: uiState,
            isZeroTier: true,
          ),
          const SizedBox(height: 24),
          _SectionTitle(l10n.networkProbes),
          _ProbeCard(state: state),
          const SizedBox(height: 24),
          _PeersCard(state: state),
          const SizedBox(height: 8),
          _DiagnosticsCard(state: state),
          ],
        ),
      ),
    );
  }
}

/// 公开卡片：给 lib/ui/ui_cards.dart 的 schema 注册表引用。
/// 内部实现仍是本文件的私有组件，这里只负责把 state 取出来。
class NetworkServiceCard extends ConsumerWidget {
  const NetworkServiceCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _ServiceCard(state: ref.watch(networkStateProvider));
  }
}

class NetworkExitCard extends ConsumerWidget {
  final bool zerotier;

  const NetworkExitCard({super.key, required this.zerotier});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(networkStateProvider);
    return _ExitCard(
      state: state,
      exit: zerotier ? state.zerotier : state.mihomo,
      uiState: deriveUiState(state),
      isZeroTier: zerotier,
    );
  }
}

class NetworkProbesCard extends ConsumerWidget {
  const NetworkProbesCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _ProbeCard(state: ref.watch(networkStateProvider));
  }
}

class NetworkPeersCard extends ConsumerWidget {
  const NetworkPeersCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _PeersCard(state: ref.watch(networkStateProvider));
  }
}

class NetworkDiagnosticsCard extends ConsumerWidget {
  const NetworkDiagnosticsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _DiagnosticsCard(state: ref.watch(networkStateProvider));
  }
}

void _snack(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), duration: const Duration(seconds: 3)),
  );
}


enum _Tone { pass, warn, error, neutral }

Color _toneColor(BuildContext context, _Tone tone) {
  final scheme = context.colorScheme;
  switch (tone) {
    case _Tone.pass:
      return scheme.primary;
    case _Tone.warn:
      return scheme.tertiary;
    case _Tone.error:
      return scheme.error;
    case _Tone.neutral:
      return scheme.outline;
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: context.textTheme.titleSmall?.copyWith(
          color: context.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final _Tone tone;

  const _Badge({required this.text, required this.tone});

  @override
  Widget build(BuildContext context) {
    final color = _toneColor(context, tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: color.withAlpha(120)),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.textTheme.labelSmall?.copyWith(color: color),
      ),
    );
  }
}

class _ServiceCard extends ConsumerWidget {
  final NetworkState state;

  const _ServiceCard({required this.state});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.appLocalizations;
    final scheme = context.colorScheme;
    // 开关读**运行态** isStartProvider（SetupAction 的唯一状态机），
    // 不读 coreStatus：后者只在 CoreAction 启停时写，拿它当开关值会得到
    // 「永远停在旧值、点了不动」（0.9.9 实机问题）。
    final on = ref.watch(isStartProvider);
    final subtitle = on
        ? l10n.networkServiceConnected(state.enabledExitCount)
        : l10n.networkServiceOff;
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        title: Text(l10n.networkVpnService),
        subtitle: Text(
          subtitle,
          style: context.textTheme.bodySmall?.copyWith(color: scheme.outline),
        ),
        trailing: Switch(
          value: on,
          onChanged: (want) async {
            final result = await ref
                .read(networkStateProvider.notifier)
                .setServiceEnabled(want);
            if (!context.mounted) return;
            switch (result) {
              case ServiceToggleResult.ok:
                break;
              case ServiceToggleResult.noExit:
                _snack(context, l10n.networkNoExitEnabled);
              case ServiceToggleResult.notEffective:
                // 别再冒充「出口没开」：这次是调用了但运行态没到位。
                // 能拿到 core 的 lastError 就带上，拿不到就给通用说明。
                final reason =
                    ref.read(networkStateProvider).lastError ?? '';
                _snack(
                  context,
                  l10n.networkServiceNotEffective(
                    reason.isEmpty ? l10n.networkServiceNotEffectiveNoReason : reason,
                  ),
                );
            }
          },
        ),
      ),
    );
  }
}

class _ExitBadgeData {
  final String text;
  final _Tone tone;

  const _ExitBadgeData(this.text, this.tone);
}

_ExitBadgeData _badgeFor({
  required BuildContext context,
  required ExitState exit,
  required NetworkUiState uiState,
  required bool isZeroTier,
}) {
  final l10n = context.appLocalizations;
  if (uiState == NetworkUiState.s0VpnOff) {
    return _ExitBadgeData(l10n.networkStopped, _Tone.neutral);
  }
  switch (exit.status) {
    case ExitRunStatus.error:
      return _ExitBadgeData(l10n.networkStartFailed, _Tone.error);
    case ExitRunStatus.notEnabled:
      return _ExitBadgeData(l10n.networkNotEnabled, _Tone.warn);
    case ExitRunStatus.starting:
      return _ExitBadgeData(l10n.networkStarting, _Tone.warn);
    case ExitRunStatus.stopped:
      return _ExitBadgeData(l10n.networkStopped, _Tone.neutral);
    case ExitRunStatus.running:
      if (!isZeroTier) {
        return _ExitBadgeData(l10n.networkRunning, _Tone.pass);
      }
      if (uiState == NetworkUiState.s2LinkStalled) {
        return _ExitBadgeData(l10n.networkLinkDown, _Tone.error);
      }
      if (uiState == NetworkUiState.s3WaitingConfig) {
        return _ExitBadgeData(l10n.networkWaitingConfig, _Tone.warn);
      }
      return _ExitBadgeData(l10n.networkRunning, _Tone.pass);
  }
}

/// 对端副行：版本 · 角色（· 最后收包在 N 分钟前，只在超过 1 分钟时显示）。
String _peerDetail(BuildContext context, PeerInfo peer) {
  final parts = <String>[];
  if (peer.version.isNotEmpty) {
    parts.add('v${peer.version}');
  }
  if (peer.role.isNotEmpty) {
    parts.add(peer.role);
  }
  final lastRx = peer.lastReceiveAtMs;
  if (lastRx != null && lastRx > 0) {
    final ageMs = DateTime.now().millisecondsSinceEpoch - lastRx;
    if (ageMs >= 60000) {
      parts.add(
        context.appLocalizations.networkPeerStale((ageMs / 60000).round()),
      );
    }
  }
  return parts.join(' · ');
}

String? _disabledReason({
  required BuildContext context,
  required ExitState exit,
  required NetworkUiState uiState,
  required bool isZeroTier,
}) {
  final l10n = context.appLocalizations;
  final vpnOff = uiState == NetworkUiState.s0VpnOff;
  // 2026-11-26 用户要求：删掉出口卡里的「重启 VPN 后生效」两行。
  // 出口本来就只能随 VPN 起停；运行中开关置灰就够，不再额外解释。
  //
  // 2026-12-03：mihomo 卡片的开关语义/文案**留给 #81（v2 代理卡）统一定**，
  // 这里不再单独打补丁（用户明确不要临时方案）。
  if (!vpnOff) {
    return null;
  }
  if (exit.switchDisabledReason != null) {
    return l10n.networkProxyLifecycleNote;
  }
  return null;
}

class _ExitCard extends ConsumerWidget {
  final NetworkState state;
  final ExitState exit;
  final NetworkUiState uiState;
  final bool isZeroTier;

  const _ExitCard({
    required this.state,
    required this.exit,
    required this.uiState,
    required this.isZeroTier,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.appLocalizations;
    final scheme = context.colorScheme;
    final textTheme = context.textTheme;
    final badge = _badgeFor(
      context: context,
      exit: exit,
      uiState: uiState,
      isZeroTier: isZeroTier,
    );
    final disabledReason = _disabledReason(
      context: context,
      exit: exit,
      uiState: uiState,
      isZeroTier: isZeroTier,
    );
    final vpnOff = uiState == NetworkUiState.s0VpnOff;
    final title =
        isZeroTier ? l10n.networkVirtualNetwork : l10n.networkProxy;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleMedium,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _Badge(text: badge.text, tone: badge.tone),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        exit.subtitle,
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.outline,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: exit.enabled,
                  onChanged: disabledReason == null
                      ? (value) => ref
                          .read(networkStateProvider.notifier)
                          .setExitEnabled(
                            zerotier: isZeroTier,
                            enabled: value,
                          )
                      : null,
                ),
              ],
            ),
            for (final line in exit.lines.take(2))
              Padding(
                padding: const EdgeInsets.only(top: 6, right: 8),
                child: Text(line, style: textTheme.bodySmall),
              ),
            if (exit.trafficLine != null && exit.trafficLine!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6, right: 8),
                child: Row(
                  children: [
                    Icon(Icons.swap_vert, size: 14, color: scheme.outline),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        exit.trafficLine!,
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.outline,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (isZeroTier)
              Padding(
                padding: const EdgeInsets.only(top: 6, right: 8),
                child: Text(
                  // 运行中改的只是「下次启动」的偏好，本次运行不受影响。
                  vpnOff
                      ? l10n.networkIntentKept
                      : l10n.networkChangeTakesEffectNextStart,
                  style: textTheme.bodySmall?.copyWith(color: scheme.outline),
                ),
              ),
            if (isZeroTier && (state.lastError?.isNotEmpty ?? false))
              Padding(
                padding: const EdgeInsets.only(top: 6, right: 8),
                child: Text(
                  // A3：失败原因不再只藏在诊断里（完整原文仍进诊断）。
                  l10n.networkStartFailedWithError(state.lastError!),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(color: scheme.error),
                ),
              ),
            if (disabledReason != null)
              Padding(
                padding: const EdgeInsets.only(top: 8, right: 8),
                child: Row(
                  children: [
                    Icon(
                      Icons.lock_outline,
                      size: 13,
                      color: scheme.outline,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        disabledReason,
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.outline,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 恢复时长短于这个值（毫秒）不显示「上一次超时」——瞬断不算一次超时。
const int _minOutageToShowMs = 5000;

int _secondsBetween(int sinceMs, int nowMs) {
  final diff = nowMs - sinceMs;
  return diff <= 0 ? 0 : diff ~/ 1000;
}

class _ProbeRow extends StatelessWidget {
  final ProbeEntry entry;
  final VoidCallback? onTap;

  const _ProbeRow({required this.entry, this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final scheme = context.colorScheme;
    final textTheme = context.textTheme;
    final result = entry.result;
    // 颜色走迟滞后的档位（单次失败不改色），演示数据没有 health 就现推。
    final health = entry.health ??
        (result == null
            ? ProbeHealth.unknown
            : deriveProbeHealth(ProbeHealth.unknown, result));
    final _Tone tone = switch (health) {
      ProbeHealth.ok => _Tone.pass,
      ProbeHealth.degraded => _Tone.warn,
      ProbeHealth.down => _Tone.error,
      ProbeHealth.unknown => _Tone.neutral,
    };
    final String head;
    if (result == null) {
      head = '—';
    } else if (result.ok) {
      head = result.rttMs == null ? '✓' : '✓ ${result.rttMs} ms';
    } else {
      head = '✗ ${l10n.networkProbeTimeout}';
    }
    final rate = result == null
        ? '—'
        : l10n.networkProbeRate(result.successCount, result.windowCount);
    // 时间信息：正常时「N 秒前检测」，超时中先写「已超时 X 秒」，
    // 恢复后补一条「上一次超时维持 X 秒」（短抖动不显示）。
    final timing = <String>[];
    if (result != null && result.checkedAtMs != null) {
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final failingSince = result.firstFailureAtMs;
      if (failingSince != null) {
        timing.add(
          l10n.networkProbeTimedOutFor(_secondsBetween(failingSince, nowMs)),
        );
      }
      timing.add(
        l10n.networkProbeAgoSeconds(_secondsBetween(result.checkedAtMs!, nowMs)),
      );
      final lastOutageMs = result.lastOutageMs;
      if (failingSince == null &&
          lastOutageMs != null &&
          lastOutageMs >= _minOutageToShowMs) {
        timing.add(l10n.networkProbeLastOutage((lastOutageMs / 1000).round()));
      }
    }

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(entry.target.name, style: textTheme.bodyMedium),
                  Text(
                    entry.target.endpoint,
                    style: textTheme.bodySmall?.copyWith(color: scheme.outline),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  head,
                  style: textTheme.labelLarge?.copyWith(
                    color: _toneColor(context, tone),
                  ),
                ),
                Text(
                  rate,
                  style: textTheme.labelSmall?.copyWith(color: scheme.outline),
                ),
                if (timing.isNotEmpty)
                  Text(
                    timing.join(' · '),
                    style: textTheme.labelSmall?.copyWith(
                      color: scheme.outlineVariant,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ProbeCard extends ConsumerWidget {
  final NetworkState state;

  const _ProbeCard({required this.state});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.appLocalizations;
    final scheme = context.colorScheme;
    final textTheme = context.textTheme;
    final editContext = _ProbeEditContext(
      suggestions: state.ztNeighborIps,
      defaultPort: ref.read(networkStateProvider.notifier).lastProbePort,
    );
    if (state.probes.isEmpty) {
      return Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.networkNoProbeTargets, style: textTheme.bodyMedium),
              const SizedBox(height: 4),
              Text(
                l10n.networkProbeHint,
                style: textTheme.bodySmall?.copyWith(color: scheme.outline),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => _showProbeDialog(context, ref, edit: editContext),
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(l10n.networkAddProbe),
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (state.probesGated) {
      // 这张卡的语义是「组网连通性」（2026-12-03 定，整卡门控、不拆分公网探测）。
      // 组网未运行时不做探测：Socket.connect 会经 TUN → pump → mihomo 被代理
      // 在本地接受，给出 1 ms 的假阳性，比不显示更糟（#86）。
      return Card(
        margin: EdgeInsets.zero,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  l10n.networkProbeZtNotRunning,
                  style: textTheme.bodyMedium?.copyWith(color: scheme.outline),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 16, 0),
              child: Row(
                children: [
                  TextButton.icon(
                    onPressed: () =>
                        _showProbeDialog(context, ref, edit: editContext),
                    icon: const Icon(Icons.add, size: 18),
                    label: Text(l10n.networkAddProbe),
                  ),
                  const Spacer(),
                  Text(
                    l10n.networkNotChecked,
                    style: textTheme.labelSmall?.copyWith(color: scheme.outline),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    final checkedAgo = state.checkedAgoSec;
    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < state.probes.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16),
            _ProbeRow(
              entry: state.probes[i],
              onTap: () => _showProbeDialog(
                context,
                ref,
                target: state.probes[i].target,
                edit: editContext,
              ),
            ),
          ],
          const Divider(height: 1, indent: 16, endIndent: 16),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 16, 0),
            child: Row(
              children: [
                TextButton.icon(
                  onPressed: () => _showProbeDialog(context, ref, edit: editContext),
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(l10n.networkAddProbe),
                ),
                const Spacer(),
                Text(
                  checkedAgo == null
                      ? l10n.networkNotChecked
                      : l10n.networkCheckedAgo(checkedAgo),
                  style: textTheme.labelSmall?.copyWith(
                    color: scheme.outline,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PeersCard extends StatelessWidget {
  final NetworkState state;

  const _PeersCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final scheme = context.colorScheme;
    final textTheme = context.textTheme;
    return Card(
      margin: EdgeInsets.zero,
      child: ExpansionTile(
        title: Text(
          state.devicePeers > 0
              ? '${l10n.networkPeers} (${state.devicePeers})'
              : l10n.networkPeers,
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        children: [
          if (state.peers == null)
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('—'),
            )
          else if (state.peers!.isEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                l10n.networkPeersEmptyDetail,
                style: textTheme.bodySmall?.copyWith(color: scheme.outline),
              ),
            )
          else
            for (final peer in state.peers!)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            peer.address,
                            style: textTheme.bodySmall,
                          ),
                          if (_peerDetail(context, peer).isNotEmpty)
                            Text(
                              _peerDetail(context, peer),
                              style: textTheme.labelSmall?.copyWith(
                                color: scheme.outline,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Text(
                      peer.latencyMs == null ? '—' : '${peer.latencyMs} ms',
                      style: textTheme.bodySmall,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      peer.preferredPaths > 0
                          ? l10n.networkPeerPaths(peer.preferredPaths)
                          : '—',
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.outline,
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _DiagnosticsCard extends StatelessWidget {
  final NetworkState state;

  const _DiagnosticsCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    return Card(
      margin: EdgeInsets.zero,
      child: ExpansionTile(
        title: Text(l10n.networkDiagnostics),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        children: [
          _kv(context, 'Network ID', state.networkId),
          _kv(context, 'Node ID', state.nodeAddress),
          _kv(
            context,
            l10n.networkManagedRoutes,
            l10n.networkRouteCount(state.routesCount),
          ),
          _kv(context, l10n.networkUdpPort, state.udpPort?.toString()),
          _kv(context, l10n.networkSocketGen, state.socketGen?.toString()),
          _kv(
            context,
            l10n.networkSelfHeal,
            state.selfHealCount == null
                ? null
                : '${state.selfHealCount}/${state.selfHealMax}',
          ),
          _kv(context, l10n.networkRecoveryState, _recoveryText(context, state.linkRecovery)),
          _kv(context, l10n.networkObservationGap, _gapText(context, state.observationGapMs)),
          _kv(context, l10n.networkLastError, state.lastError),
          _kv(context, l10n.networkAppVersion, _appVersion()),
        ],
      ),
    );
  }

  Widget _kv(BuildContext context, String label, String? value) {
    final scheme = context.colorScheme;
    final textTheme = context.textTheme;
    final display = (value == null || value.isEmpty) ? '—' : value;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 104,
            child: Text(
              label,
              style: textTheme.bodySmall?.copyWith(color: scheme.outline),
            ),
          ),
          Expanded(
            // A4：诊断值可选中复制（Node ID / 地址这类要贴到别处的东西）。
            child: SelectableText(display, style: textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 探测目标编辑对话框（第一版只接受 IP 字面量，不做 DNS）
// ---------------------------------------------------------------------------

/// 新建/编辑探测目标时的上下文提示。
///
/// 刻意**不预填任何 IP 网段**：ZeroTier 可以给每个网络分配完全不同的地址段
/// （192.168.x / 10.x / 172.16.x …），任何预设都是在替用户瞎猜。
class _ProbeEditContext {
  final List<String> suggestions;
  final int? defaultPort;

  const _ProbeEditContext({
    this.suggestions = const [],
    this.defaultPort,
  });
}

/// 链路恢复四态的内部状态 → 页面表达。
///
/// 刻意分开展示：pending 正在等证据、recovered 有入站证据、
/// inconclusive 是“没机会验证”而不是失败（failed 目前 core 永不产生）。
String? _recoveryText(BuildContext context, String state) {
  final l10n = context.appLocalizations;
  switch (state) {
    case 'pending':
      return l10n.networkRecoveryPending;
    case 'recovered':
      return l10n.networkRecoveryRecovered;
    case 'failed':
      return l10n.networkRecoveryFailed;
    case 'inconclusive':
      return l10n.networkRecoveryInconclusive;
    default:
      return null;
  }
}

/// 观测中断时长（分钟）。中断期间没有观测 → 基线已复位，不作为故障。
String? _gapText(BuildContext context, int? gapMs) {
  if (gapMs == null || gapMs <= 0) return null;
  final minutes = (gapMs / 60000).round();
  return context.appLocalizations.networkObservationGapValue(
    minutes <= 0 ? 1 : minutes,
  );
}

/// 当前 App 版本（PackageInfo；初始化未完成时返回 null）。
String? _appVersion() {
  try {
    return globalState.packageInfo.fullVersion;
  } catch (_) {
    return null;
  }
}

class _ProbeDialogResult {
  final ProbeTarget? target;
  final bool delete;

  const _ProbeDialogResult.save(this.target) : delete = false;
  const _ProbeDialogResult.delete()
      : target = null,
        delete = true;
}

Future<void> _showProbeDialog(
  BuildContext context,
  WidgetRef ref, {
  ProbeTarget? target,
  _ProbeEditContext? edit,
}) async {
  final result = await showDialog<_ProbeDialogResult>(
    context: context,
    builder: (_) => _ProbeDialog(
      target: target,
      edit: edit ?? const _ProbeEditContext(),
    ),
  );
  if (result == null) return;
  final notifier = ref.read(networkStateProvider.notifier);
  if (result.delete) {
    if (target != null) await notifier.removeProbe(target.id);
    return;
  }
  final saved = result.target;
  if (saved != null) await notifier.saveProbe(saved);
}

class _ProbeDialog extends StatefulWidget {
  final ProbeTarget? target;
  final _ProbeEditContext edit;

  const _ProbeDialog({this.target, this.edit = const _ProbeEditContext()});

  @override
  State<_ProbeDialog> createState() => _ProbeDialogState();
}

class _ProbeDialogState extends State<_ProbeDialog> {
  late final TextEditingController _name;
  late final TextEditingController _host;
  late final TextEditingController _port;
  String? _error;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.target?.name ?? '');
    _host = TextEditingController(text: widget.target?.host ?? '');
    _port = TextEditingController(
      text: widget.target?.port.toString() ??
          widget.edit.defaultPort?.toString() ??
          '',
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _host.dispose();
    _port.dispose();
    super.dispose();
  }

  void _save() {
    final l10n = context.appLocalizations;
    final host = _host.text.trim();
    final port = int.tryParse(_port.text.trim()) ?? 0;
    if (!isValidProbeHost(host)) {
      setState(() => _error = l10n.networkProbeIpOnly);
      return;
    }
    if (port <= 0 || port > 65535) {
      setState(() => _error = l10n.networkProbeInvalidPort);
      return;
    }
    final name = _name.text.trim().isEmpty ? host : _name.text.trim();
    final id = widget.target?.id ??
        DateTime.now().microsecondsSinceEpoch.toString();
    Navigator.of(context).pop(
      _ProbeDialogResult.save(
        ProbeTarget(
          id: id,
          name: name,
          host: host,
          port: port,
          enabled: widget.target?.enabled ?? true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final suggestions = widget.edit.suggestions;
    return AlertDialog(
      title: Text(widget.target == null ? l10n.networkAddProbe : l10n.edit),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _name,
              decoration: InputDecoration(
                labelText: l10n.name,
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _host,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                labelText: l10n.host,
                helperText: l10n.networkProbeIpOnly,
                isDense: true,
              ),
            ),
            if (suggestions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final ip in suggestions.take(8))
                      ActionChip(
                        label: Text(ip, style: context.textTheme.labelSmall),
                        onPressed: () => setState(() {
                          _host.text = ip;
                          _host.selection = TextSelection.collapsed(
                            offset: ip.length,
                          );
                        }),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            TextField(
              controller: _port,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: l10n.port,
                isDense: true,
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _error!,
                  style: context.textTheme.bodySmall?.copyWith(
                    color: context.colorScheme.error,
                  ),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        if (widget.target != null)
          TextButton(
            onPressed: () => Navigator.of(context).pop(
              const _ProbeDialogResult.delete(),
            ),
            child: Text(l10n.delete),
          ),
        FilledButton(
          onPressed: _save,
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
