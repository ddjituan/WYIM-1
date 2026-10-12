// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:common/global.dart';
import 'package:flutter/foundation.dart';
import 'package:nim_core_v2/nim_core.dart';

/// Windows：图片发送失败时追加写入 exe 同级目录下的 [logFileName]。
class ImageSendFailureLogger {
  ImageSendFailureLogger._();

  static const String logFileName = 'image_send_failure_log.txt';

  static File? _cachedLogFile;
  static bool _headerWritten = false;

  /// 应用启动时调用（仅 Windows）：删除旧日志，避免文件过大。
  static Future<void> resetLogFileOnStartup() async {
    if (!Platform.isWindows) {
      return;
    }
    _cachedLogFile = null;
    _headerWritten = false;
    try {
      final file = _logFileNextToExecutable();
      if (file.existsSync()) {
        await file.delete();
      }
      if (kDebugMode) {
        debugPrint(
            'ImageSendFailureLogger cleared on startup: ${file.path}');
      }
    } catch (e, s) {
      if (kDebugMode) {
        debugPrint('ImageSendFailureLogger reset failed: $e\n$s');
      }
    }
  }

  /// 日志文件路径（仅 Windows 有效）。
  static String? logFilePath() {
    if (!Platform.isWindows) {
      return null;
    }
    return _logFileNextToExecutable().path;
  }

  static Future<void> record({
    required String stage,
    String? reason,
    int? errorCode,
    String? errorDetails,
    String? sourcePath,
    String? conversationId,
    String? messageClientId,
    NIMMessage? message,
    Object? error,
    StackTrace? stackTrace,
    Map<String, String>? extra,
  }) async {
    if (!Platform.isWindows) {
      return;
    }
    try {
      final file = _resolveLogFile();
      if (!_headerWritten) {
        await _writeHeader(file);
        _headerWritten = true;
      }

      final buffer = StringBuffer();
      buffer.writeln(
          '==================== ${DateTime.now().toIso8601String()} ====================');
      buffer.writeln('stage: $stage');
      if (reason != null && reason.isNotEmpty) {
        buffer.writeln('reason: $reason');
      }
      if (errorCode != null) {
        buffer.writeln('errorCode: $errorCode');
      }
      if (errorDetails != null && errorDetails.isNotEmpty) {
        buffer.writeln('errorDetails: $errorDetails');
      }
      buffer.writeln('platform: ${Platform.operatingSystem}');
      buffer.writeln('osVersion: ${Platform.operatingSystemVersion}');
      buffer.writeln('executable: ${Platform.resolvedExecutable}');
      if (conversationId != null) {
        buffer.writeln('conversationId: $conversationId');
      }
      if (messageClientId != null) {
        buffer.writeln('messageClientId: $messageClientId');
      }

      final paths = <String>[];
      if (sourcePath != null && sourcePath.isNotEmpty) {
        paths.add(sourcePath);
      }
      if (message != null) {
        buffer.writeln('messageType: ${message.messageType}');
        buffer.writeln('sendingState: ${message.sendingState}');
        buffer.writeln(
            'attachmentUploadState: ${message.attachmentUploadState}');
        buffer.writeln('messageStatus: ${message.messageStatus}');
        final attachment = message.attachment;
        if (attachment is NIMMessageImageAttachment) {
          buffer.writeln('attachment.name: ${attachment.name}');
          buffer.writeln('attachment.width: ${attachment.width}');
          buffer.writeln('attachment.height: ${attachment.height}');
          buffer.writeln('attachment.url: ${attachment.url}');
          if (attachment.path?.isNotEmpty == true) {
            paths.add(attachment.path!);
          }
        }
      }

      for (final path in paths.toSet()) {
        buffer.writeln(await _describeLocalFile(path));
      }

      if (extra != null && extra.isNotEmpty) {
        buffer.writeln('--- extra ---');
        for (final entry in extra.entries) {
          buffer.writeln('${entry.key}: ${entry.value}');
        }
      }

      if (error != null) {
        buffer.writeln('--- exception ---');
        buffer.writeln(error.toString());
      }
      if (stackTrace != null) {
        buffer.writeln('--- stackTrace ---');
        buffer.writeln(stackTrace.toString());
      }
      buffer.writeln();

      await file.writeAsString(buffer.toString(), mode: FileMode.append, flush: true);
      if (kDebugMode) {
        debugPrint('ImageSendFailureLogger wrote to ${file.path}');
      }
    } catch (e, s) {
      if (kDebugMode) {
        debugPrint('ImageSendFailureLogger failed: $e\n$s');
      }
    }
  }

  static Future<void> _writeHeader(File file) async {
    final root = file.parent.path;
    final header = StringBuffer();
    header.writeln('Image send failure log (Windows)');
    header.writeln('exeDirectory: $root');
    header.writeln('logFile: ${file.path}');
    header.writeln('appName: ${Global.appName}');
    header.writeln('createdAt: ${DateTime.now().toIso8601String()}');
    header.writeln();
    await file.writeAsString(header.toString(), flush: true);
  }

  static File _logFileNextToExecutable() {
    final exeDir = File(Platform.resolvedExecutable).parent;
    return File('${exeDir.path}${Platform.pathSeparator}$logFileName');
  }

  static File _resolveLogFile() {
    return _cachedLogFile ??= _logFileNextToExecutable();
  }

  static Future<String> _describeLocalFile(String path) async {
    final file = File(path);
    if (!file.existsSync()) {
      return 'file: $path | exists=false';
    }
    try {
      final length = await file.length();
      final modified = await file.lastModified();
      return 'file: $path | exists=true | size=${length}B (${_formatBytes(length)}) | modified=$modified';
    } catch (e) {
      return 'file: $path | exists=true | statError=$e';
    }
  }

  static String _formatBytes(int bytes) {
    if (bytes < 1024) {
      return '${bytes}B';
    }
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)}KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)}MB';
  }
}
