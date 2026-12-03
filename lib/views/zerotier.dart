import 'dart:convert';
import 'dart:io';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/core.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

/// FlClashTier: ZeroTier 网络设置页（独立栏目）。
///
/// 读写 `HomeDir/zerotier.json`（Go core 在 TUN 启动时读取；改动后重启 VPN 生效）。
///
/// 语义（2026-12-03，A1/A2）：
/// - `network-id` 与 `enabled` 是**两个独立字段**，由 core 的 `setZeroTierConfig`
///   单点写入、互不覆盖：清空 ID 才会禁用；「停用」保留 ID。
/// - 只在**失焦 / 回车**时保存。旧实现用 800 ms debounce，0.8 秒内离开页面
///   改动会被静默丢弃（A5）。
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

  static final _validNWID = RegExp(r'^[0-9a-fA-F]{16}$');

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocusChange);
    _load();
  }

  @override
  void dispose() {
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
        enabled = raw is bool ? raw : true; // 旧文件没有该字段 → 启用
      }
    } catch (_) {
      // 文件缺失/损坏 → 视为未配置
    }
    _controller.text = nwid;
    _savedNwid = nwid;
    _enabled = enabled;
    _status = _statusFor(nwid, enabled);
    if (mounted) setState(() {});
  }

  String _statusFor(String nwid, bool enabled) {
    if (nwid.isEmpty) return '未配置：仅使用 mihomo（不组网）';
    if (!enabled) return '已配置 $nwid，但组网已停用（ID 保留）';
    return '已保存 $nwid，重启 VPN 后生效';
  }

  void _onFocusChange() {
    if (!_focus.hasFocus) _save(_controller.text);
  }

  Future<void> _save(String value) async {
    final nwid = value.trim();
    if (nwid == _savedNwid) return; // 没改动就不写盘
    // 16 位十六进制；非法值拒绝写入，避免 core 解析失败后静默退回纯 mihomo。
    if (nwid.isNotEmpty && !_validNWID.hasMatch(nwid)) {
      setState(() {
        _status = '无效：Network ID 必须是 16 位十六进制（当前 ${nwid.length} 位），未保存';
      });
      return;
    }
    final ok = await coreController.setZeroTierConfig(networkId: nwid);
    if (ok) {
      _savedNwid = nwid;
      _status = _statusFor(nwid, _enabled);
    } else {
      _status = '保存失败（core 未接受），请检查 ID';
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BaseScaffold(
      title: 'ZeroTier',
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              'ZeroTier 网络互联：配置 Network ID 后，命中 ZeroTier '
              'Managed Routes 的流量走 ZeroTier 内网，其余流量走 mihomo。',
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
                    decoration: const InputDecoration(
                      hintText: '16 位十六进制 Network ID（留空 = 未配置）',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    style: theme.textTheme.bodyMedium,
                    textInputAction: TextInputAction.done,
                    onSubmitted: _save,
                    onEditingComplete: () => _save(_controller.text),
                    onTapOutside: (_) => _focus.unfocus(),
                  ),
                ),
                if (_status.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    _status,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 0),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              '使用步骤',
              style: theme.textTheme.titleSmall,
            ),
          ),
          const _StepText(
            '1. 先在「配置文件」页导入 Clash 配置（订阅链接/文件），'
            '此时首页才会出现启动 VPN 的按钮。',
          ),
          const _StepText(
            '2. 在本页填写 ZeroTier Network ID（可在 ZeroTier Central '
            '创建网络后获得）。',
          ),
          const _StepText(
            '3. 启动 VPN（首次会弹出系统授权），然后在 ZeroTier Central '
            '授权本机节点。',
          ),
          const _StepText(
            '4. 修改 Network ID 或在网络页启用/停用组网，都要重启 VPN 后生效；'
            '停用组网不会清空 ID。',
          ),
        ],
      ),
    );
  }
}

class _StepText extends StatelessWidget {
  const _StepText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }
}
