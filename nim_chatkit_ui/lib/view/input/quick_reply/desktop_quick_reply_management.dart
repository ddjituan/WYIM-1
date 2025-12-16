import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:fluttertoast/fluttertoast.dart';

import 'desktop_quick_reply_editor.dart';
import 'quick_reply_store.dart';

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
            title: const Text('删除快捷回复'),
            content: Text('确定要删除 "${entry.title}" 吗？'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('取消'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('删除'),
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
      Fluttertoast.showToast(msg: '暂无快捷回复');
      return;
    }
    final bool confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('确认清空'),
            content: const Text('确认要清空所有快捷回复吗？'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('取消'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('清空'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed) {
      return;
    }
    await _saveEntries(const <QuickReplyEntry>[]);
    Fluttertoast.showToast(msg: '已清空');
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
        Fluttertoast.showToast(msg: '导入失败，文件为空');
        return;
      }
      final List<QuickReplyEntry> imported = _parseImportPayload(raw);
      if (imported.isEmpty) {
        Fluttertoast.showToast(msg: '导入完成：无有效数据');
        return;
      }
      await _saveEntries(imported);
      Fluttertoast.showToast(msg: '导入完成：共 ${imported.length} 条');
    } catch (error) {
      Fluttertoast.showToast(msg: '导入失败：$error');
    }
  }

  Future<void> _handleExport() async {
    if (_entries.isEmpty) {
      Fluttertoast.showToast(msg: '暂无可导出的数据');
      return;
    }
    try {
      final String? savePath = await FilePicker.platform.saveFile(
        dialogTitle: '选择保存位置',
        fileName: '快捷回复.txt',
        type: FileType.custom,
        allowedExtensions: const ['txt'],
      );
      if (savePath == null) {
        return;
      }
      await File(savePath).writeAsString(_buildExportPayload(_entries));
      Fluttertoast.showToast(msg: '导出成功');
    } catch (error) {
      Fluttertoast.showToast(msg: '导出失败：$error');
    }
  }

  Future<void> _handleExportTemplate() async {
    try {
      final String? savePath = await FilePicker.platform.saveFile(
        dialogTitle: '选择保存位置',
        fileName: '快捷回复模板.txt',
        type: FileType.custom,
        allowedExtensions: const ['txt'],
      );
      if (savePath == null) {
        return;
      }
      final sample = [
        QuickReplyEntry.create(title: '标题1', contents: ['内容1', '内容1第二行']),
        QuickReplyEntry.create(title: '标题2', contents: ['内容2']),
        QuickReplyEntry.create(title: '标题3', contents: ['内容3']),
        QuickReplyEntry.create(title: '标题4', contents: ['内容4']),
      ];
      await File(savePath).writeAsString(_buildExportPayload(sample));
      Fluttertoast.showToast(msg: '模板已导出');
    } catch (error) {
      Fluttertoast.showToast(msg: '导出失败：$error');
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
                  const Text(
                    '快捷回复',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF333333),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    tooltip: '关闭',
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
                    const TextSpan(
                      text: """预先设置一些常见问题的回复用语，帮助客服人员提高服务效率
对话界面双击快速发送,单击编辑框编辑发送
支持批量导入: 使用 | 分割标题与内容(标题|内容)，每项使用 ---- 分割；
如需多条内容，请在同一项中用 (++) 分割各条内容。""",
                    ),
                    const TextSpan(text: '  '),
                    TextSpan(
                      text: '保存模板',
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
                  _buildActionButton('+添加快捷回复', _handleAdd,
                      color: const Color(0xFF337eff)),
                  const SizedBox(width: 12),
                  _buildActionButton('↑批量导入快捷回复', _handleImport,
                      color: const Color(0xff59b55f)),
                  const SizedBox(width: 12),
                  _buildActionButton('↓批量导出快捷回复', _handleExport,
                      color: const Color(0xff59b55f)),
                  const SizedBox(width: 12),
                  _buildActionButton('-全部清空', _handleClearAll,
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
                      ? const Center(
                          child: Text(
                            '暂无快捷回复',
                            style: TextStyle(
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
                const Text(
                  '标题',
                  style: TextStyle(fontSize: 16, color: Color(0xFF666666)),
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
                TextButton(onPressed: onEdit, child: const Text('编辑')),
                const SizedBox(width: 4),
                TextButton(
                  onPressed: onDelete,
                  style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFFD23B3B)),
                  child: const Text('删除'),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '内容',
                  style: TextStyle(fontSize: 16, color: Color(0xFF666666)),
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
    if (contents.isEmpty) {
      return const Text('暂无内容',
          style: TextStyle(fontSize: 16, color: Color(0xFF999999)));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int index = 0; index < contents.length; index++) ...[
          _buildContentItem(contents[index]),
          if (index != contents.length - 1) const SizedBox(height: 6),
        ],
      ],
    );
  }

  Widget _buildContentItem(String value) {
    if (value.startsWith(kQuickReplyImagePrefix)) {
      final path = value.substring(kQuickReplyImagePrefix.length).trim();
      if (path.isEmpty) {
        return _buildImagePlaceholder('[无效图片]');
      }
      final file = File(path);
      if (!file.existsSync()) {
        return _buildImagePlaceholder('图片不存在');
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
            return _buildImagePlaceholder('图片加载失败');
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
