import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/views/config/rules.dart';
import 'package:fl_clash/views/config/scripts.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/material.dart';

class RulesScriptsPage extends StatelessWidget {
  const RulesScriptsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    return BaseScaffold(
      title: appLocalizations.rulesAndScripts,
      body: ListView(
        padding: const EdgeInsets.only(bottom: 20),
        children: [
          ListItem.open(
            leading: const Icon(Icons.library_books),
            title: Text(appLocalizations.addedRules),
            subtitle: Text(appLocalizations.controlGlobalAddedRules),
            widget: const AddedRulesView(),
            blur: false,
          ),
          const Divider(height: 0),
          ListItem.open(
            leading: const Icon(Icons.rocket, fontWeight: FontWeight.w900),
            title: Text(appLocalizations.script),
            subtitle: Text(appLocalizations.overrideScript),
            widget: const ScriptsView(),
            blur: false,
          ),
        ],
      ),
    );
  }
}
