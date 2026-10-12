// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

/// 发送前统一处理图片：桌面端加强处理，移动端尽量保持原图直发。
class ImageSendPrepare {
  ImageSendPrepare._();

  /// 仅对超过该最长边的图做缩小（不会放大）
  static const int maxEdge = 2048;

  static const int jpegQuality = 85;

  /// 移动端超过该体积才尝试压缩（此前能发的普通图通常低于此）
  static const int mobileOptimizeBytesThreshold = 3 * 1024 * 1024;

  /// 桌面端 PNG/BMP 或超过该体积才处理
  static const int desktopOptimizeBytesThreshold = 512 * 1024;

  static const String _stagingDirName = 'chat_outgoing_images';

  static const List<String> _exoticSuffixes = [
    '.webp',
    '.heic',
    '.heif',
    '.avif',
    '.tif',
    '.tiff',
  ];

  /// 文件存在时始终返回结果；优化失败则 [PreparedImageForSend.usedOriginal] 为 true。
  static Future<PreparedImageForSend?> prepare(
    String sourcePath, {
    String? displayName,
  }) async {
    final trimmed = sourcePath.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    final source = File(trimmed);
    if (!source.existsSync()) {
      return null;
    }

    if (!await _shouldOptimize(source)) {
      return _passthrough(source, displayName);
    }

    final optimized = await _tryOptimize(source, displayName);
    return optimized ?? _passthrough(source, displayName);
  }

  static Future<bool> _shouldOptimize(File file) async {
    final path = file.path.toLowerCase();
    final length = await file.length();

    if (_exoticSuffixes.any(path.endsWith)) {
      return true;
    }

    if (Platform.isWindows) {
      if (path.endsWith('.png') || path.endsWith('.bmp')) {
        return true;
      }
      return length >= desktopOptimizeBytesThreshold;
    }

    if (Platform.isAndroid || Platform.isIOS) {
      return length >= mobileOptimizeBytesThreshold;
    }

    return length >= desktopOptimizeBytesThreshold;
  }

  static Future<PreparedImageForSend?> _tryOptimize(
    File source,
    String? displayName,
  ) async {
    final stagingDir = await _ensureStagingDirectory();
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final baseName = _stripExtension(
      _fileNameFromPath(displayName ?? source.path, fallbackStamp: stamp),
    );
    final targetPath = '${stagingDir.path}/${baseName}_$stamp.jpg';
    final targetFile = File(targetPath);

    try {
      if (Platform.isWindows) {
        final resized = await _prepareOnWindows(source, targetFile);
        if (resized == null) {
          return null;
        }
        return PreparedImageForSend(
          path: targetFile.path,
          fileName: '$baseName.jpg',
          width: resized.width,
          height: resized.height,
          imageType: 'jpg',
          usedOriginal: false,
        );
      }

      final result = await FlutterImageCompress.compressAndGetFile(
        source.path,
        targetPath,
        minWidth: maxEdge,
        minHeight: maxEdge,
        quality: jpegQuality,
        format: CompressFormat.jpeg,
        keepExif: false,
      );
      if (result == null || !File(result.path).existsSync()) {
        return null;
      }
      final dims = await _readImageDimensions(result.path);
      return PreparedImageForSend(
        path: result.path,
        fileName: '$baseName.jpg',
        width: dims?.width ?? 0,
        height: dims?.height ?? 0,
        imageType: 'jpg',
        usedOriginal: false,
      );
    } catch (e, s) {
      if (kDebugMode) {
        debugPrint('ImageSendPrepare optimize failed: $e\n$s');
      }
      return null;
    }
  }

  static PreparedImageForSend _passthrough(File source, String? displayName) {
    final path = source.path;
    final fileName = displayName?.isNotEmpty == true
        ? displayName!
        : _fileNameFromPath(path, fallbackStamp: 0);
    return PreparedImageForSend(
      path: path,
      fileName: fileName,
      width: 0,
      height: 0,
      imageType: _imageTypeFromPath(path),
      usedOriginal: true,
    );
  }

  static Future<img.Image?> _prepareOnWindows(File source, File target) async {
    final sourceBytes = await source.readAsBytes();
    final decoded = img.decodeImage(sourceBytes);
    if (decoded == null) {
      return null;
    }
    final oriented = img.bakeOrientation(decoded);
    final resized = _resizeToMaxEdge(oriented, maxEdge);
    final encoded = img.encodeJpg(resized, quality: jpegQuality);
    await target.writeAsBytes(encoded, flush: true);
    return resized;
  }

  static img.Image _resizeToMaxEdge(img.Image image, int edge) {
    final w = image.width;
    final h = image.height;
    if (w <= edge && h <= edge) {
      return image;
    }
    if (w >= h) {
      final newW = edge;
      final newH = (h * edge / w).round().clamp(1, 1 << 20);
      return img.copyResize(image, width: newW, height: newH);
    }
    final newH = edge;
    final newW = (w * edge / h).round().clamp(1, 1 << 20);
    return img.copyResize(image, width: newW, height: newH);
  }

  static Future<({int width, int height})?> _readImageDimensions(
      String path) async {
    try {
      final bytes = await File(path).readAsBytes();
      final decoded = img.decodeImage(bytes);
      if (decoded == null) {
        return null;
      }
      return (width: decoded.width, height: decoded.height);
    } catch (_) {
      return null;
    }
  }

  static Future<Directory> _ensureStagingDirectory() async {
    final support = await getApplicationSupportDirectory();
    final dir = Directory('${support.path}/$_stagingDirName');
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  static String _imageTypeFromPath(String path) {
    final lower = path.toLowerCase();
    final dot = lower.lastIndexOf('.');
    if (dot >= 0 && dot < lower.length - 1) {
      return lower.substring(dot + 1);
    }
    return 'jpg';
  }

  static String _fileNameFromPath(String path, {required int fallbackStamp}) {
    final normalized = path.replaceAll('\\', '/');
    final segments = normalized.split('/');
    if (segments.isNotEmpty && segments.last.isNotEmpty) {
      return segments.last;
    }
    return 'image_$fallbackStamp.jpg';
  }

  static String _stripExtension(String fileName) {
    final dot = fileName.lastIndexOf('.');
    if (dot <= 0) {
      return fileName;
    }
    return fileName.substring(0, dot);
  }
}

class PreparedImageForSend {
  const PreparedImageForSend({
    required this.path,
    required this.fileName,
    required this.width,
    required this.height,
    required this.imageType,
    this.usedOriginal = false,
  });

  final String path;
  final String fileName;
  final int width;
  final int height;
  final String imageType;

  /// 未做优化、与选图路径一致（兼容原先能直发的图）
  final bool usedOriginal;
}
