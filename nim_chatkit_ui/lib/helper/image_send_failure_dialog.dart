// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'package:common/utils/toast.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:netease_common_ui/l10n/S.dart' as common_ui;

/// 与 [mobile_about.dart] 日志上传成功弹窗一致：需点确定关闭，文案已复制到剪贴板。
class ImageSendFailureDialog {
  ImageSendFailureDialog._();

  static Future<void> show({
    required String message,
  }) async {
    await Clipboard.setData(ClipboardData(text: message));

    final context = ChatNavigation.navigatorKey.currentContext;
    if (context == null || !context.mounted) {
      ChatToast.toast(message);
      return;
    }

    final confirmLabel = common_ui.S.of(context).sure;

    await showCupertinoDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return CupertinoAlertDialog(
          content: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              message,
              style: const TextStyle(fontSize: 13),
            ),
          ),
          actions: [
            CupertinoDialogAction(
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
              child: Text(confirmLabel),
            ),
          ],
        );
      },
    );
  }
}
