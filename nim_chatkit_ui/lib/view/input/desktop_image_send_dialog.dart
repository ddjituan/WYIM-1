import 'dart:math';

import 'package:extended_text_field/extended_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';
import 'package:nim_chatkit_ui/view/input/ne_special_text_span_builder.dart';

class DesktopImageSendDialogResult {
  const DesktopImageSendDialogResult({required this.caption});

  final String caption;
}

Future<DesktopImageSendDialogResult?> showDesktopImageSendDialog({
  required BuildContext context,
  required Uint8List bytes,
  required int width,
  required int height,
  required String title,
}) {
  return showDialog<DesktopImageSendDialogResult>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return _DesktopImageSendDialog(
        bytes: bytes,
        width: width,
        height: height,
        title: title,
      );
    },
  );
}

class _DesktopImageSendDialog extends StatefulWidget {
  const _DesktopImageSendDialog({
    required this.bytes,
    required this.width,
    required this.height,
    required this.title,
  });

  final Uint8List bytes;
  final int width;
  final int height;
  final String title;

  @override
  State<_DesktopImageSendDialog> createState() =>
      _DesktopImageSendDialogState();
}

class _DesktopImageSendDialogState extends State<_DesktopImageSendDialog> {
  late final TextEditingController _captionController;
  late final FocusNode _captionFocusNode;

  @override
  void initState() {
    super.initState();
    _captionController = TextEditingController();
    _captionFocusNode = FocusNode();
  }

  @override
  void dispose() {
    _captionController.dispose();
    _captionFocusNode.dispose();
    super.dispose();
  }

  void _cancel() {
    Navigator.of(context).pop();
  }

  void _send() {
    Navigator.of(context).pop(
      DesktopImageSendDialogResult(caption: _captionController.text.trim()),
    );
  }

  double _previewRatio() {
    if (widget.width <= 0 || widget.height <= 0) {
      return 1;
    }
    return (widget.width / widget.height).clamp(0.6, 1.6).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = S.of(context);
    final viewSize = MediaQuery.sizeOf(context);
    final horizontalInset = min(160.0, max(16.0, viewSize.width * 0.12));
    final verticalInset = min(120.0, max(12.0, viewSize.height * 0.06));
    final dialogMaxHeight = max(280.0, viewSize.height - verticalInset * 2);

    return Dialog(
      insetPadding: EdgeInsets.symmetric(
        horizontal: horizontalInset,
        vertical: verticalInset,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 460,
          maxHeight: dialogMaxHeight,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final imageMaxHeight =
                min(360.0, max(120.0, constraints.maxHeight - 250));
            return SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF111927),
                            ),
                          ),
                        ),
                        IconButton(
                          splashRadius: 18,
                          icon: const Icon(
                            Icons.close,
                            size: 18,
                            color: Color(0xFF9CA3AF),
                          ),
                          onPressed: _cancel,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      constraints: BoxConstraints(
                        minHeight: 120,
                        maxHeight: imageMaxHeight,
                      ),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F6FA),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE5E7EB)),
                      ),
                      child: Center(
                        child: AspectRatio(
                          aspectRatio: _previewRatio(),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.memory(
                              widget.bytes,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F6FA),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE5E7EB)),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: ExtendedTextField(
                        controller: _captionController,
                        focusNode: _captionFocusNode,
                        specialTextSpanBuilder: NeSpecialTextSpanBuilder(),
                        minLines: 1,
                        maxLines: 5,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.4,
                          color: Color(0xFF111927),
                        ),
                        keyboardType: TextInputType.multiline,
                        textInputAction: TextInputAction.newline,
                        decoration: InputDecoration(
                          isCollapsed: true,
                          border: InputBorder.none,
                          hintText: l10n.chatImageCaptionHint,
                          hintStyle: const TextStyle(
                            fontSize: 14,
                            height: 1.4,
                            color: Color(0xFF9CA3AF),
                          ),
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _cancel,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            child: Text(l10n.messageCancel),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            onPressed: _send,
                            style: FilledButton.styleFrom(
                              backgroundColor: theme.primaryColor,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            child: Text(l10n.chatMessageSendAction),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
