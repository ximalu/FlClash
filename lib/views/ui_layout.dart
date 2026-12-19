/// UI 布局管理页：预设库 + 导入 / 导出 / 删除 / 恢复默认。
///
/// 用户 2026-11-26：
/// - 布局列表，名称 = 文件名（极简风格.json …）；点一下即应用；
/// - 导入保留「文件 / URL / 剪贴板」；
/// - 导出 / 删除；`默认风格` 不可删除；
/// - JSON 异常直接报错、**不应用**。
///
/// 设计文档：kb/projects/flclashtier/ui-schema-hotreload.md
library;

import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/providers/ui_schema.dart';
import 'package:fl_clash/ui/ui_presets.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class UiLayoutView extends ConsumerWidget {
  const UiLayoutView({super.key});

  static const _defaultUrl = 'http://192.168.196.81:18081/shared/ui.json';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    final state = ref.watch(uiSchemaProvider).value;
    final presets = state?.presets ?? const <UiPresetEntry>[];
    return CommonScaffold(
      title: appLocalizations.uiLayout,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
        children: [
          generateSectionV2(
            title: appLocalizations.uiLayoutCurrent,
            items: [
              ListItem(
                title: Text(
                  appLocalizations.uiLayoutCurrentName(
                    state?.activeName ?? '…',
                  ),
                ),
                subtitle: Text(
                  state == null
                      ? appLocalizations.uiLayoutLoading
                      : (state.custom
                            ? appLocalizations.uiLayoutCustomPreset
                            : appLocalizations.uiLayoutBuiltinDefault),
                ),
                minVerticalPadding: 12,
              ),
              if (state?.error != null)
                ListItem(
                  title: Text(appLocalizations.uiLayoutLoadFailed),
                  subtitle: Text(state!.error!),
                  minVerticalPadding: 12,
                ),
              if ((state?.warnings ?? const []).isNotEmpty)
                ListItem(
                  title: Text(
                    appLocalizations.uiLayoutSkipped(state!.warnings.length),
                  ),
                  subtitle: Text(state.warnings.take(6).join('；')),
                  minVerticalPadding: 12,
                ),
            ],
          ),
          generateSectionV2(
            title: appLocalizations.uiLayoutPresetList,
            items: [
              for (final preset in presets)
                ListItem(
                  leading: Icon(
                    preset.name == state?.activeName
                        ? Icons.check_circle
                        : Icons.dashboard_customize_outlined,
                    color: preset.name == state?.activeName
                        ? context.colorScheme.primary
                        : null,
                  ),
                  title: Text(preset.name),
                  subtitle: Text(
                    [
                      if (preset.builtin)
                        appLocalizations.uiLayoutPresetBuiltin
                      else
                        appLocalizations.uiLayoutPresetImported,
                      if (preset.name == kDefaultPresetName)
                        appLocalizations.uiLayoutPresetUndeletable,
                      if (preset.name == state?.activeName)
                        appLocalizations.uiLayoutPresetInUse,
                    ].join(' · '),
                  ),
                  minVerticalPadding: 12,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: appLocalizations.uiLayoutCopyJson,
                        icon: const Icon(Icons.copy_all_outlined, size: 20),
                        onPressed: () async {
                          final text = await ref
                              .read(uiSchemaProvider.notifier)
                              .exportPreset(preset.name);
                          await Clipboard.setData(ClipboardData(text: text));
                          if (context.mounted) {
                            context.showNotifier(
                              appLocalizations.uiLayoutCopied(preset.name),
                            );
                          }
                        },
                      ),
                      if (preset.name != kDefaultPresetName)
                        IconButton(
                          tooltip: appLocalizations.delete,
                          icon: const Icon(Icons.delete_outline, size: 20),
                          onPressed: () => _delete(context, ref, preset.name),
                        ),
                    ],
                  ),
                  onTap: () => _apply(context, ref, preset.name),
                ),
            ],
          ),
          generateSectionV2(
            title: appLocalizations.uiLayoutImportNew,
            items: [
              ListItem(
                title: Text(appLocalizations.uiLayoutFromFile),
                subtitle: Text(appLocalizations.uiLayoutFromFileDesc),
                minVerticalPadding: 12,
                onTap: () => _importFile(context, ref),
              ),
              ListItem(
                title: Text(appLocalizations.uiLayoutFromUrl),
                subtitle: const Text(_defaultUrl),
                minVerticalPadding: 12,
                onTap: () => _importUrl(context, ref),
              ),
              ListItem(
                title: Text(appLocalizations.uiLayoutFromClipboard),
                subtitle: Text(appLocalizations.uiLayoutFromClipboardDesc),
                minVerticalPadding: 12,
                onTap: () => _importClipboard(context, ref),
              ),
            ],
          ),
          generateSectionV2(
            title: appLocalizations.uiLayoutOther,
            items: [
              ListItem(
                title: Text(appLocalizations.uiLayoutRestoreDefault),
                subtitle: Text(appLocalizations.uiLayoutRestoreDefaultDesc),
                minVerticalPadding: 12,
                onTap: () => _apply(context, ref, kDefaultPresetName),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _apply(BuildContext context, WidgetRef ref, String name) async {
    final appLocalizations = context.appLocalizations;
    final error = await ref.read(uiSchemaProvider.notifier).applyPreset(name);
    if (!context.mounted) {
      return;
    }
    context.showNotifier(
      error == null
          ? appLocalizations.uiLayoutApplied(name)
          : appLocalizations.uiLayoutApplyFailed(error),
    );
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    String name,
  ) async {
    final appLocalizations = context.appLocalizations;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(appLocalizations.uiLayoutDeleteTitle(name)),
        content: Text(appLocalizations.uiLayoutDeleteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(appLocalizations.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(appLocalizations.delete),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    final error = await ref.read(uiSchemaProvider.notifier).deletePreset(name);
    if (context.mounted) {
      context.showNotifier(
        error == null
            ? appLocalizations.uiLayoutDeleted(name)
            : appLocalizations.uiLayoutDeleteFailed(error),
      );
    }
  }

  Future<void> _importAsPreset(
    BuildContext context,
    WidgetRef ref,
    String text, {
    String? suggestedName,
  }) async {
    final appLocalizations = context.appLocalizations;
    final name = await _askName(context, suggestedName);
    if (name == null || name.isEmpty) {
      return;
    }
    final error = await ref
        .read(uiSchemaProvider.notifier)
        .importAsPreset(name, text);
    if (!context.mounted) {
      return;
    }
    context.showNotifier(
      error == null
          ? appLocalizations.uiLayoutImported(name)
          : appLocalizations.uiLayoutImportFailed(error),
    );
  }

  Future<String?> _askName(BuildContext context, String? suggested) async {
    final appLocalizations = context.appLocalizations;
    final controller = TextEditingController(
      text:
          suggested ??
          appLocalizations.uiLayoutDefaultPresetName(
            DateTime.now().month,
            DateTime.now().day,
          ),
    );
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(appLocalizations.uiLayoutPresetName),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 40,
          decoration: InputDecoration(
            hintText: appLocalizations.uiLayoutPresetNameHint,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(appLocalizations.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: Text(appLocalizations.uiLayoutSaveAndApply),
          ),
        ],
      ),
    );
  }

  Future<void> _importFile(BuildContext context, WidgetRef ref) async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['json'],
      );
      final file = result?.files.single;
      if (file == null) {
        return;
      }
      final path = file.path;
      final text = path != null
          ? await File(path).readAsString()
          : utf8.decode(await file.readAsBytes());
      final name = path
          ?.split(Platform.pathSeparator)
          .last
          .replaceAll('.json', '');
      if (context.mounted) {
        await _importAsPreset(context, ref, text, suggestedName: name);
      }
    } catch (e) {
      if (context.mounted) {
        context.showNotifier(
          context.appLocalizations.uiLayoutReadFailed(e),
        );
      }
    }
  }

  Future<void> _importClipboard(BuildContext context, WidgetRef ref) async {
    final appLocalizations = context.appLocalizations;
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text == null || text.trim().isEmpty) {
      if (context.mounted) {
        context.showNotifier(appLocalizations.uiLayoutClipboardEmpty);
      }
      return;
    }
    if (context.mounted) {
      await _importAsPreset(context, ref, text);
    }
  }

  Future<void> _importUrl(BuildContext context, WidgetRef ref) async {
    final appLocalizations = context.appLocalizations;
    final controller = TextEditingController(text: _defaultUrl);
    final url = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(appLocalizations.uiLayoutImportUrlTitle),
        content: TextField(
          controller: controller,
          autocorrect: false,
          decoration: const InputDecoration(hintText: 'http(s)://…/ui.json'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(appLocalizations.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: Text(appLocalizations.uiLayoutDownload),
          ),
        ],
      ),
    );
    if (url == null || url.isEmpty) {
      return;
    }
    try {
      final response = await Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 8),
        ),
      ).get<String>(url);
      final text = response.data;
      if (text == null || text.isEmpty) {
        if (context.mounted) {
          context.showNotifier(appLocalizations.uiLayoutUrlEmpty);
        }
        return;
      }
      final name = url.split('/').last.replaceAll('.json', '');
      if (context.mounted) {
        await _importAsPreset(context, ref, text, suggestedName: name);
      }
    } catch (e) {
      if (context.mounted) {
        context.showNotifier(
          appLocalizations.uiLayoutDownloadFailed(e),
        );
      }
    }
  }
}
