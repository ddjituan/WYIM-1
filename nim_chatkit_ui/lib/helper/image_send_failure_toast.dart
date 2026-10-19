// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:common/error_code.dart';
import 'package:netease_common_ui/base/default_language.dart';
import 'package:nim_core_v2/nim_core.dart';

import '../l10n/S.dart';

enum ImageSendFailureDialogType { convert, send }

/// 图片发送/转换失败 Dialog 文案。
class ImageSendFailureMessage {
  ImageSendFailureMessage._();

  static String title(ImageSendFailureDialogType type) {
    final strings = S.of();
    switch (type) {
      case ImageSendFailureDialogType.convert:
        return strings.chatImageConvertFailed;
      case ImageSendFailureDialogType.send:
        return strings.chatImageSendFailed;
    }
  }

  /// 点「复制」时写入剪贴板的诊断文本，比弹窗标题更完整。
  static String copyText({
    required ImageSendFailureDialogType type,
    int? errorCode,
    String? errorDetails,
    String? reason,
    String? sourcePath,
    NIMMessage? message,
    Object? error,
    StackTrace? stackTrace,
    Map<String, String>? extra,
  }) {
    final buffer = StringBuffer();
    buffer.writeln('title: ${title(type)}');
    buffer.writeln('type: ${type.name}');
    buffer.writeln('time: ${DateTime.now().toIso8601String()}');
    buffer.writeln('platform: ${Platform.operatingSystem}');
    buffer.writeln('osVersion: ${Platform.operatingSystemVersion}');
    if (reason != null && reason.isNotEmpty) {
      buffer.writeln('reason: $reason');
    }
    if (errorCode != null) {
      buffer.writeln('errorCode: $errorCode');
      final fromCode = ErrorCode.message(
        errorCode,
        locale: CommonUIDefaultLanguage.commonDefaultLanguage,
      );
      if (fromCode.isNotEmpty) {
        buffer.writeln('errorMessage: $fromCode');
      }
    }
    if (errorDetails != null && errorDetails.trim().isNotEmpty) {
      buffer.writeln('errorDetails: ${_truncate(errorDetails.trim(), 4000)}');
    }
    if (sourcePath != null && sourcePath.isNotEmpty) {
      buffer.writeln('sourcePath: $sourcePath');
    }
    if (message != null) {
      buffer.writeln('messageClientId: ${message.messageClientId}');
      buffer.writeln('messageType: ${message.messageType}');
      buffer.writeln('sendingState: ${message.sendingState}');
      buffer.writeln('attachmentUploadState: ${message.attachmentUploadState}');
      buffer.writeln('messageStatus: ${message.messageStatus}');
      final attachment = message.attachment;
      if (attachment is NIMMessageImageAttachment) {
        buffer.writeln('attachment.name: ${attachment.name}');
        buffer.writeln('attachment.path: ${attachment.path}');
        buffer.writeln('attachment.url: ${attachment.url}');
        buffer.writeln('attachment.width: ${attachment.width}');
        buffer.writeln('attachment.height: ${attachment.height}');
      }
    }
    if (extra != null && extra.isNotEmpty) {
      for (final entry in extra.entries) {
        buffer.writeln('${entry.key}: ${entry.value}');
      }
    }
    if (error != null) {
      buffer.writeln('exception: ${_truncate(error.toString(), 4000)}');
    }
    if (stackTrace != null) {
      buffer.writeln('stackTrace:');
      buffer.writeln(_truncate(stackTrace.toString(), 4000));
    }
    final text = buffer.toString().trim();
    if (text.isEmpty) {
      return title(type);
    }
    return text;
  }

  static String _truncate(String text, int maxLen) {
    if (text.length <= maxLen) {
      return text;
    }
    return '${text.substring(0, maxLen)}…';
  }
}
