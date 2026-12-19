import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Locale locale, Widget child) {
  return MaterialApp(
    locale: locale,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.delegate.supportedLocales,
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets('effect timing badge renders localized labels', (tester) async {
    const cases = [
      (Locale('en'), 'Takes effect after restarting VPN'),
      (Locale('zh', 'CN'), '重启 VPN 后生效'),
    ];
    for (final entry in cases) {
      await tester.pumpWidget(
        _wrap(
          entry.$1,
          const EffectTimingBadge(timing: FeatureEffectTiming.restartVpn),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(entry.$2), findsOneWidget);
    }
  });
}
