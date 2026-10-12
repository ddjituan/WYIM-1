// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'package:common/error_code.dart';
import 'package:netease_common_ui/base/default_language.dart';
import 'package:nim_core_v2/nim_core.dart';

/// 图片发送失败 Toast 文案（基础提示 + 简短原因）。
class ImageSendFailureToast {
  ImageSendFailureToast._();

  static String message({
    required String baseText,
    int? errorCode,
    String? errorDetails,
    String? reason,
    NIMMessage? message,
    Object? error,
  }) {
    final brief = _buildBrief(
      errorCode: errorCode,
      errorDetails: errorDetails,
      reason: reason,
      message: message,
      error: error,
    );
    if (brief == null || brief.isEmpty) {
      return baseText;
    }
    return '$baseText（$brief）';
  }

  static String? _buildBrief({
    int? errorCode,
    String? errorDetails,
    String? reason,
    NIMMessage? message,
    Object? error,
  }) {
    if (errorCode != null && errorCode != 0) {
      final fromCode = ErrorCode.message(
        errorCode,
        locale: CommonUIDefaultLanguage.commonDefaultLanguage,
      );
      if (fromCode.isNotEmpty) {
        return _truncate(fromCode, 48);
      }
      return '错误码 $errorCode';
    }

    final uploadState = message?.attachmentUploadState;
    if (uploadState != null &&
        uploadState != NIMMessageAttachmentUploadState.succeed) {
      final uploadBrief = _uploadStateBrief(uploadState);
      if (uploadBrief != null) {
        return uploadBrief;
      }
    }

    if (reason != null && reason.isNotEmpty) {
      final stageBrief = _reasonBrief(reason);
      if (stageBrief != null) {
        return stageBrief;
      }
    }

    if (errorDetails != null && errorDetails.trim().isNotEmpty) {
      return _truncate(errorDetails.trim(), 48);
    }

    if (error != null) {
      return _truncate(error.toString(), 48);
    }

    return null;
  }

  static String? _reasonBrief(String reason) {
    switch (reason) {
      case 'source_file_missing_or_empty':
        return '图片路径无效';
      case 'create_image_message_failed':
        return '无法创建图片消息';
      case 'sdk_send_message_failed':
        return 'SDK发送失败';
      case 'sdk_send_message_exception':
        return '发送过程异常';
      case 'message_sending_state_failed':
        return '上传或发送未完成';
      case 'resend_attachment_path_missing':
        return '本地图片已丢失';
      default:
        return null;
    }
  }

  static String? _uploadStateBrief(NIMMessageAttachmentUploadState state) {
    switch (state) {
      case NIMMessageAttachmentUploadState.failed:
        return '附件上传失败';
      case NIMMessageAttachmentUploadState.uploading:
        return '附件上传中断';
      default:
        return null;
    }
  }

  static String _truncate(String text, int maxLen) {
    if (text.length <= maxLen) {
      return text;
    }
    return '${text.substring(0, maxLen)}…';
  }
}
