// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'package:flutter/material.dart';
import 'package:netease_common_ui/ui/dialog.dart';
import 'package:netease_common_ui/widgets/permission_request.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../helper/permission_dialog_helper.dart';
import '../../l10n/S.dart';

typedef NIMMessageSender = Function(NIMMessage session);

class ActionItem {
  String type;
  Widget icon;
  String? title;
  Function(BuildContext context, String conversationId,
      NIMConversationType conversationType,
      {NIMMessageSender? messageSender})? onTap;
  List<Permission>? permissions;
  //权限标题
  String? permissionTitle;
  //权限描述
  String? permissionDesc;
  //权限拒绝后的提示
  String? deniedTip;

  bool enable;

  ActionItem(
      {required this.type,
      required this.icon,
      this.title,
      this.onTap,
      this.permissions,
      this.enable = true,
      this.permissionTitle,
      this.permissionDesc,
      this.deniedTip});
}

class ActionConstants {
  /// input text action type
  static const String none = 'none';
  static const String input = 'input';
  static const String record = 'record';
  static const String image = 'image';
  static const String file = 'file';
  static const String translate = 'translate';
  static const String emoji = 'emoji';
  static const String more = 'more';
  static const String call = 'call'; //呼叫
  static const String quickReply = 'quick_reply';

  /// more panel action type
  static const String shoot = "shoot";
  static const String location = 'location';
}

class InputTextAction extends StatelessWidget {
  const InputTextAction(
      {Key? key,
      required this.action,
      required this.onTap,
      required this.enable})
      : super(key: key);

  final ActionItem action;
  final VoidCallback onTap;
  final bool enable;

  @override
  Widget build(BuildContext context) {
    var _tap;
    if (enable) {
      _tap = action.permissions != null
          ? () async {
              final granted = await requestActionPermissions(context, action);
              if (granted) {
                onTap();
              }
            }
          : onTap;
    }
    return GestureDetector(
      onTap: _tap,
      child: Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 10),
        child: action.icon,
      ),
    );
  }
}

Future<bool> requestActionPermissions(
    BuildContext context, ActionItem action) async {
  if (action.permissions == null) {
    return true;
  }
  final bool showNotice = action.permissionDesc?.isNotEmpty == true;
  if (showNotice) {
    showTopWarningDialog(
      context: context,
      title: action.permissionTitle,
      content: action.permissionDesc ?? '',
    );
  }
  final bool granted =
      await PermissionsHelper.requestPermission(action.permissions!);
  if (showNotice && context.mounted) {
    Navigator.of(context).pop();
  }
  if (!granted) {
    await PermissionDialogHelper.showPermissionDeniedDialog(
      context,
      message: action.deniedTip ?? S.of(context).chatPermissionSystemCheck,
    );
  }
  return granted;
}
