import 'package:fl_clash/common/common.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('feature effect timings cover the audited settings', () {
    expect(featureEffectTimings, isNotEmpty);
    expect(effectTimingFor('unknown.feature'), isNull);
    expect(
      effectTimingFor('zerotier.network_id'),
      FeatureEffectTiming.nextVpnStart,
    );
    expect(
      effectTimingFor('network.mixed_port'),
      FeatureEffectTiming.hotReload,
    );
    expect(effectTimingFor('access_control'), FeatureEffectTiming.restartVpn);
    expect(
      effectTimingFor('dns.nameserver'),
      FeatureEffectTiming.nextProfileApply,
    );
    expect(effectTimingFor('logs.capacity'), FeatureEffectTiming.nextVpnStart);
    expect(effectTimingFor('logs.level'), FeatureEffectTiming.hotReload);
  });
}
