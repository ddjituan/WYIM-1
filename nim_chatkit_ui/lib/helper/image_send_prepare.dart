// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:ffi';
import 'dart:io';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image/image.dart' as img;
import 'package:package_config/package_config.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// 发送前统一压缩：最长边 1280、WebP lossy q82、剥离 EXIF（由压缩库处理）。
class ImageSendPrepare {
  ImageSendPrepare._();

  static const int maxEdge = 1280;

  static const int webpQuality = 82;

  static const String _stagingDirName = 'chat_outgoing_images';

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
      final optimized = await _encodeToWebp1280(source, targetFile);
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
    return _encodeWithCwebp(source, target);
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

  static Future<({int width, int height})?> _encodeWithCwebp(
    File source,
    File target,
  ) async {
    final stagingDir = target.parent;
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final pngPath = '${stagingDir.path}/_cwebp_in_$stamp.png';

    final sourceBytes = await source.readAsBytes();
    final decoded = img.decodeImage(sourceBytes);
    if (decoded == null) {
      throw StateError('decode_image_failed');
    }
    final oriented = img.bakeOrientation(decoded);
    final resized = _resizeToMaxEdge(oriented, maxEdge);
    final pngBytes = img.encodePng(resized);
    final pngFile = File(pngPath);
    await pngFile.writeAsBytes(pngBytes, flush: true);

    try {
      final cwebp = await _resolveCwebpExecutable();
      if (cwebp == null) {
        throw StateError('cwebp_not_found');
      }
      final process = await Process.run(
        cwebp,
        [
          '-q',
          '$webpQuality',
          '-metadata',
          'none',
          pngPath,
          '-o',
          target.path,
        ],
        runInShell: false,
      );
      if (process.exitCode != 0) {
        throw StateError(
          'cwebp_exit_${process.exitCode}: ${process.stderr}',
        );
      }
      if (!target.existsSync()) {
        return null;
      }
      return (width: resized.width, height: resized.height);
    } finally {
      try {
        if (pngFile.existsSync()) {
          await pngFile.delete();
        }
      } catch (_) {}
    }
  }

  static Future<String?> _resolveCwebpExecutable() async {
    if (Platform.isWindows) {
      final exeDir = File(Platform.resolvedExecutable).parent;
      final besideExe = File('${exeDir.path}${Platform.pathSeparator}cwebp.exe');
      if (besideExe.existsSync()) {
        return besideExe.path;
      }
    } else if (Platform.isMacOS) {
      final exeDir = File(Platform.resolvedExecutable).parent;
      final besideExe = File('${exeDir.path}${Platform.pathSeparator}cwebp');
      if (besideExe.existsSync()) {
        return besideExe.path;
      }
    } else if (Platform.isLinux) {
      final exeDir = File(Platform.resolvedExecutable).parent;
      final besideExe = File('${exeDir.path}${Platform.pathSeparator}cwebp');
      if (besideExe.existsSync()) {
        return besideExe.path;
      }
    }

    final fromPath = await _which('cwebp');
    if (fromPath != null) {
      return fromPath;
    }

    return _cwebpFromWebpPackageCache();
  }

  static Future<String?> _which(String name) async {
    try {
      if (Platform.isWindows) {
        final result = await Process.run('where', [name], runInShell: true);
        if (result.exitCode == 0) {
          final line = result.stdout.toString().trim().split('\n').first.trim();
          if (line.isNotEmpty && File(line).existsSync()) {
            return line;
          }
        }
      } else {
        final result = await Process.run('which', [name]);
        if (result.exitCode == 0) {
          final path = result.stdout.toString().trim();
          if (path.isNotEmpty && File(path).existsSync()) {
            return path;
          }
        }
      }
    } catch (_) {}
    return null;
  }

  static Future<String?> _cwebpFromWebpPackageCache() async {
    try {
      final packageConfigPath = Platform.packageConfig;
      if (packageConfigPath == null) {
        return null;
      }
      final config = await loadPackageConfigUri(Uri.file(packageConfigPath));
      final pkg = config.packages.where((p) => p.name == 'webp').firstOrNull;
      if (pkg == null) {
        return null;
      }
      final root = pkg.root;
      if (root.scheme != 'file') {
        return null;
      }
      final rootPath = root.toFilePath();
      String subDir;
      String binaryName;
      if (Platform.isWindows) {
        subDir = 'windows-x64';
        binaryName = 'cwebp.exe';
      } else if (Platform.isMacOS) {
        subDir = Abi.current() == Abi.macosArm64 ? 'mac-arm64' : 'mac-x86-64';
        binaryName = 'cwebp';
      } else if (Platform.isLinux) {
        subDir = Abi.current() == Abi.linuxArm64 ? 'linux-aarch64' : 'linux-x86-64';
        binaryName = 'cwebp';
      } else {
        return null;
      }
      final candidate = File(p.join(rootPath, subDir, binaryName));
      if (candidate.existsSync()) {
        return candidate.path;
      }
    } catch (_) {}
    return null;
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
