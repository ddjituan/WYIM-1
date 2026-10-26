// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

/// 发送前统一压缩：最长边 1280、WebP lossy q82、剥离 EXIF（由压缩库处理）。
class ImageSendPrepare {
  ImageSendPrepare._();

  static const int maxEdge = 1280;

  static const int webpQuality = 82;

  static const String _stagingDirName = 'chat_outgoing_images';

  static const Duration _encodeTimeout = Duration(seconds: 20);

  static const Duration _stagingMaxAge = Duration(days: 1);

  static const int _stagingMaxBytes = 200 * 1024 * 1024;

  /// 文件不存在时返回 null；否则始终返回可发送路径（压缩失败则 [usedOriginal]）。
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

    final stagingDir = await _ensureStagingDirectory();
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final baseName = _stripExtension(
      _fileNameFromPath(displayName ?? trimmed, fallbackStamp: stamp),
    );
    final targetPath = '${stagingDir.path}/${baseName}_$stamp.webp';
    final targetFile = File(targetPath);

    String? conversionError;
    try {
      final optimized = await _encodeToWebp1280(source, targetFile)
          .timeout(_encodeTimeout);
      if (optimized != null) {
        return PreparedImageForSend(
          path: targetFile.path,
          fileName: '$baseName.webp',
          width: optimized.width,
          height: optimized.height,
          imageType: 'webp',
          usedOriginal: false,
          conversionError: null,
        );
      }
      conversionError = 'webp_encode_returned_empty';
    } on TimeoutException {
      conversionError = 'webp_encode_timeout';
      if (kDebugMode) {
        debugPrint('ImageSendPrepare encode timed out after $_encodeTimeout');
      }
    } catch (e, s) {
      conversionError = e.toString();
      if (kDebugMode) {
        debugPrint('ImageSendPrepare encode failed: $e\n$s');
      }
    }

    return _passthrough(source, displayName, conversionError: conversionError);
  }

  static Future<({int width, int height})?> _encodeToWebp1280(
    File source,
    File target,
  ) async {
    if (Platform.isAndroid || Platform.isIOS) {
      return _encodeWithFlutterImageCompress(source.path, target.path);
    }
    if (Platform.isMacOS) {
      final dims = await _encodeWithFlutterImageCompress(source.path, target.path);
      if (dims != null) {
        return dims;
      }
    }
    // Windows / Linux / macOS fallback：纯 Dart，无外部 cwebp 二进制。
    return _encodeWithDartImage(source, target);
  }

  static Future<({int width, int height})?> _encodeWithFlutterImageCompress(
    String sourcePath,
    String targetPath,
  ) async {
    final result = await FlutterImageCompress.compressAndGetFile(
      sourcePath,
      targetPath,
      minWidth: maxEdge,
      minHeight: maxEdge,
      quality: webpQuality,
      format: CompressFormat.webp,
      keepExif: false,
    );
    if (result == null || !File(result.path).existsSync()) {
      return null;
    }
    if (result.path != targetPath) {
      await File(result.path).copy(targetPath);
    }
    return _readImageDimensions(targetPath);
  }

  static Future<({int width, int height})?> _encodeWithDartImage(
    File source,
    File target,
  ) async {
    // 在 isolate 内读文件/编码/写盘，避免主 isolate 拷贝整图导致转圈停住。
    final encoded = await compute(
      _encodeWebpFileInIsolate,
      (
        sourcePath: source.path,
        targetPath: target.path,
        maxEdge: maxEdge,
        quality: webpQuality,
      ),
    );
    if (encoded == null) {
      throw StateError('dart_webp_encode_failed');
    }
    if (!target.existsSync()) {
      return null;
    }
    return encoded;
  }

  static PreparedImageForSend _passthrough(
    File source,
    String? displayName, {
    String? conversionError,
  }) {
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
      conversionError: conversionError,
    );
  }

  static Future<({int width, int height})?> _readImageDimensions(
      String path) async {
    try {
      return await compute(_readImageDimensionsInIsolate, path);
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
    unawaited(_pruneStagingDirectory(dir));
    return dir;
  }

  static Future<void> _pruneStagingDirectory(Directory dir) async {
    try {
      if (!dir.existsSync()) {
        return;
      }
      final cutoff = DateTime.now().subtract(_stagingMaxAge);
      final files = dir
          .listSync()
          .whereType<File>()
          .toList(growable: false);
      var totalBytes = 0;
      final stats = <({File file, DateTime modified, int size})>[];
      for (final file in files) {
        try {
          final stat = file.statSync();
          final modified = stat.modified;
          final size = stat.size;
          if (modified.isBefore(cutoff)) {
            file.deleteSync();
            continue;
          }
          totalBytes += size;
          stats.add((file: file, modified: modified, size: size));
        } catch (_) {}
      }
      if (totalBytes <= _stagingMaxBytes) {
        return;
      }
      stats.sort((a, b) => a.modified.compareTo(b.modified));
      for (final item in stats) {
        if (totalBytes <= _stagingMaxBytes) {
          break;
        }
        try {
          item.file.deleteSync();
          totalBytes -= item.size;
        } catch (_) {}
      }
    } catch (e, s) {
      if (kDebugMode) {
        debugPrint('ImageSendPrepare prune failed: $e\n$s');
      }
    }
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
    return 'image_$fallbackStamp.webp';
  }

  static String _stripExtension(String fileName) {
    final dot = fileName.lastIndexOf('.');
    if (dot <= 0) {
      return fileName;
    }
    return fileName.substring(0, dot);
  }
}

/// Isolate 入口：读原图 → 解码 → 校正方向 → 缩放 → 写出 lossy WebP。
({int width, int height})? _encodeWebpFileInIsolate(
  ({String sourcePath, String targetPath, int maxEdge, int quality}) input,
) {
  final sourceBytes = File(input.sourcePath).readAsBytesSync();
  final decoded = img.decodeImage(sourceBytes);
  if (decoded == null) {
    return null;
  }
  final oriented = img.bakeOrientation(decoded);
  final resized = _resizeToMaxEdge(oriented, input.maxEdge);
  final webpBytes = img.encodeWebP(
    resized,
    lossless: false,
    quality: input.quality,
  );
  if (webpBytes.isEmpty) {
    return null;
  }
  File(input.targetPath).writeAsBytesSync(webpBytes, flush: true);
  return (width: resized.width, height: resized.height);
}

({int width, int height})? _readImageDimensionsInIsolate(String path) {
  final bytes = File(path).readAsBytesSync();
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    return null;
  }
  return (width: decoded.width, height: decoded.height);
}

img.Image _resizeToMaxEdge(img.Image image, int edge) {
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

class PreparedImageForSend {
  const PreparedImageForSend({
    required this.path,
    required this.fileName,
    required this.width,
    required this.height,
    required this.imageType,
    this.usedOriginal = false,
    this.conversionError,
  });

  final String path;
  final String fileName;
  final int width;
  final int height;
  final String imageType;

  final bool usedOriginal;

  /// 非空表示压缩/转 WebP 失败，应提示用户但仍可继续发原图。
  final String? conversionError;
}
