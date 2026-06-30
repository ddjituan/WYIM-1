import 'dart:io';

import 'package:common/utils/composing_safe_length_formatter.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'quick_reply_store.dart';
import '../../../l10n/S.dart';

Future<QuickReplyEntry?> showDesktopQuickReplyEditor(
  BuildContext context, {
  QuickReplyEntry? entry,
}) {
  return showDialog<QuickReplyEntry>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _DesktopQuickReplyEditorDialog(entry: entry),
  );
}

class _DesktopQuickReplyEditorDialog extends StatefulWidget {
  const _DesktopQuickReplyEditorDialog({this.entry});

  final QuickReplyEntry? entry;

  @override
  State<_DesktopQuickReplyEditorDialog> createState() =>
      _DesktopQuickReplyEditorDialogState();
}

class _DesktopQuickReplyEditorDialogState
    extends State<_DesktopQuickReplyEditorDialog> {
  static const List<String> _emojiPalette = [
    '😀',
    '😁',
    '😂',
    '🤣',
    '😃',
    '😄',
    '😅',
    '😆',
    '😉',
    '😊',
    '😍',
    '😘',
    '😗',
    '😙',
    '😚',
    '🙂',
    '🤗',
    '🤩',
    '🤔',
    '🤨',
    '😐',
    '😑',
    '😶',
    '🙄',
    '😏',
    '😣',
    '😥',
    '😮',
    '🤐',
    '😯',
    '😪',
    '😫',
  ];

  late TextEditingController _titleController;
  late List<_ContentItem> _items;
  String? _titleError;
  String? _contentError;
  int _focusedIndex = -1;
  bool _showEmojiPanel = false;

  dynamic get l10n => S.of(context);

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.entry?.title ?? '');
    _items = _initialItems(widget.entry?.contents ?? const <String>[]);
    if (_items.isEmpty) {
      final item = _ContentItem.text('');
      _attachFocusListener(item);
      _items.add(item);
    }
  }

  @override
  void dispose() {
    for (final item in _items) {
      item.dispose();
    }
    _titleController.dispose();
    super.dispose();
  }

  List<_ContentItem> _initialItems(List<String> contents) {
    return contents.map((value) {
      if (value.startsWith(kQuickReplyImagePrefix)) {
        final path = value.substring(kQuickReplyImagePrefix.length);
        return _ContentItem.image(path);
      }
      final item = _ContentItem.text(value);
      _attachFocusListener(item);
      return item;
    }).toList(growable: true);
  }

  void _attachFocusListener(_ContentItem item) {
    item.focusNode?.addListener(() {
      if (!mounted) return;
      setState(() {
        if (item.focusNode?.hasFocus ?? false) {
          _focusedIndex = _items.indexOf(item);
          _showEmojiPanel = false;
        }
      });
    });
  }

  bool get _hasContentFocus =>
      _items.any((element) => element.focusNode?.hasFocus ?? false);

  void _addTextItem() {
    setState(() {
      final item = _ContentItem.text('');
      _attachFocusListener(item);
      _items.add(item);
      _focusedIndex = _items.length - 1;
      Future.microtask(() => item.focusNode?.requestFocus());
    });
  }

  Future<void> _addImageItem() async {
    final FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
    );
    if (result == null || result.files.isEmpty) {
      return;
    }
    final PlatformFile file = result.files.first;
    final String? path = file.path;
    if (path == null || path.isEmpty) {
      return;
    }
    setState(() {
      _items.add(_ContentItem.image(path));
      _focusedIndex = _items.length - 1;
    });
  }

  Future<void> _replaceImage(int index) async {
    final FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
    );
    if (result == null || result.files.isEmpty) {
      return;
    }
    final String? path = result.files.first.path;
    if (path == null || path.isEmpty) {
      return;
    }
    setState(() {
      _items[index] = _ContentItem.image(path);
    });
  }

  void _moveUp(int index) {
    if (index <= 0) {
      return;
    }
    setState(() {
      final item = _items.removeAt(index);
      _items.insert(index - 1, item);
      _focusedIndex = index - 1;
    });
  }

  void _moveDown(int index) {
    if (index >= _items.length - 1) {
      return;
    }
    setState(() {
      final item = _items.removeAt(index);
      _items.insert(index + 1, item);
      _focusedIndex = index + 1;
    });
  }

  void _remove(int index) {
    if (_items.length == 1) {
      // 保留至少一条，清空文本内容
      final item = _items.first;
      if (!item.isImage && item.controller != null) {
        setState(() {
          item.controller!.clear();
        });
      }
      return;
    }
    setState(() {
      final item = _items.removeAt(index);
      item.dispose();
      if (_focusedIndex >= _items.length) {
        _focusedIndex = _items.length - 1;
      }
    });
  }

  void _insertEmoji(String emoji) {
    if (_focusedIndex < 0 || _focusedIndex >= _items.length) {
      return;
    }
    final item = _items[_focusedIndex];
    if (item.isImage || item.controller == null) {
      return;
    }
    final controller = item.controller!;
    final selection = controller.selection;
    final text = controller.text;
    final int start = selection.isValid ? selection.start : text.length;
    final int end = selection.isValid ? selection.end : start;
    final newText = text.replaceRange(start, end, emoji);
    controller.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: start + emoji.length),
    );
  }

  void _toggleEmojiPanel() {
    if (!_hasContentFocus && _items.isNotEmpty) {
      final firstTextIndex = _items.indexWhere(
          (element) => !element.isImage && element.controller != null);
      if (firstTextIndex >= 0) {
        _focusedIndex = firstTextIndex;
        _items[firstTextIndex].focusNode?.requestFocus();
      }
    }
    setState(() {
      _showEmojiPanel = !_showEmojiPanel;
    });
  }

  void _validateAndSubmit() {
    final title = _titleController.text.trim();
    final List<String> contents = _items
        .map((item) => item.toContentString())
        .where((value) => value.trim().isNotEmpty)
        .toList();

    setState(() {
      _titleError = title.isEmpty ? l10n.quickReplyTitleRequired : null;
      _contentError = contents.isEmpty ? l10n.quickReplyContentRequired : null;
    });

    if (_titleError != null || _contentError != null) {
      return;
    }

    final QuickReplyEntry result = widget.entry == null
        ? QuickReplyEntry.create(title: title, contents: contents)
        : widget.entry!.copyWith(title: title, contents: contents);
    Navigator.of(context).pop(result);
  }

  void _handleCancel() {
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 48, vertical: 32),
      backgroundColor: Colors.transparent,
      child: Material(
        borderRadius: BorderRadius.circular(10),
        color: Colors.white,
        child: SizedBox(
          width: 1000,
          height: 700,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context),
              Expanded(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTitleSection(),
                      const SizedBox(height: 16),
                      Expanded(child: _buildContentSection()),
                      if (_contentError != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _contentError!,
                          style: const TextStyle(
                            color: Color(0xFFD23B3B),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              _buildFooter(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        color: Color(0xFFF7F8FF),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(10),
          topRight: Radius.circular(10),
        ),
      ),
      child: Row(
        children: [
          Text(
            widget.entry == null
                ? l10n.quickReplyAddTitle
                : l10n.quickReplyEditTitle,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1D2129),
            ),
          ),
          const Spacer(),
          IconButton(
            tooltip: l10n.quickReplyClose,
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close, size: 20, color: Color(0xFF4E5969)),
          ),
        ],
      ),
    );
  }

  Widget _buildTitleSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text('*',
                style: TextStyle(color: Color(0xFFD23B3B), fontSize: 16)),
            const SizedBox(width: 4),
            Text(
              l10n.quickReplyTitleLabel,
              style: const TextStyle(fontSize: 16, color: Color(0xFF1D2129)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _titleController,
          maxLength: 32,
          maxLengthEnforcement: MaxLengthEnforcement.none,
          inputFormatters: const [ComposingSafeLengthFormatter(32)],
          decoration: InputDecoration(
            hintText: l10n.quickReplyTitleHint,
            errorText: _titleError,
            counterText: '',
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: const BorderSide(color: Color(0xFFE5E6EB)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: const BorderSide(color: Color(0xFFE5E6EB)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: const BorderSide(color: Color(0xFF337EFF)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildContentSection() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Text('*',
                    style: TextStyle(color: Color(0xFFD23B3B), fontSize: 16)),
                const SizedBox(width: 4),
                Text(l10n.quickReplyContentLabel,
                    style: const TextStyle(
                        fontSize: 16, color: Color(0xFF1D2129))),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: _hasContentFocus || _showEmojiPanel
                        ? const Color(0xFF337EFF)
                        : const Color(0xFFE5E6EB),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildContentToolbar(),
                          const Divider(height: 1, color: Color(0xFFE5E6EB)),
                          Expanded(child: _buildContentList()),
                        ],
                      ),
                      if (_showEmojiPanel)
                        Positioned(
                          left: 16,
                          top: 52,
                          child: _buildEmojiPanel(),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildContentToolbar() {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      color: const Color(0xFFF7F8FA),
      child: Row(
        children: [
          InkWell(
            onTap: _toggleEmojiPanel,
            borderRadius: BorderRadius.circular(4),
            child: const Padding(
              padding: EdgeInsets.all(6),
              child: Icon(Icons.emoji_emotions_outlined,
                  size: 20, color: Color(0xFF4E5969)),
            ),
          ),
          const SizedBox(width: 12),
          TextButton.icon(
            onPressed: _addTextItem,
            icon: const Icon(Icons.text_fields, size: 16),
            label: Text(l10n.quickReplyAddText),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF1D2129),
            ),
          ),
          const SizedBox(width: 4),
          TextButton.icon(
            onPressed: _addImageItem,
            icon: const Icon(Icons.image_outlined, size: 16),
            label: Text(l10n.quickReplyAddImage),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF1D2129),
            ),
          ),
          const Spacer(),
          Text(
            l10n.quickReplyItemCount(_items.length),
            style: const TextStyle(fontSize: 12, color: Color(0xFF86909C)),
          ),
        ],
      ),
    );
  }

  Widget _buildEmojiPanel() {
    return Material(
      elevation: 6,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 280,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE5E6EB)),
        ),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _emojiPalette
              .map(
                (emoji) => GestureDetector(
                  onTap: () => setState(() {
                    _insertEmoji(emoji);
                  }),
                  child: Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F3F5),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(emoji, style: const TextStyle(fontSize: 20)),
                  ),
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  Widget _buildContentList() {
    return Scrollbar(
      thumbVisibility: true,
      child: ListView.builder(
        padding: EdgeInsets.zero,
        itemCount: _items.length,
        itemBuilder: (context, index) {
          final item = _items[index];
          return Container(
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                top: index == 0
                    ? BorderSide.none
                    : const BorderSide(color: Color(0xFFE5E6EB)),
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: item.isImage
                ? _buildImageItem(item, index)
                : _buildTextItem(item, index),
          );
        },
      ),
    );
  }

  Widget _buildTextItem(_ContentItem item, int index) {
    final bool canMoveUp = index > 0;
    final bool canMoveDown = index < _items.length - 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF7F8FA),
            borderRadius: BorderRadius.circular(6),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: item.controller,
                  focusNode: item.focusNode,
                  maxLines: null,
                  keyboardType: TextInputType.multiline,
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: l10n.quickReplyContentHint,
                  ),
                ),
              ),
              _buildActionIcon(
                  Icons.keyboard_arrow_up, canMoveUp, () => _moveUp(index)),
              _buildActionIcon(Icons.keyboard_arrow_down, canMoveDown,
                  () => _moveDown(index)),
              _buildActionIcon(
                  Icons.delete_outline, true, () => _remove(index)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildImageItem(_ContentItem item, int index) {
    final bool canMoveUp = index > 0;
    final bool canMoveDown = index < _items.length - 1;
    final path = item.imagePath ?? '';
    final file = File(path);
    final exists = file.existsSync();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            color: const Color(0xFFF2F3F5),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFE5E6EB)),
          ),
          alignment: Alignment.center,
          child: exists
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.file(file, fit: BoxFit.cover),
                )
              : Text(
                  l10n.quickReplyImageNotFound,
                  style:
                      const TextStyle(color: Color(0xFF86909C), fontSize: 12),
                ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F8FA),
                  borderRadius: BorderRadius.circular(6),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    SelectableText(
                      path.isEmpty ? l10n.quickReplyImagePathInvalid : path,
                      style: const TextStyle(
                          fontSize: 13, color: Color(0xFF4E5969)),
                    ),
                    const Spacer(),
                    _buildActionIcon(Icons.keyboard_arrow_up, canMoveUp,
                        () => _moveUp(index)),
                    _buildActionIcon(Icons.keyboard_arrow_down, canMoveDown,
                        () => _moveDown(index)),
                    _buildActionIcon(
                        Icons.delete_outline, true, () => _remove(index)),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: () => _replaceImage(index),
                icon: const Icon(Icons.refresh, size: 16),
                label: Text(l10n.quickReplyReplaceImage),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionIcon(IconData icon, bool enabled, VoidCallback onPressed) {
    return IconButton(
      icon: Icon(icon,
          size: 20,
          color: enabled ? const Color(0xFF4E5969) : const Color(0xFFCDD0D6)),
      onPressed: enabled ? onPressed : null,
      tooltip: '',
    );
  }

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFE5E6EB))),
      ),
      child: Row(
        children: [
          const Spacer(),
          TextButton(
              onPressed: _handleCancel, child: Text(l10n.quickReplyCancel)),
          const SizedBox(width: 12),
          ElevatedButton(
            onPressed: _validateAndSubmit,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF337EFF),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            child: Text(l10n.quickReplySave),
          ),
        ],
      ),
    );
  }
}

class _ContentItem {
  _ContentItem.text(String initial)
      : isImage = false,
        controller = TextEditingController(text: initial),
        focusNode = FocusNode(),
        imagePath = null;

  _ContentItem.image(String path)
      : isImage = true,
        controller = null,
        focusNode = null,
        imagePath = path;

  final bool isImage;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? imagePath;

  String toContentString() {
    if (isImage) {
      final path = imagePath ?? '';
      if (path.isEmpty) {
        return '';
      }
      return '$kQuickReplyImagePrefix$path';
    }
    return controller?.text.trim() ?? '';
  }

  void dispose() {
    controller?.dispose();
    focusNode?.dispose();
  }
}
