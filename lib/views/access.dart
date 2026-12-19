import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum _SaveChoice { cancel, discard, save }

class AccessView extends ConsumerStatefulWidget {
  const AccessView({super.key});

  @override
  ConsumerState<AccessView> createState() => _AccessViewState();
}

class _AccessViewState extends ConsumerState<AccessView> {
  final GlobalKey<CommonScaffoldState> _scaffoldKey = GlobalKey();
  final TextEditingController _searchController = TextEditingController();
  late ScrollController _controller;
  List<String>? _pinedList;
  bool _isInit = false;
  AccessControlMode? _lastMode;
  String _query = '';

  final _completer = Completer();

  @override
  void initState() {
    super.initState();
    _controller = ScrollController();
    _completer.complete(ref.read(systemActionProvider.notifier).getPackages());
    final accessControl = ref
        .read(vpnSettingProvider.select((state) => state.accessControlProps))
        .copyWith();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(accessControlStateProvider.notifier).value = accessControl;
      _isInit = true;
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _intelligentSelected() async {
    final packageNames = ref.read(
      packagesProvider.select((state) => state.map((item) => item.packageName)),
    );
    if (packageNames.isEmpty) {
      return;
    }
    final selectedPackageNames =
        (await globalState.loadingRun<List<String>>(() async {
          return await app?.getChinaPackageNames() ?? [];
        }, tag: LoadingTag.access))?.toSet() ??
        {};
    final acceptList = packageNames
        .where((item) => !selectedPackageNames.contains(item))
        .toList();
    final rejectList = packageNames
        .where((item) => selectedPackageNames.contains(item))
        .toList();
    ref
        .read(accessControlStateProvider.notifier)
        .update(
          (state) =>
              state.copyWith(acceptList: acceptList, rejectList: rejectList),
        );
  }

  Future<void> _handleToSetting() async {
    await showSheet<int>(
      context: context,
      props: const SheetProps(isScrollControlled: true),
      builder: (context) {
        final appLocalizations = context.appLocalizations;
        return AdaptiveSheetScaffold(
          body: const AccessControlPanel(),
          title: appLocalizations.sortAndSource,
        );
      },
    );
  }

  void _handleSelected(String packageName) {
    ref.read(accessControlStateProvider.notifier).update((state) {
      final newSet = Set<String>.from(state.currentList)
        ..addOrRemove(packageName);
      return state.copyWithNewList(newSet.toList());
    });
  }

  void _handleToggle() {
    ref.read(accessControlStateProvider.notifier).update((state) {
      return state.copyWith(enable: !state.enable);
    });
  }

  Future<void> _handleSetMode(AccessControlMode mode) async {
    final current = ref.read(accessControlStateProvider);
    if (current.mode == mode) {
      return;
    }
    final appLocalizations = context.appLocalizations;
    final targetCount = switch (mode) {
      AccessControlMode.acceptSelected => current.acceptList.length,
      AccessControlMode.rejectSelected => current.rejectList.length,
    };
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          mode == AccessControlMode.acceptSelected
              ? appLocalizations.accessControlSwitchWhitelistTitle
              : appLocalizations.accessControlSwitchBlacklistTitle,
        ),
        content: Text(
          appLocalizations.accessControlSwitchModeBody(targetCount),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(appLocalizations.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(appLocalizations.confirm),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    ref
        .read(accessControlStateProvider.notifier)
        .update((state) => state.copyWith(mode: mode));
  }

  void _handleSelectAll(List<String> viewPackageNames) {
    ref.read(accessControlStateProvider.notifier).update((state) {
      final newSet = Set<String>.from(state.currentList)
        ..addAll(viewPackageNames);
      return state.copyWithNewList(newSet.toList());
    });
  }

  void _handleInvert(List<String> viewPackageNames) {
    ref.read(accessControlStateProvider.notifier).update((state) {
      final newSet = Set<String>.from(state.currentList);
      for (final packageName in viewPackageNames) {
        newSet.addOrRemove(packageName);
      }
      return state.copyWithNewList(newSet.toList());
    });
  }

  void _handleClear(List<String> viewPackageNames) {
    final removeSet = viewPackageNames.toSet();
    ref.read(accessControlStateProvider.notifier).update((state) {
      final newList = state.currentList
          .where((item) => !removeSet.contains(item))
          .toList();
      return state.copyWithNewList(newList);
    });
  }

  AccessControlProps _getRealAccessControlProps(
    AccessControlProps accessControl,
  ) {
    final packages = ref.read(packagesProvider);
    if (packages.isEmpty) {
      return accessControl;
    }
    final viewPackageNames = packages
        .getViewList(
          pinedList: [],
          sortType: accessControl.sort,
          isFilterSystemApp: accessControl.isFilterSystemApp,
          isFilterNonInternetApp: accessControl.isFilterNonInternetApp,
        )
        .map((item) => item.packageName)
        .toSet();
    return accessControl.copyWithNewList(
      accessControl.currentList
          .where((item) => viewPackageNames.contains(item))
          .toList()
        ..sort(),
    );
  }

  void _handleSave() {
    final accessControl = ref.read(accessControlStateProvider);
    ref
        .read(vpnSettingProvider.notifier)
        .update(
          (state) => state.copyWith(
            accessControlProps: _getRealAccessControlProps(accessControl),
          ),
        );
  }

  bool _isDirty(AccessControlProps saved, AccessControlProps draft) {
    return _getRealAccessControlProps(saved) !=
        _getRealAccessControlProps(draft);
  }

  Future<bool> _handlePop() async {
    final accessControl = ref.read(accessControlStateProvider);
    final saved = ref.read(vpnSettingProvider).accessControlProps;
    if (!_isDirty(saved, accessControl)) {
      return true;
    }
    final appLocalizations = context.appLocalizations;
    final choice = await showDialog<_SaveChoice>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(appLocalizations.tip),
        content: Text(appLocalizations.saveChanges),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, _SaveChoice.cancel),
            child: Text(appLocalizations.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, _SaveChoice.discard),
            child: Text(appLocalizations.discard),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, _SaveChoice.save),
            child: Text(appLocalizations.save),
          ),
        ],
      ),
    );
    if (choice == _SaveChoice.save) {
      _handleSave();
      return true;
    }
    if (choice == _SaveChoice.discard) {
      return true;
    }
    return false;
  }

  Future<void> _exportToClipboard() async {
    await globalState.safeRun(() {
      final currentList = ref.read(
        accessControlStateProvider.select((state) => state.currentList),
      );
      Clipboard.setData(ClipboardData(text: currentList.join('\n')));
    });
  }

  Future<void> _importFormClipboard() async {
    await globalState.safeRun(() async {
      final data = await Clipboard.getData('text/plain');
      final text = data?.text;
      if (text == null) return;
      final list = text.split('\n');
      ref
          .read(accessControlStateProvider.notifier)
          .update((state) => state.copyWithNewList(list.toSet().toList()));
    });
  }

  List<Widget> _buildActions(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    return [
      CommonPopupBox(
        targetBuilder: (open) {
          return IconButton(
            onPressed: () {
              open(offset: const Offset(0, 0));
            },
            icon: const Icon(Icons.more_vert),
          );
        },
        popup: CommonPopupMenu(
          items: [
            PopupMenuItemData(
              icon: Icons.tune,
              label: appLocalizations.sortAndSource,
              onPressed: _handleToSetting,
            ),
            PopupMenuItemData(
              icon: Icons.paste,
              label: appLocalizations.clipboardImport,
              onPressed: _importFormClipboard,
            ),
            PopupMenuItemData(
              icon: Icons.content_copy,
              label: appLocalizations.clipboardExport,
              onPressed: _exportToClipboard,
            ),
          ],
        ),
      ),
    ];
  }

  Widget _buildStateCard(
    BuildContext context, {
    required AccessControlProps accessControl,
    required bool dirty,
  }) {
    final appLocalizations = context.appLocalizations;
    final scheme = context.colorScheme;
    final textTheme = context.textTheme;
    final isWhitelist = accessControl.mode == AccessControlMode.acceptSelected;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    appLocalizations.accessControl,
                    style: textTheme.titleMedium,
                  ),
                ),
                Switch(value: accessControl.enable, onChanged: (_) => _handleToggle()),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    appLocalizations.mode,
                    style: textTheme.labelLarge?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      ChoiceChip(
                        label: Text(appLocalizations.whitelistMode),
                        selected: isWhitelist,
                        onSelected: (_) {
                          _handleSetMode(AccessControlMode.acceptSelected);
                        },
                      ),
                      ChoiceChip(
                        label: Text(appLocalizations.blacklistMode),
                        selected: !isWhitelist,
                        onSelected: (_) {
                          _handleSetMode(AccessControlMode.rejectSelected);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isWhitelist
                        ? appLocalizations.accessControlAllowDesc
                        : appLocalizations.accessControlNotAllowDesc,
                    style: textTheme.bodySmall?.copyWith(color: scheme.outline),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          appLocalizations.accessControlSelectedCount(
                            accessControl.currentList.length,
                          ),
                          style: textTheme.bodyMedium,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        dirty
                            ? appLocalizations.statusUnsaved
                            : appLocalizations.statusSaved,
                        style: textTheme.labelMedium?.copyWith(
                          color: dirty ? scheme.error : scheme.outline,
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.tonal(
                        onPressed: dirty ? _handleSave : null,
                        child: Text(appLocalizations.save),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToolbar(BuildContext context, {required bool enable}) {
    final appLocalizations = context.appLocalizations;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                setState(() {
                  _query = value;
                });
              },
              decoration: InputDecoration(
                hintText: appLocalizations.search,
                prefixIcon: const Icon(Icons.search, size: 20),
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.tonalIcon(
            onPressed: enable ? _intelligentSelected : null,
            icon: const Icon(Icons.auto_awesome, size: 18),
            label: Text(appLocalizations.intelligentSelected),
          ),
        ],
      ),
    );
  }

  Widget _buildBatchBar(
    BuildContext context, {
    required List<String> viewPackageNames,
    required bool dirty,
    required bool enable,
  }) {
    final appLocalizations = context.appLocalizations;
    return IgnorePointer(
      ignoring: !enable,
      child: Opacity(
        opacity: enable ? 1 : 0.5,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton(
                onPressed: () => _handleSelectAll(viewPackageNames),
                child: Text(appLocalizations.selectAll),
              ),
              OutlinedButton(
                onPressed: () => _handleInvert(viewPackageNames),
                child: Text(appLocalizations.selectInvert),
              ),
              OutlinedButton(
                onPressed: () => _handleClear(viewPackageNames),
                child: Text(appLocalizations.clearSelection),
              ),
              FilledButton.tonal(
                onPressed: dirty ? _handleSave : null,
                child: Text(appLocalizations.save),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent({
    required List<Package> packages,
    required List<String> valueList,
  }) {
    return FutureBuilder(
      future: _completer.future,
      builder: (context, snapshot) {
        final appLocalizations = context.appLocalizations;
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CommonCircleLoading());
        }
        return packages.isEmpty
            ? NullStatus(label: appLocalizations.noData)
            : CommonScrollBar(
                controller: _controller,
                child: ListView.builder(
                  controller: _controller,
                  itemCount: packages.length,
                  itemExtent: 72,
                  itemBuilder: (_, index) {
                    final package = packages[index];
                    return PackageListItem(
                      key: Key(package.packageName),
                      package: package,
                      value: valueList.contains(package.packageName),
                      onChanged: (value) {
                        _handleSelected(package.packageName);
                      },
                    );
                  },
                ),
              );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(loadingProvider(LoadingTag.access));
    final packages = ref.watch(packagesProvider);
    final accessControl = ref.watch(accessControlStateProvider);
    final savedProps = ref.watch(
      vpnSettingProvider.select((state) => state.accessControlProps),
    );
    if (_isInit) {
      if (_lastMode != accessControl.mode) {
        _lastMode = accessControl.mode;
        _pinedList = accessControl.currentList;
      } else {
        _pinedList ??= accessControl.currentList;
      }
    }
    final normalizedQuery = _query.trim().toLowerCase();
    final viewPackages = packages
        .getViewList(
          pinedList: _pinedList ?? [],
          sortType: accessControl.sort,
          isFilterNonInternetApp: accessControl.isFilterNonInternetApp,
          isFilterSystemApp: accessControl.isFilterSystemApp,
        )
        .where(
          (package) =>
              package.label.toLowerCase().contains(normalizedQuery) ||
              package.packageName.toLowerCase().contains(normalizedQuery),
        )
        .toList();
    final currentList = accessControl.currentList;
    final viewPackageNameList = viewPackages.map((e) => e.packageName).toList();
    final valueList = currentList.intersection(viewPackageNameList);
    final dirty = _isInit && _isDirty(savedProps, accessControl);
    return CommonPopScope(
      onPop: (_) => _handlePop(),
      child: CommonScaffold(
        key: _scaffoldKey,
        isLoading: isLoading,
        title: context.appLocalizations.appAccessControl,
        actions: _buildActions(context),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: _buildStateCard(
                context,
                accessControl: accessControl,
                dirty: dirty,
              ),
            ),
            _buildToolbar(context, enable: accessControl.enable),
            if (valueList.isNotEmpty)
              _buildBatchBar(
                context,
                viewPackageNames: viewPackageNameList,
                dirty: dirty,
                enable: accessControl.enable,
              ),
            Expanded(
              child: DisabledMask(
                status: !accessControl.enable,
                child: _buildContent(
                  packages: viewPackages,
                  valueList: valueList,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PackageListItem extends StatelessWidget {
  final Package package;
  final bool value;
  final void Function(bool?) onChanged;

  const PackageListItem({
    super.key,
    required this.package,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ListItem.checkbox(
      leading: SizedBox(
        width: 48,
        height: 48,
        child: FutureBuilder<ImageProvider?>(
          future: app?.getPackageIcon(package.packageName),
          builder: (_, snapshot) {
            if (!snapshot.hasData && snapshot.data == null) {
              return Container();
            } else {
              return Image(
                image: snapshot.data!,
                gaplessPlayback: true,
                width: 48,
                height: 48,
              );
            }
          },
        ),
      ),
      title: Text(
        package.label,
        style: const TextStyle(overflow: TextOverflow.ellipsis),
        maxLines: 1,
      ),
      subtitle: Text(
        package.packageName,
        style: const TextStyle(overflow: TextOverflow.ellipsis),
        maxLines: 1,
      ),
      value: value,
      onChanged: onChanged,
    );
  }
}

class AccessControlPanel extends ConsumerStatefulWidget {
  const AccessControlPanel({super.key});

  @override
  ConsumerState createState() => _AccessControlPanelState();
}

class _AccessControlPanelState extends ConsumerState<AccessControlPanel> {
  String _getTextWithAccessSortType(AccessSortType type) {
    final appLocalizations = context.appLocalizations;
    return switch (type) {
      AccessSortType.none => appLocalizations.defaultText,
      AccessSortType.name => appLocalizations.name,
      AccessSortType.time => appLocalizations.time,
    };
  }

  IconData _getIconWithProxiesSortType(AccessSortType type) {
    return switch (type) {
      AccessSortType.none => Icons.sort,
      AccessSortType.name => Icons.sort_by_alpha,
      AccessSortType.time => Icons.timeline,
    };
  }

  List<Widget> _buildSortSetting() {
    final appLocalizations = context.appLocalizations;
    return generateSection(
      isFirst: true,
      title: appLocalizations.sort,
      items: [
        SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          scrollDirection: Axis.horizontal,
          child: Consumer(
            builder: (_, ref, _) {
              final accessSortType = ref.watch(
                accessControlStateProvider.select((state) => state.sort),
              );
              return Wrap(
                spacing: 16,
                children: [
                  for (final item in AccessSortType.values)
                    SettingInfoCard(
                      Info(
                        label: _getTextWithAccessSortType(item),
                        iconData: _getIconWithProxiesSortType(item),
                      ),
                      isSelected: accessSortType == item,
                      onPressed: () {
                        ref
                            .read(accessControlStateProvider.notifier)
                            .update((state) => state.copyWith(sort: item));
                      },
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  List<Widget> _buildSourceSetting() {
    final appLocalizations = context.appLocalizations;
    return generateSection(
      title: appLocalizations.source,
      items: [
        SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          scrollDirection: Axis.horizontal,
          child: Consumer(
            builder: (_, ref, _) {
              final vm2 = ref.watch(
                accessControlStateProvider.select(
                  (state) => VM2(
                    state.isFilterSystemApp,
                    state.isFilterNonInternetApp,
                  ),
                ),
              );
              return Wrap(
                spacing: 16,
                children: [
                  SettingTextCard(
                    appLocalizations.systemApp,
                    isSelected: vm2.a == false,
                    onPressed: () {
                      ref
                          .read(accessControlStateProvider.notifier)
                          .update(
                            (state) =>
                                state.copyWith(isFilterSystemApp: !vm2.a),
                          );
                    },
                  ),
                  SettingTextCard(
                    appLocalizations.noNetworkApp,
                    isSelected: vm2.b == false,
                    onPressed: () {
                      ref
                          .read(accessControlStateProvider.notifier)
                          .update(
                            (state) =>
                                state.copyWith(isFilterNonInternetApp: !vm2.b),
                          );
                    },
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ..._buildSortSetting(),
            ..._buildSourceSetting(),
          ],
        ),
      ),
    );
  }
}
