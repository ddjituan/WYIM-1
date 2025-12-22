import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:fluttertoast/fluttertoast.dart';

import 'desktop_quick_reply_editor.dart';
import 'quick_reply_store.dart';
import '../../../l10n/S.dart';

Future<void> showDesktopQuickReplyManagementDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _DesktopQuickReplyManagementDialog(),
  );
}

class _DesktopQuickReplyManagementDialog extends StatefulWidget {
  const _DesktopQuickReplyManagementDialog();

  @override
  State<_DesktopQuickReplyManagementDialog> createState() =>
      _DesktopQuickReplyManagementDialogState();
}

class _DesktopQuickReplyManagementDialogState
    extends State<_DesktopQuickReplyManagementDialog> {
  List<QuickReplyEntry> _entries = const <QuickReplyEntry>[];
  bool _loading = true;

  dynamic get l10n => S.of(context);

  @override
  void initState() {
    super.initState();
    _loadEntries();
  }

  Future<void> _loadEntries() async {
    final entries = await DesktopQuickReplyStore.instance.loadEntries();
    if (!mounted) {
      return;
    }
    setState(() {
      _entries = entries;
      _loading = false;
    });
  }

  Future<void> _saveEntries(List<QuickReplyEntry> entries) async {
    await DesktopQuickReplyStore.instance.saveEntries(entries);
    if (!mounted) {
      return;
    }
    setState(() {
      _entries = entries;
    });
  }

  Future<void> _handleAdd() async {
    final QuickReplyEntry? result = await showDesktopQuickReplyEditor(context);
    if (result == null) {
      return;
    }
    final next = [..._entries, result];
    await _saveEntries(next);
  }

  Future<void> _handleEdit(QuickReplyEntry entry) async {
    final QuickReplyEntry? result =
        await showDesktopQuickReplyEditor(context, entry: entry);
    if (result == null) {
      return;
    }
    final next = _entries
        .map((e) => e.id == result.id ? result : e)
        .toList(growable: false);
    await _saveEntries(next);
  }

  Future<void> _handleDelete(QuickReplyEntry entry) async {
    final bool confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(l10n.quickReplyDeleteTitle),
            content: Text(l10n.quickReplyDeleteConfirm(entry.title)),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(l10n.quickReplyCancel),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(l10n.quickReplyDeleteTitle),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed) {
      return;
    }
    final next = _entries.where((element) => element.id != entry.id).toList();
    await _saveEntries(next);
  }

  Future<void> _handleClearAll() async {
    if (_entries.isEmpty) {
      Fluttertoast.showToast(msg: l10n.quickReplyNoData);
      return;
    }
    final bool confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(l10n.quickReplyClearTitle),
            content: Text(l10n.quickReplyClearConfirm),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(l10n.quickReplyCancel),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(l10n.quickReplyClearTitle),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed) {
      return;
    }
    await _saveEntries(const <QuickReplyEntry>[]);
    Fluttertoast.showToast(msg: l10n.quickReplyClearSuccess);
  }

  Future<void> _handleImport() async {
    try {
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['txt'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) {
        return;
      }
      final PlatformFile file = result.files.first;
      String? raw;
      if (file.bytes != null) {
        raw = utf8.decode(file.bytes!);
      } else if (file.path != null) {
        raw = await File(file.path!).readAsString();
      }
      if (raw == null || raw.isEmpty) {
        Fluttertoast.showToast(msg: l10n.quickReplyImportFailedEmpty);
        return;
      }
      final List<QuickReplyEntry> imported = _parseImportPayload(raw);
      if (imported.isEmpty) {
        Fluttertoast.showToast(msg: l10n.quickReplyImportFinishedEmpty);
        return;
      }
      await _saveEntries(imported);
      Fluttertoast.showToast(
          msg: l10n.quickReplyImportFinishedCount(imported.length));
    } catch (error) {
      Fluttertoast.showToast(
          msg: l10n.quickReplyImportFailedMessage(error.toString()));
    }
  }

  Future<void> _handleExport() async {
    if (_entries.isEmpty) {
      Fluttertoast.showToast(msg: l10n.quickReplyExportNoData);
      return;
    }
    try {
      final String? savePath = await FilePicker.platform.saveFile(
        dialogTitle: l10n.quickReplyExportDialogTitle,
        fileName: l10n.quickReplyExportFileName,
        type: FileType.custom,
        allowedExtensions: const ['txt'],
      );
      if (savePath == null) {
        return;
      }
      await File(savePath).writeAsString(_buildExportPayload(_entries));
      Fluttertoast.showToast(msg: l10n.quickReplyExportSuccess);
    } catch (error) {
      Fluttertoast.showToast(
          msg: l10n.quickReplyExportFailedMessage(error.toString()));
    }
  }

  Future<void> _handleExportTemplate() async {
    try {
      final String? savePath = await FilePicker.platform.saveFile(
        dialogTitle: l10n.quickReplyExportDialogTitle,
        fileName: l10n.quickReplyTemplateFileName,
        type: FileType.custom,
        allowedExtensions: const ['txt'],
      );
      if (savePath == null) {
        return;
      }
      final sample = [
        QuickReplyEntry.create(
            title: l10n.quickReplyTemplateSampleTitle(1),
            contents: [
              l10n.quickReplyTemplateSampleContent(1),
              l10n.quickReplyTemplateSampleContentLine2(1),
            ]),
        QuickReplyEntry.create(
            title: l10n.quickReplyTemplateSampleTitle(2),
            contents: [l10n.quickReplyTemplateSampleContent(2)]),
        QuickReplyEntry.create(
            title: l10n.quickReplyTemplateSampleTitle(3),
            contents: [l10n.quickReplyTemplateSampleContent(3)]),
        QuickReplyEntry.create(
            title: l10n.quickReplyTemplateSampleTitle(4),
            contents: [l10n.quickReplyTemplateSampleContent(4)]),
      ];
      await File(savePath).writeAsString(_buildExportPayload(sample));
      Fluttertoast.showToast(msg: l10n.quickReplyTemplateExported);
    } catch (error) {
      Fluttertoast.showToast(
          msg: l10n.quickReplyExportFailedMessage(error.toString()));
    }
  }

  List<QuickReplyEntry> _parseImportPayload(String raw) {
    final List<String> blocks = raw.split(RegExp(r'-{4,}'));
    final List<QuickReplyEntry> imported = [];
    for (final block in blocks) {
      final String trimmed = block.trim();
      if (trimmed.isEmpty) {
        continue;
      }
      final int dividerIndex = trimmed.indexOf('|');
      if (dividerIndex <= 0 || dividerIndex >= trimmed.length - 1) {
        continue;
      }
      final String title = trimmed.substring(0, dividerIndex).trim();
      final String contentsRaw = trimmed.substring(dividerIndex + 1).trim();
      if (title.isEmpty || contentsRaw.isEmpty) {
        continue;
      }
      final List<String> contents = contentsRaw
          .split('(++)')
          .map((e) => e.trim())
          .where((element) => element.isNotEmpty)
          .toList(growable: false);
      if (contents.isEmpty) {
        continue;
      }
      imported.add(QuickReplyEntry.create(title: title, contents: contents));
    }
    return imported;
  }

  String _buildExportPayload(List<QuickReplyEntry> entries) {
    final buffer = StringBuffer();
    for (final entry in entries) {
      final contentsJoined = entry.contents.join('(++)');
      buffer.write('${entry.title}|$contentsJoined');
      buffer.write('\n----\n');
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 48, vertical: 32),
      child: SizedBox(
        width: 1000,
        height: 700,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: Color(0xffe5e6eb)),
                ),
              ),
              child: Row(
                children: [
                  Text(
                    l10n.quickReplyManageTitle,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF333333),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    tooltip: l10n.quickReplyClose,
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: RichText(
                text: TextSpan(
                  style:
                      const TextStyle(fontSize: 14, color: Color(0xFF666666)),
                  children: [
                    TextSpan(
                      text: l10n.quickReplyManageIntro,
                    ),
                    const TextSpan(text: '  '),
                    TextSpan(
                      text: l10n.quickReplyManageSaveTemplate,
                      style: const TextStyle(color: Color(0xFF337eff)),
                      recognizer: TapGestureRecognizer()
                        ..onTap = _handleExportTemplate,
                    ),
                  ],
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Divider(color: Color(0xffe5e6eb), height: 1),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                children: [
                  _buildActionButton(l10n.quickReplyManageAdd, _handleAdd,
                      color: const Color(0xFF337eff)),
                  const SizedBox(width: 12),
                  _buildActionButton(l10n.quickReplyManageImport, _handleImport,
                      color: const Color(0xff59b55f)),
                  const SizedBox(width: 12),
                  _buildActionButton(l10n.quickReplyManageExport, _handleExport,
                      color: const Color(0xff59b55f)),
                  const SizedBox(width: 12),
                  _buildActionButton(
                      l10n.quickReplyManageClear, _handleClearAll,
                      color: const Color(0xFFD23B3B)),
                  const Spacer(),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _entries.isEmpty
                      ? Center(
                          child: Text(
                            l10n.quickReplyNoData,
                            style: const TextStyle(
                                color: Color(0xFF999999), fontSize: 14),
                          ),
                        )
                      : Scrollbar(
                          child: ListView.separated(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 12),
                            itemCount: _entries.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final entry = _entries[index];
                              return _QuickReplyTile(
                                entry: entry,
                                onEdit: () => _handleEdit(entry),
                                onDelete: () => _handleDelete(entry),
                              );
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(String label, Future<void> Function() onTap,
      {required Color color}) {
    return ElevatedButton(
      onPressed: () {
        onTap();
      },
      style: ElevatedButton.styleFrom(
        elevation: 0,
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      child: Text(label, style: const TextStyle(fontSize: 14)),
    );
  }
}

class _QuickReplyTile extends StatelessWidget {
  const _QuickReplyTile({
    required this.entry,
    required this.onEdit,
    required this.onDelete,
  });

  final QuickReplyEntry entry;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFE5E6EB)),
        borderRadius: BorderRadius.circular(8),
        color: Colors.white,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: const BoxDecoration(
              color: Color(0x14337EFF),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              ),
            ),
            child: Row(
              children: [
                Text(
                  l10n.quickReplyTitleLabel,
                  style:
                      const TextStyle(fontSize: 16, color: Color(0xFF666666)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    entry.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF333333),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                TextButton(
                    onPressed: onEdit, child: Text(l10n.quickReplyEditTitle)),
                const SizedBox(width: 4),
                TextButton(
                  onPressed: onDelete,
                  style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFFD23B3B)),
                  child: Text(l10n.quickReplyDeleteTitle),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.quickReplyContentLabel,
                  style:
                      const TextStyle(fontSize: 16, color: Color(0xFF666666)),
                ),
                const SizedBox(width: 12),
                Expanded(child: _QuickReplyPreview(contents: entry.contents)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickReplyPreview extends StatelessWidget {
  const _QuickReplyPreview({required this.contents});

  final List<String> contents;

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    if (contents.isEmpty) {
      return Text(l10n.quickReplyPreviewNoContent,
          style: const TextStyle(fontSize: 16, color: Color(0xFF999999)));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int index = 0; index < contents.length; index++) ...[
          _buildContentItem(contents[index], context),
          if (index != contents.length - 1) const SizedBox(height: 6),
        ],
      ],
    );
  }

  Widget _buildContentItem(String value, BuildContext context) {
    final l10n = S.of(context);
    if (value.startsWith(kQuickReplyImagePrefix)) {
      final path = value.substring(kQuickReplyImagePrefix.length).trim();
      if (path.isEmpty) {
        return _buildImagePlaceholder(l10n.quickReplyImageInvalid);
      }
      final file = File(path);
      if (!file.existsSync()) {
        return _buildImagePlaceholder(l10n.quickReplyImageNotFound);
      }
      return Container(
        constraints: const BoxConstraints(maxWidth: 180, maxHeight: 180),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0x14000000)),
        ),
        clipBehavior: Clip.hardEdge,
        child: Image.file(
          file,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return _buildImagePlaceholder(l10n.quickReplyImageLoadFailed);
          },
        ),
      );
    }
    return Text(
      value,
      style: const TextStyle(fontSize: 16, color: Color(0xFF333333)),
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildImagePlaceholder(String message) {
    return Row(
      children: [
        const Icon(Icons.broken_image_outlined,
            size: 16, color: Color(0xFF909399)),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            message,
            style: const TextStyle(fontSize: 16, color: Color(0xFF999999)),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
