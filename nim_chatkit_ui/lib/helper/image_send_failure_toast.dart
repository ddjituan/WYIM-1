// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'package:common/error_code.dart';
import 'package:netease_common_ui/base/default_language.dart';
import 'package:nim_core_v2/nim_core.dart';

import '../l10n/S.dart';

enum ImageSendFailureDialogType { convert, send }

/// 图片发送/转换失败 Dialog 文案。
class ImageSendFailureMessage {
  ImageSendFailureMessage._();

  static String format({
    required ImageSendFailureDialogType type,
    int? errorCode,
    String? errorDetails,
    String? reason,
    NIMMessage? message,
    Object? error,
  }) {
    final detail = resolveErrorDetail(
      errorCode: errorCode,
      errorDetails: errorDetails,
      reason: reason,
      message: message,
      error: error,
    );
    final strings = S.of();
    switch (type) {
      case ImageSendFailureDialogType.convert:
        return strings.chatImageConvertFailedError(detail);
      case ImageSendFailureDialogType.send:
        return strings.chatImageSendFailedError(detail);
    }
  }

  static String resolveErrorDetail({
    int? errorCode,
    String? errorDetails,
    String? reason,
    NIMMessage? message,
    Object? error,
  }) {
    if (errorDetails != null && errorDetails.trim().isNotEmpty) {
      return _truncate(errorDetails.trim(), 500);
    }

    if (errorCode != null && errorCode != 0) {
      final fromCode = ErrorCode.message(
        errorCode,
        locale: CommonUIDefaultLanguage.commonDefaultLanguage,
      );
      if (fromCode.isNotEmpty) {
        return _truncate(fromCode, 500);
      }
      return '$errorCode';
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
      return reason;
    }

    if (error != null) {
      return _truncate(error.toString(), 500);
    }

    return S.of().chatImageFailureUnknownError;
  }

  static String? _reasonBrief(String reason) {
    final strings = S.of();
    switch (reason) {
      case 'source_file_missing_or_empty':
        return strings.chatImageFailureInvalidPath;
      case 'resend_attachment_path_missing':
        return strings.chatImageFailureMissingFile;
      default:
        return null;
    }
  }

  static String? _uploadStateBrief(NIMMessageAttachmentUploadState state) {
    switch (state) {
      case NIMMessageAttachmentUploadState.failed:
        return S.of().chatImageFailureUploadFailed;
      case NIMMessageAttachmentUploadState.uploading:
        return S.of().chatImageFailureUploadInterrupted;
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
