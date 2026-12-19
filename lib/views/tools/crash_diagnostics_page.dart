import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/views/application_setting.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/material.dart';

class CrashDiagnosticsPage extends StatelessWidget {
  const CrashDiagnosticsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BaseScaffold(
      title: context.appLocalizations.crashDiagnostics,
      body: generateListView([
        if (system.isAndroid) const CrashlyticsItem(),
        if (system.isAndroid) const ExportCrashLogItem(),
      ]),
    );
  }
}
