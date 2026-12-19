import 'package:fl_clash/common/common.dart';
import 'package:flutter/material.dart';

class EffectTimingBadge extends StatelessWidget {
  final FeatureEffectTiming timing;
  final EdgeInsetsGeometry? padding;

  const EffectTimingBadge({super.key, required this.timing, this.padding});

  @override
  Widget build(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    final label = switch (timing) {
      FeatureEffectTiming.immediate ||
      FeatureEffectTiming.hotReload => appLocalizations.effectHotReload,
      FeatureEffectTiming.restartVpn => appLocalizations.effectRestartVpn,
      FeatureEffectTiming.nextVpnStart => appLocalizations.effectNextVpnStart,
      FeatureEffectTiming.nextProfileApply =>
        appLocalizations.effectNextProfileApply,
    };
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding:
          padding ?? const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: colorScheme.onSecondaryContainer,
        ),
      ),
    );
  }
}
