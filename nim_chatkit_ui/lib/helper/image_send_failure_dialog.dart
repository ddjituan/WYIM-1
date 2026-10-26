// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'package:common/utils/toast.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:netease_common_ui/l10n/S.dart' as common_ui;
import 'package:nim_chatkit_ui/l10n/S.dart';

/// 图片发送/转换失败：弹窗只显示简短标题，点复制才写入详细报错。
class ImageSendFailureDialog {
  ImageSendFailureDialog._();

  static bool _showing = false;

  static Future<void> show({
    required String message,
    required String copyText,
  }) async {
    if (_showing) {
      return;
    }
    final navigator = ChatNavigation.navigatorKey.currentState;
    final context = navigator?.context ?? ChatNavigation.navigatorKey.currentContext;
    if (context == null || !context.mounted) {
      ChatToast.toast(message);
      return;
    }

    final confirmLabel = common_ui.S.of(context).sure;
    final copyLabel = S.of().chatMessageActionCopy;

    _showing = true;
    try {
      await showCupertinoDialog<void>(
        context: context,
        barrierDismissible: true,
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
              CupertinoDialogAction(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: copyText));
                  ChatToast.show(S.of().chatMessageCopySuccess);
                },
                child: Text(copyLabel),
              ),
            ],
          );
        },
      );
    } finally {
      _showing = false;
    }
  }
}
