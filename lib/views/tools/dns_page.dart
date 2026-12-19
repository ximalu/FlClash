import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/clash_config.dart';
import 'package:fl_clash/providers/config.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/views/config/dns.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class DnsPage extends ConsumerWidget {
  const DnsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    return BaseScaffold(
      title: appLocalizations.dnsTitle,
      actions: [
        IconButton(
          onPressed: () async {
            final res = await globalState.showMessage(
              title: appLocalizations.reset,
              message: TextSpan(text: appLocalizations.resetTip),
            );
            if (res != true) {
              return;
            }
            ref
                .read(patchClashConfigProvider.notifier)
                .update((state) => state.copyWith(dns: defaultDns));
          },
          tooltip: appLocalizations.reset,
          icon: const Icon(Icons.replay),
        ),
      ],
      body: const DnsListView(),
    );
  }
}
