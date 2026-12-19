import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'tools/search.dart';
import 'tools/tools_registry.dart';

class ToolsView extends ConsumerStatefulWidget {
  const ToolsView({super.key});

  @override
  ConsumerState<ToolsView> createState() => _ToolViewState();
}

class _ToolViewState extends ConsumerState<ToolsView> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  IconData _iconForGroup(String groupId) {
    return switch (groupId) {
      'network' => Icons.lan_outlined,
      'diagnostics' => Icons.troubleshoot,
      'appearance' => Icons.palette_outlined,
      'app_behavior' => Icons.tune,
      'data_backup' => Icons.backup_outlined,
      'about' => Icons.info_outline,
      _ => Icons.search,
    };
  }

  void _openSearchResult(ToolSearchResult result) {
    showExtend(
      context,
      props: const ExtendProps(blur: false, forceFull: true),
      builder: (sheetContext) {
        final page = result.pageBuilder(sheetContext);
        final target = result.highlightText;
        if (target == null || target.isEmpty) {
          return page;
        }
        return FeatureHighlightHost(
          highlightText: target,
          child: page,
        );
      },
    );
  }

  Widget _buildResultTile(BuildContext context, ToolSearchResult result) {
    final theme = Theme.of(context);
    final timing = result.timing;
    return ListTile(
      leading: Icon(_iconForGroup(result.groupId)),
      title: Text(result.title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (result.path.isNotEmpty)
            Text(
              result.path,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          if (result.description.isNotEmpty)
            Text(
              result.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall,
            ),
          if (timing != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: EffectTimingBadge(timing: timing),
              ),
            ),
        ],
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _openSearchResult(result),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    final vm2 = ref.watch(
      appSettingProvider.select(
        (state) => VM2(state.locale, state.developerMode),
      ),
    );
    final isMobileView = ref.watch(isMobileViewProvider);
    final groups = buildToolsGroups(
      context: context,
      isMobileView: isMobileView,
      enableDeveloperMode: vm2.b,
    );
    final query = _query.trim();
    final results = query.isEmpty
        ? const <ToolSearchResult>[]
        : searchToolFeatures(
            context: context,
            groups: groups,
            query: query,
          );
    final items = <Widget>[
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: TextField(
          controller: _searchController,
          onChanged: (value) {
            setState(() {
              _query = value;
            });
          },
          decoration: InputDecoration(
            hintText: appLocalizations.searchToolsHint,
            prefixIcon: const Icon(Icons.search),
            isDense: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(24),
            ),
          ),
        ),
      ),
      if (query.isEmpty)
        for (final group in groups) ...[
          ...generateSection(
            title: group.title,
            items: [
              for (final entry in group.entries) entry.builder(context),
            ],
          ),
        ]
      else if (results.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 48),
          child: Center(
            child: Text(
              appLocalizations.searchNoResults,
              style: TextStyle(color: Theme.of(context).colorScheme.outline),
            ),
          ),
        )
      else
        for (final result in results)
          _buildResultTile(context, result),
    ];
    return CommonScaffold(
      title: appLocalizations.tools,
      body: ListView.builder(
        key: toolsStoreKey,
        itemCount: items.length,
        itemBuilder: (_, index) => items[index],
        padding: const EdgeInsets.only(bottom: 20),
      ),
    );
  }
}
