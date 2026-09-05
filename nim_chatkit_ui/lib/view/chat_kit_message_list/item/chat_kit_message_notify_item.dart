// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'package:common/user_type.dart';
import 'package:flutter/widgets.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:nim_core_v2/nim_core.dart';

import '../../../helper/chat_message_helper.dart';

class ChatKitMessageNotificationItem extends StatefulWidget {
  final NIMMessage message;

  const ChatKitMessageNotificationItem({Key? key, required this.message})
      : super(key: key);

  @override
  State<StatefulWidget> createState() => ChatKitMessageNotificationState();
}

class ChatKitMessageNotificationState
    extends State<ChatKitMessageNotificationItem> {
  bool showContent = true;

  @override
  initState() {
    super.initState();
    _checkMessageAttachment();
    _purgeHiddenNotificationIfNeeded();
  }

  void _purgeHiddenNotificationIfNeeded() {
    if (!NotifyHelper.shouldPurgeNotification(widget.message)) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      NotifyHelper.purgeNotificationLocally(widget.message);
    });
  }

  _checkMessageAttachment() async {
    NIMMessageNotificationAttachment attachment =
        widget.message.attachment as NIMMessageNotificationAttachment;
    if (attachment.type != NIMMessageNotificationType.teamBannedTeamMember) {
      return;
    }

    final userInfo = getIt<IMLoginService>().userInfo;
    if (!(attachment.targetIds?.contains(userInfo?.accountId) ?? false)) {
      if ((userInfo?.gender ?? CustomUserType.normal) ==
          CustomUserType.normal) {
        setState(() {
          showContent = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!showContent) {
      return Container();
    }
    if (NotifyHelper.shouldPurgeNotification(widget.message)) {
      return Container();
    }
    if (widget.message.attachment is NIMMessageNotificationAttachment) {
      NIMMessageNotificationAttachment attachment =
          widget.message.attachment as NIMMessageNotificationAttachment;
      if (attachment.type == NIMMessageNotificationType.teamUpdateTInfo) {
        if (attachment.updatedTeamInfo?.serverExtension?.isNotEmpty == true) {
          return Container();
        }
      }
      if (attachment.type == NIMMessageNotificationType.teamKick) {
        if ((getIt<IMLoginService>().userInfo?.gender ??
                CustomUserType.normal) ==
            CustomUserType.normal) {
          return Container();
        }
      }
    }

    return Container(
      padding: const EdgeInsets.only(left: 16, top: 12, right: 16, bottom: 8),
      child: FutureBuilder<String>(
        future: NotifyHelper.getNotificationText(widget.message),
        builder: (context, snap) {
          return Text(
            snap.data ?? '',
            maxLines: null,
            style: TextStyle(fontSize: 12, color: '#999999'.toColor()),
          );
        },
      ),
    );
  }
}
