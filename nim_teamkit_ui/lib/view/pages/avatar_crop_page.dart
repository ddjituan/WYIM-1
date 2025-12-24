import 'dart:io';
import 'dart:typed_data';

import 'package:common/utils/toast.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:netease_common_ui/widgets/transparent_scaffold.dart';

import '../../l10n/S.dart';

class AvatarCropPage extends StatefulWidget {
  final String imagePath;

  const AvatarCropPage({Key? key, required this.imagePath}) : super(key: key);

  @override
  State<StatefulWidget> createState() => _AvatarCropPageState();
}

class _AvatarCropPageState extends State<AvatarCropPage> {
  final GlobalKey<ExtendedImageEditorState> _editorKey =
      GlobalKey<ExtendedImageEditorState>();
  bool _processing = false;

  Future<void> _handleSave() async {
    final state = _editorKey.currentState;
    if (state == null || _processing) {
      return;
    }
    setState(() {
      _processing = true;
    });
    try {
      final data = await _cropImageData(state);
      if (data == null || data.isEmpty) {
        ChatToast.toast(S.of(context).avatarEditFailed);
        return;
      }
      final extIndex = widget.imagePath.lastIndexOf('.');
      final ext = (extIndex != -1 && extIndex < widget.imagePath.length - 1)
          ? widget.imagePath.substring(extIndex)
          : '.jpg';
      final dir = await Directory.systemTemp.createTemp('avatar_edit_');
      final file = File(
          '${dir.path}/avatar_${DateTime.now().millisecondsSinceEpoch}$ext');
      await file.writeAsBytes(data, flush: true);
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop<String>(file.path);
    } catch (e) {
      if (mounted) {
        ChatToast.toast(S.of(context).avatarEditFailed);
      }
    } finally {
      if (mounted) {
        setState(() {
          _processing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return TransparentScaffold(
      title: S.of(context).avatarEditTitle,
      leading: IconButton(
        onPressed: () {
          Navigator.of(context).pop();
        },
        icon: const Icon(Icons.close, size: 22, color: Color(0xFF666666)),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: TextButton(
            onPressed: _processing ? null : _handleSave,
            child: _processing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    S.of(context).avatarEditDone,
                    style:
                        const TextStyle(fontSize: 16, color: Color(0xFF337EFF)),
                  ),
          ),
        )
      ],
      body: Stack(
        children: [
          Container(
            color: Colors.black,
            alignment: Alignment.center,
            child: ExtendedImage.file(
              File(widget.imagePath),
              fit: BoxFit.contain,
              mode: ExtendedImageMode.editor,
              extendedImageEditorKey: _editorKey,
              cacheRawData: true,
              initEditorConfigHandler: (state) {
                return EditorConfig(
                  maxScale: 1,
                  cropRectPadding: const EdgeInsets.all(0),
                  cropAspectRatio: 1,
                  cornerColor: Colors.black45,
                  lineColor: Colors.white,
                  cornerSize: const Size(24, 2),
                  hitTestSize: 24,
                  initCropRectType: InitCropRectType.imageRect,
                  editorMaskColorHandler: (context, pointerDown) {
                    return Colors.black54;
                  },
                );
              },
            ),
          ),
          if (_processing)
            Positioned.fill(
              child: Container(
                color: Colors.black38,
              ),
            )
        ],
      ),
    );
  }

  Future<Uint8List?> _cropImageData(ExtendedImageEditorState state) async {
    final Uint8List? checkImageData = state.rawImageData;
    if (checkImageData != null) {
      final decoded = img.decodeImage(checkImageData);
      if (decoded != null && (decoded.width < 200 || decoded.height < 200)) {
        ChatToast.toast(S.of(context).avatarLowResolutionTip);
      }
    }
    final Rect? cropRect = state.getCropRect();
    final EditActionDetails? action = state.editAction;
    final Uint8List? rawImageData = state.rawImageData;

    if (cropRect == null || action == null || rawImageData == null) {
      return null;
    }

    img.Image? originalImage = img.decodeImage(rawImageData);
    if (originalImage == null) {
      return null;
    }

    final Rect? layoutRect = action.layoutRect;
    if (layoutRect == null) {
      return null;
    }
    final double scale = action.totalScale;
    final double displayWidth = originalImage.width / scale;
    final double displayHeight = originalImage.height / scale;
    final double imageOffsetX = (layoutRect.width - displayWidth) / 2.0;
    final double imageOffsetY = (layoutRect.height - displayHeight) / 2.0;

    final double cropLeft = (cropRect.left - imageOffsetX) * scale;
    final double cropTop = (cropRect.top - imageOffsetY) * scale;
    final double cropWidth = cropRect.width * scale;
    final double cropHeight = cropRect.height * scale;

    int x = cropLeft.round().clamp(0, originalImage.width - 1);
    int y = cropTop.round().clamp(0, originalImage.height - 1);
    int w = cropWidth.round().clamp(1, originalImage.width - x);
    int h = cropHeight.round().clamp(1, originalImage.height - y);

    final croppedImage = img.copyCrop(
      originalImage,
      x: x,
      y: y,
      width: w,
      height: h,
    );

    return Uint8List.fromList(img.encodeJpg(croppedImage, quality: 95));
  }
}
