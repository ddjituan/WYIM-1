import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:common/common.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:image_gallery_saver_plus/image_gallery_saver_plus.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:super_clipboard/super_clipboard.dart';

import 'package:nim_chatkit/services/message/chat_message.dart';

import '../l10n/S.dart';
import 'navigation_helper.dart';

/// Windows 上 `Formats.webp` 默认没有 windowsFormats，需显式注册才能被其它应用读到。
const SimpleFileFormat kClipboardWebpFormat = SimpleFileFormat(
  uniformTypeIdentifiers: ['org.webmproject.webp'],
  mimeTypes: ['image/webp'],
  windowsFormats: ['image/webp', 'WebP', 'WEBP'],
);

class MediaAttachmentActions {
  static bool _desktopSaveDialogActive = false;

  static Future<bool> copyImageToClipboard(NIMMessage message) async {
    if (message.messageType != NIMMessageType.image) {
      return false;
    }
    if (!NavigationHelper.isDesktop) {
      ChatToast.toast(S.of().chatMessageNonsupport);
      return false;
    }
    final clipboard = SystemClipboard.instance;
    if (clipboard == null) {
      ChatToast.toast(S.of().chatMessageNonsupport);
      return false;
    }
    final path = await _ensureImageFilePath(message);
    if (path == null) {
      ChatToast.toast(S.of().chatMessageNonsupport);
      return false;
    }
    try {
      final file = File(path);
      if (!file.existsSync()) {
        ChatToast.toast(S.of().chatMessageNonsupport);
        return false;
      }
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        ChatToast.toast(S.of().chatMessageNonsupport);
        return false;
      }
      final ext = _resolveImageExt(message, bytes);
      final item = DataWriterItem();
      var wrote = false;
      switch (ext) {
        case 'webp':
          item.add(kClipboardWebpFormat(bytes));
          wrote = true;
          break;
        case 'jpeg':
          item.add(Formats.jpeg(bytes));
          wrote = true;
          break;
        case 'gif':
          item.add(Formats.gif(bytes));
          wrote = true;
          break;
        case 'bmp':
          item.add(Formats.bmp(bytes));
          wrote = true;
          break;
        case 'png':
          item.add(Formats.png(bytes));
          wrote = true;
          break;
      }
      // PNG/JPEG/GIF 会被合成 DIB，多数 Windows 应用能粘。
      // WebP/BMP 等再补一份 PNG，避免画图、Word、微信粘不上。
      if (ext != 'png' && ext != 'jpeg' && ext != 'gif') {
        final pngBytes = await _toPngClipboardBytes(bytes);
        if (pngBytes != null && pngBytes.isNotEmpty) {
          item.add(Formats.png(pngBytes));
          wrote = true;
        }
      }
      if (!wrote) {
        ChatToast.toast(S.of().chatMessageNonsupport);
        return false;
      }
      await clipboard.write([item]);
      ChatToast.show(S.of().chatMessageCopySuccess);
      return true;
    } catch (_) {
      ChatToast.toast(S.of().chatMessageNonsupport);
      return false;
    }
  }

  static Future<bool> copyMessageTextToClipboard(NIMMessage message) async {
    final text = message.text;
    if (text == null || text.isEmpty) {
      return false;
    }
    await Clipboard.setData(ClipboardData(text: text));
    ChatToast.show(S.of().chatMessageCopySuccess);
    return true;
  }

  static Future<bool> copyMessageDataToClipboard(NIMMessage message) async {
    if (!NavigationHelper.isDesktop) {
      return false;
    }
    try {
      final json = const JsonEncoder.withIndent('  ').convert(message.toJson());
      await Clipboard.setData(ClipboardData(text: json));
      ChatToast.show(S.of().chatMessageCopySuccess);
      return true;
    } catch (_) {
      ChatToast.toast(S.of().chatMessageNonsupport);
      return false;
    }
  }

  static Future<bool> saveImage(NIMMessage message) async {
    if (message.messageType != NIMMessageType.image) {
      return false;
    }
    final path = await _ensureImageFilePath(message);
    if (path == null) {
      ChatToast.toast(S.of().chatMessageImageSaveFail);
      return false;
    }
    try {
      if (NavigationHelper.isDesktop) {
        final ext = _inferFileExtension(path, fallback: 'png');
        final defaultName =
            'image_${DateTime.now().millisecondsSinceEpoch}.$ext';
        final savePath =
            await _pickDesktopSavePath(defaultName, ext.replaceAll('.', ''));
        if (savePath == null) {
          return false;
        }
        final resolved = _normalizeSavePath(savePath, ext);
        await File(path).copy(resolved);
        ChatToast.toast(S.of().chatMessageImageSave);
        return true;
      }
      final file = File(path);
      if (!file.existsSync()) {
        ChatToast.toast(S.of().chatMessageImageSaveFail);
        return false;
      }
      final bytes = await file.readAsBytes();
      final name = 'image_${DateTime.now().millisecondsSinceEpoch}';
      final result = await ImageGallerySaverPlus.saveImage(bytes,
          name: name, quality: 100);
      final success = _isSaveResultSuccess(result);
      ChatToast.toast(success
          ? S.of().chatMessageImageSave
          : S.of().chatMessageImageSaveFail);
      return success;
    } catch (_) {
      ChatToast.toast(S.of().chatMessageImageSaveFail);
      return false;
    }
  }

  static Future<bool> saveVideo(NIMMessage message) async {
    if (message.messageType != NIMMessageType.video) {
      return false;
    }
    final path = await _ensureVideoFilePath(message);
    if (path == null) {
      ChatToast.toast(S.of().chatMessageVideoSaveFail);
      return false;
    }
    try {
      if (NavigationHelper.isDesktop) {
        final ext = _inferFileExtension(path, fallback: 'mp4');
        final defaultName =
            'video_${DateTime.now().millisecondsSinceEpoch}.$ext';
        final savePath =
            await _pickDesktopSavePath(defaultName, ext.replaceAll('.', ''));
        if (savePath == null) {
          return false;
        }
        final resolved = _normalizeSavePath(savePath, ext);
        await File(path).copy(resolved);
        ChatToast.toast(S.of().chatMessageVideoSave);
        return true;
      }
      final result = await ImageGallerySaverPlus.saveFile(path);
      final success = _isSaveResultSuccess(result);
      ChatToast.toast(success
          ? S.of().chatMessageVideoSave
          : S.of().chatMessageVideoSaveFail);
      return success;
    } catch (e) {
      ChatToast.toast(S.of().chatMessageVideoSaveFail);
      return false;
    }
  }

  static Future<String?> _ensureImageFilePath(NIMMessage message) async {
    final attachment = message.attachment;
    if (attachment is! NIMMessageImageAttachment) {
      return null;
    }
    final candidates = <String?>[attachment.path];
    for (final candidate in candidates) {
      if (candidate != null && candidate.isNotEmpty) {
        final file = File(candidate);
        if (file.existsSync()) {
          return candidate;
        }
      }
    }
    final params = NIMDownloadMessageAttachmentParams(
      attachment: attachment,
      type: NIMDownloadAttachmentType.nimDownloadAttachmentTypeSource,
      thumbSize: NIMSize(width: attachment.width, height: attachment.height),
      messageClientId: message.messageClientId,
    );
    try {
      final result =
          await NimCore.instance.storageService.downloadAttachment(params);
      final path = result.data ?? attachment.path;
      if (path != null && path.isNotEmpty && File(path).existsSync()) {
        return path;
      }
    } catch (_) {}
    return null;
  }

  static String? _checkVideoFileExists(String? path) {
    if (path == null || path.isEmpty) return null;
    if (File(path).existsSync()) return path;
    if (path.toLowerCase().endsWith('.mp4')) {
      final noExt = path.substring(0, path.length - 4);
      if (File(noExt).existsSync()) return noExt;
    } else {
      final withExt = '$path.mp4';
      if (File(withExt).existsSync()) return withExt;
    }
    return null;
  }

  static Future<String?> _ensureVideoFilePath(NIMMessage message) async {
    final attachment = message.attachment;
    if (attachment is! NIMMessageVideoAttachment) {
      return null;
    }
    final path = _checkVideoFileExists(attachment.path);
    if (path != null) {
      return path;
    }
    final params = NIMDownloadMessageAttachmentParams(
      attachment: attachment,
      type: NIMDownloadAttachmentType.nimDownloadAttachmentTypeSource,
      thumbSize: NIMSize(width: attachment.width, height: attachment.height),
      messageClientId: message.messageClientId,
    );
    try {
      final result =
          await NimCore.instance.storageService.downloadAttachment(params);
      final downloadPath =
          _checkVideoFileExists(result.data ?? attachment.path);
      if (downloadPath != null) {
        return downloadPath;
      }
    } catch (_) {}
    return null;
  }

  static Future<String?> _pickDesktopSavePath(
      String defaultName, String extensionWithoutDot) async {
    if (_desktopSaveDialogActive) {
      return null;
    }
    _desktopSaveDialogActive = true;
    try {
      final sanitizedExtension =
          extensionWithoutDot.replaceAll('.', '').toLowerCase();
      if (sanitizedExtension.isEmpty) {
        return await FilePicker.platform.saveFile(
          dialogTitle: S.of().chatMessageActionSave,
          fileName: defaultName,
        );
      }
      return await FilePicker.platform.saveFile(
        dialogTitle: S.of().chatMessageActionSave,
        fileName: defaultName,
        type: FileType.custom,
        allowedExtensions: [sanitizedExtension],
      );
    } catch (_) {
      return null;
    } finally {
      _desktopSaveDialogActive = false;
    }
  }

  static String _normalizeSavePath(String rawPath, String extension) {
    if (extension.isEmpty) {
      return rawPath;
    }
    final normalizedExt = extension.startsWith('.') ? extension : '.$extension';
    final lowerNormalized = normalizedExt.toLowerCase();
    if (rawPath.toLowerCase().endsWith(lowerNormalized)) {
      return rawPath;
    }
    final dotIndex = rawPath.lastIndexOf('.');
    if (dotIndex == -1) {
      return '$rawPath$normalizedExt';
    }
    return rawPath.substring(0, dotIndex) + normalizedExt;
  }

  static String _inferFileExtension(String? path, {String fallback = 'png'}) {
    if (path == null || path.isEmpty) {
      return fallback;
    }
    final sanitized = path.split('?').first;
    final dotIndex = sanitized.lastIndexOf('.');
    if (dotIndex >= 0 && dotIndex < sanitized.length - 1) {
      final ext = sanitized.substring(dotIndex + 1).toLowerCase();
      if (ext.isNotEmpty) {
        return ext;
      }
    }
    return fallback;
  }

  static bool _isSaveResultSuccess(dynamic result) {
    if (result is Map) {
      final flag = result['isSuccess'];
      if (flag is bool) {
        return flag;
      }
      if (flag is num) {
        return flag != 0;
      }
    }
    return result != null;
  }

  /// 优先附件 `ext`、消息 `ImageType`，不要用 `name`（可能是 paste_image_xxx.png 但实际是 webp）。
  static String _resolveImageExt(NIMMessage message, Uint8List bytes) {
    final attachment = message.attachment;
    if (attachment is NIMMessageImageAttachment) {
      final fromExt = _normalizeImageExt(attachment.ext);
      if (fromExt != null) {
        return fromExt;
      }
    }
    final fromServer = _imageTypeFromServerExtension(message.serverExtension);
    if (fromServer != null) {
      return fromServer;
    }
    return _detectImageExtFromBytes(bytes);
  }

  static String? _imageTypeFromServerExtension(String? serverExtension) {
    if (serverExtension == null || serverExtension.trim().isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(serverExtension);
      if (decoded is Map && decoded[ChatMessage.keyImageType] is String) {
        return _normalizeImageExt(decoded[ChatMessage.keyImageType] as String);
      }
    } catch (_) {}
    return null;
  }

  static String? _normalizeImageExt(String? raw) {
    if (raw == null) {
      return null;
    }
    var value = raw.trim().toLowerCase();
    if (value.isEmpty) {
      return null;
    }
    if (value.startsWith('.')) {
      value = value.substring(1);
    }
    if (value == 'jpg') {
      return 'jpeg';
    }
    const supported = {'png', 'jpeg', 'webp', 'gif', 'bmp'};
    if (supported.contains(value)) {
      return value;
    }
    return null;
  }

  static String _detectImageExtFromBytes(Uint8List bytes) {
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return 'webp';
    }
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return 'png';
    }
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return 'jpeg';
    }
    if (bytes.length >= 6 &&
        bytes[0] == 0x47 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46) {
      return 'gif';
    }
    if (bytes.length >= 2 && bytes[0] == 0x42 && bytes[1] == 0x4D) {
      return 'bmp';
    }
    return 'png';
  }

  static Future<Uint8List?> _toPngClipboardBytes(Uint8List bytes) async {
    ui.Codec? codec;
    ui.Image? image;
    try {
      codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      image = frame.image;
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      if (png == null) {
        return null;
      }
      return png.buffer.asUint8List();
    } catch (_) {
      return null;
    } finally {
      image?.dispose();
      codec?.dispose();
    }
  }
}
