import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/views/application_setting.dart';
import 'package:fl_clash/views/config/general.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/material.dart';

class LogSettingsPage extends StatelessWidget {
  const LogSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    return BaseScaffold(
      title: appLocalizations.logSettings,
      body: generateListView([
        ...generateSection(
          title: appLocalizations.logSectionCapture,
          isFirst: true,
          items: [
            const OpenLogsItem(),
            const LogLevelItem(),
            if (system.isAndroid) const LogVerbosityItem(),
            const ZeroTierLogItem(),
          ],
        ),
        ...generateSection(
          title: appLocalizations.logSectionCapacityUpload,
          items: [
            if (system.isAndroid) const LogLibraryItem(),
            if (system.isAndroid) const LogAutoUploadItem(),
          ],
        ),
      ]),
    );
  }
}
