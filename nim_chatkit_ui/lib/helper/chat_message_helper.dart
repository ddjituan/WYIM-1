import 'package:common/common.dart';
// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:common/encrypt.dart';
import 'package:common/chat_money_message.dart';
import 'package:common/user_type.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:netease_common/netease_common.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:netease_common_ui/utils/connectivity_checker.dart';
import 'package:netease_common_ui/widgets/common_browse_page.dart';
import 'package:netease_plugin_core_kit/netease_plugin_core_kit.dart';
import 'package:nim_chatkit/chatkit_utils.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_chatkit/message/message_helper.dart';
import 'package:nim_chatkit/model/ait/ait_contacts_model.dart';
import 'package:nim_chatkit/model/ait/ait_msg.dart';
import 'package:nim_chatkit/model/contact_info.dart';
import 'package:nim_chatkit/model/custom_type_constant.dart';
import 'package:nim_chatkit/model/recent_forward.dart';
import 'package:nim_chatkit/model/team_models.dart';
import 'package:nim_chatkit/repo/chat_message_repo.dart';
import 'package:nim_chatkit/repo/config_repo.dart';
import 'package:nim_chatkit/repo/contact_repo.dart';
import 'package:nim_chatkit/repo/team_repo.dart';
import 'package:nim_chatkit/router/imkit_router_factory.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/contact/contact_provider.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:nim_chatkit/services/message/chat_message.dart';
import 'package:nim_chatkit/services/team/team_provider.dart';
import 'package:nim_chatkit/utils/toast_utils.dart';
import 'package:nim_chatkit_ui/chat_kit_client.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';
import 'package:nim_chatkit_ui/view/money/transfer_bubble_status_text.dart';
import 'package:nim_chatkit_ui/view/input/emoji/emoji_text.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:url_launcher/url_launcher.dart';

import '../model/forward/forward_selected_beam.dart';
import '../view/chat_kit_message_list/item/chat_kit_message_audio_item.dart';
import '../view/chat_kit_message_list/item/chat_kit_message_file_item.dart';
import '../view/chat_kit_message_list/item/chat_kit_message_image_item.dart';
import '../view/chat_kit_message_list/item/chat_kit_message_merged_item.dart';
import '../view/chat_kit_message_list/item/chat_kit_message_multi_line_text_item.dart';
import '../view/chat_kit_message_list/item/chat_kit_message_nonsupport_item.dart';
import '../view/chat_kit_message_list/item/chat_kit_message_notify_item.dart';
import '../view/chat_kit_message_list/item/chat_kit_message_text_item.dart';
import '../model/red_packet_claim_tip.dart';
import '../model/revoke_custom_message.dart';
import '../view/chat_kit_message_list/item/chat_kit_message_tips_item.dart';
import '../view/chat_kit_message_list/item/chat_kit_message_video_item.dart';
import '../view/chat_kit_message_list/widgets/chat_forward_dialog.dart';
import '../view/page/chat_forward_page.dart';
import 'chat_message_user_helper.dart';
import 'merge_message_helper.dart';

///定义转发方法
///[isLastUser] 是否是最后一个用户,用于转发给多个用户的case，主要用于合并转发和逐条转发
///[postScript] 转发附言
///[conversationId] 会话id
typedef ForwardMessageFunction = Function(String conversationId,
    {String? postScript, bool isLastUser});

/// 电话号码正则表达式
final RegExp phoneRegex = RegExp(
  r'(?<![a-zA-Z0-9])(?:(?:\+86|86)[-\s]?)?1[3-9]\d{9}(?![a-zA-Z0-9])|(?<![a-zA-Z0-9])0\d{2,3}[-\s]?\d{7,8}(?![a-zA-Z0-9])',
);

/// URL链接正则表达式
final RegExp urlRegex = RegExp(
  r'https?://[^\s\u4e00-\u9fa5<>"\[\]{}|\\^`]+|www\.[a-zA-Z0-9][a-zA-Z0-9\-._]*\.[a-zA-Z]{2,6}(?:/[^\s\u4e00-\u9fa5<>"\[\]{}|\\^`]*)?',
  caseSensitive: false,
);

class NotifyHelper {
  static final Set<String> _purgingNotificationIds = {};

  /// UI 层兜底：判断是否需要隐藏并本地删除的通知（群介绍更新、未知通知）。
  static bool shouldPurgeNotification(NIMMessage message) {
    if (message.messageType != NIMMessageType.notification) {
      return false;
    }
    if (message.attachment is! NIMMessageNotificationAttachment) {
      return true;
    }
    final attachment = message.attachment as NIMMessageNotificationAttachment;
    if (attachment.type == NIMMessageNotificationType.teamUpdateTInfo) {
      final info = attachment.updatedTeamInfo;
      if (info?.intro != null) {
        return true;
      }
      if (!_hasKnownTeamUpdateField(info)) {
        return true;
      }
      return false;
    }
    return !_isKnownNotificationType(attachment.type);
  }

  /// 本地删除应隐藏的通知消息，避免重复触发。
  static Future<void> purgeNotificationLocally(NIMMessage message) async {
    if (!shouldPurgeNotification(message)) {
      return;
    }
    final id = message.messageClientId;
    if (id == null || id.isEmpty || _purgingNotificationIds.contains(id)) {
      return;
    }
    _purgingNotificationIds.add(id);
    try {
      await ChatMessageRepo.deleteLocalMessage(message);
    } finally {
      _purgingNotificationIds.remove(id);
    }
  }

  static bool _isKnownNotificationType(NIMMessageNotificationType? type) {
    switch (type) {
      case NIMMessageNotificationType.teamInvite:
      case NIMMessageNotificationType.teamKick:
      case NIMMessageNotificationType.teamLeave:
      case NIMMessageNotificationType.teamDismiss:
      case NIMMessageNotificationType.teamUpdateTInfo:
      case NIMMessageNotificationType.teamApplyPass:
      case NIMMessageNotificationType.teamOwnerTransfer:
      case NIMMessageNotificationType.teamAddManager:
      case NIMMessageNotificationType.teamRemoveManager:
      case NIMMessageNotificationType.teamInviteAccept:
      case NIMMessageNotificationType.teamBannedTeamMember:
        return true;
      default:
        return false;
    }
  }

  static bool _hasKnownTeamUpdateField(NIMUpdatedTeamInfo? info) {
    if (info == null) {
      return false;
    }
    if (info.name != null && info.name!.isNotEmpty) {
      return true;
    }
    if (info.intro != null) {
      return true;
    }
    if (info.announcement != null) {
      return true;
    }
    if (info.joinMode != null && info.joinMode != NIMTeamJoinMode.unknown) {
      return true;
    }
    if (info.serverExtension?.isNotEmpty == true) {
      return true;
    }
    if (info.avatar?.isNotEmpty == true) {
      return true;
    }
    if (info.inviteMode != null &&
        info.inviteMode != NIMTeamInviteMode.unknown) {
      return true;
    }
    if (info.updateInfoMode != null &&
        info.updateInfoMode != NIMTeamUpdateInfoMode.unknown) {
      return true;
    }
    if (info.agreeMode != null && info.agreeMode != NIMTeamAgreeMode.unknown) {
      return true;
    }
    if (info.updateExtensionMode != null &&
        info.updateExtensionMode != NIMTeamUpdateExtensionMode.unknown) {
      return true;
    }
    if (info.chatBannedMode != null && info.chatBannedMode != -1) {
      return true;
    }
    return false;
  }

  static Future<String> getNotificationText(
    NIMMessage message, {
    NIMTeam? teamInfo,
  }) async {
    if (message.attachment is NIMMessageNotificationAttachment) {
      NIMMessageNotificationAttachment attachment =
          message.attachment as NIMMessageNotificationAttachment;

      var teamId = (teamInfo?.teamId) ??
          (await NimCore.instance.conversationIdUtil.conversationTargetId(
            message.conversationId!,
          ))
              .data!;
      switch (attachment.type) {
        case NIMMessageNotificationType.teamInvite:
          return buildInviteMemberNotification(
            teamId,
            message.senderId!,
            attachment,
            team: teamInfo,
          );
        case NIMMessageNotificationType.teamKick:
          return buildKickMemberNotification(
            teamId,
            message.senderId!,
            attachment,
            team: teamInfo,
          );
        case NIMMessageNotificationType.teamLeave:
          return buildMemberLeaveNotification(
            teamId,
            message.senderId!,
            team: teamInfo,
          );
        case NIMMessageNotificationType.teamDismiss:
          return buildTeamDismissNotification(teamId, message.senderId!);
        case NIMMessageNotificationType.teamUpdateTInfo:
          return buildUpdateTeamNotification(
            teamId,
            message.senderId!,
            attachment,
          );
        case NIMMessageNotificationType.teamApplyPass:
          return buildManagerPassTeamApplyNotification(teamId, attachment);
        case NIMMessageNotificationType.teamOwnerTransfer:
          return buildTeamTransOwnerNotification(
            teamId,
            message.senderId!,
            attachment,
          );
        case NIMMessageNotificationType.teamAddManager:
          return buildTeamAddManagerNotification(teamId, attachment);
        case NIMMessageNotificationType.teamRemoveManager:
          return buildTeamRemoveManagerNotification(teamId, attachment);
        case NIMMessageNotificationType.teamInviteAccept:
          return buildAcceptInviteNotification(
            teamId,
            message.senderId!,
            attachment,
          );
        case NIMMessageNotificationType.teamBannedTeamMember:
          return buildMuteTeamNotification(
            teamId,
            message.senderId!,
            attachment,
          );
        default:
          return S.of().chatMessageUnknownNotification;
      }
    } else {
      return S.of().chatMessageUnknownNotification;
    }
  }

  static Future<String> buildUpdateTeamNotification(
    String tid,
    String fromAccId,
    NIMMessageNotificationAttachment attachment,
  ) async {
    if (attachment.updatedTeamInfo?.name != null &&
        attachment.updatedTeamInfo?.name?.isNotEmpty == true) {
      var fromName = await getTeamMemberDisplayName(tid, fromAccId);
      return S.of().chatTeamNotifyUpdateName(
            fromName,
            attachment.updatedTeamInfo!.name!,
          );
    } else if (attachment.updatedTeamInfo?.intro != null) {
      var fromName = await getTeamMemberDisplayName(tid, fromAccId);
      return S.of().chatTeamNotifyUpdateIntroduction(fromName);
    } else if (attachment.updatedTeamInfo?.announcement != null) {
      return S.of().chatTeamNoticeUpdate(
            attachment.updatedTeamInfo!.announcement!,
          );
    } else if (attachment.updatedTeamInfo?.joinMode != null &&
        attachment.updatedTeamInfo?.joinMode != NIMTeamJoinMode.unknown) {
      if (attachment.updatedTeamInfo?.joinMode ==
          NIMTeamJoinMode.joinModeApply) {
        var fromName = await getTeamMemberDisplayName(tid, fromAccId);
        return S.of().chatTeamVerifyUpdateAsNeedVerify(fromName);
      } else if (attachment.updatedTeamInfo?.joinMode ==
          NIMTeamJoinMode.joinModeInvite) {
        return S.of().chatTeamVerifyUpdateAsDisallowAnyoneJoin;
      } else {
        var fromName = await getTeamMemberDisplayName(tid, fromAccId);
        return S.of().chatTeamVerifyUpdateAsNeedNoVerify(fromName);
      }
    } else if (attachment.updatedTeamInfo?.serverExtension.isNotEmpty == true) {
      try {
        Map<String, dynamic> extension = json.decode(
          attachment.updatedTeamInfo!.serverExtension!,
        );
        if (extension[lastOption] == aitPrivilegeKey) {
          if (extension[aitPrivilegeKey] == aitPrivilegeAll) {
            return S.of().teamMsgAitAllPrivilegeIsAll;
          } else {
            return S.of().teamMsgAitAllPrivilegeIsOwner;
          }
        }
      } catch (e) {
        Alog.e(tag: 'MessageHelper', content: 'e : ${e.toString()}');
      }
      return S.of().chatTeamNotifyUpdateExtension(
            attachment.updatedTeamInfo!.serverExtension!,
          );
    } else if (attachment.updatedTeamInfo?.avatar.isNotEmpty == true) {
      var fromName = await getTeamMemberDisplayName(tid, fromAccId);
      return S.of().chatTeamNotifyUpdateTeamAvatar(fromName);
    } else if (attachment.updatedTeamInfo?.inviteMode != null &&
        attachment.updatedTeamInfo?.inviteMode != NIMTeamInviteMode.unknown) {
      var fromName = await getTeamMemberDisplayName(tid, fromAccId);
      return S.of().chatTeamInvitationPermissionUpdate(
            fromName,
            getTeamInvitePermissionName(
                attachment.updatedTeamInfo!.inviteMode!),
          );
    } else if (attachment.updatedTeamInfo?.updateInfoMode != null &&
        attachment.updatedTeamInfo?.updateInfoMode !=
            NIMTeamUpdateInfoMode.unknown) {
      var fromName = await getTeamMemberDisplayName(tid, fromAccId);
      return S.of().chatTeamModifyResourcePermissionUpdate(
            fromName,
            getTeamUpdatePermissionName(
              attachment.updatedTeamInfo!.updateInfoMode!,
            ),
          );
    } else if (attachment.updatedTeamInfo?.agreeMode != null &&
        attachment.updatedTeamInfo?.agreeMode != NIMTeamAgreeMode.unknown) {
      if (attachment.updatedTeamInfo?.agreeMode ==
          NIMTeamAgreeMode.agreeModeAuth) {
        var fromName = await getTeamMemberDisplayName(tid, fromAccId);
        return S.of().chatTeamInviteUpdateAsNeedVerify(fromName);
      } else if (attachment.updatedTeamInfo?.agreeMode ==
          NIMTeamAgreeMode.agreeModeNoAuth) {
        var fromName = await getTeamMemberDisplayName(tid, fromAccId);
        return S.of().chatTeamInviteUpdateAsNeedNoVerify(fromName);
      }
    } else if (attachment.updatedTeamInfo?.updateExtensionMode != null &&
        attachment.updatedTeamInfo?.updateExtensionMode !=
            NIMTeamUpdateExtensionMode.unknown) {
      return S.of().chatTeamModifyExtensionPermissionUpdate(
            attachment.updatedTeamInfo!.updateExtensionMode!.name,
          );
    } else if (attachment.updatedTeamInfo?.chatBannedMode != null &&
        attachment.updatedTeamInfo?.chatBannedMode != -1) {
      var fromName = await getTeamMemberDisplayName(tid, fromAccId);
      if (attachment.updatedTeamInfo?.chatBannedMode == 0) {
        return S.of().chatTeamCancelAllMute(fromName);
      } else {
        return S.of().chatTeamFullMute(fromName);
      }
    }
    return S.of().chatMessageUnknownNotification;
  }

  static Future<String> buildInviteMemberNotification(
    String tid,
    String fromAccId,
    NIMMessageNotificationAttachment attachment, {
    NIMTeam? team,
  }) async {
    final userInfo = getIt<IMLoginService>().userInfo;
    final normalUser =
        (userInfo?.gender ?? CustomUserType.normal) == CustomUserType.normal;
    if (normalUser) {
      return '';
    }
    var fromName = await getTeamMemberDisplayName(tid, fromAccId);
    var memberNames = await buildMemberListString(
      tid,
      attachment.targetIds!,
      fromAccount: fromAccId,
      needTeamNick: false,
    );
    if (team == null) {
      team = (await NimCore.instance.teamService.getTeamInfo(
        tid,
        NIMTeamType.typeNormal,
      ))
          .data;
    }
    if (team != null && !getIt<TeamProvider>().isGroupTeam(team)) {
      return S.of().chatAdviceTeamNotifyInvite(fromName, memberNames);
    } else {
      return S.of().chatDiscussTeamNotifyInvite(fromName, memberNames);
    }
  }

  static Future<String> buildKickMemberNotification(
    String tid,
    String fromAccId,
    NIMMessageNotificationAttachment attachment, {
    NIMTeam? team,
  }) async {
    final userInfo = getIt<IMLoginService>().userInfo;
    final normalUser =
        (userInfo?.gender ?? CustomUserType.normal) == CustomUserType.normal;
    if (normalUser) {
      return '';
    }
    if (team == null) {
      team = (await NimCore.instance.teamService.getTeamInfo(
        tid,
        NIMTeamType.typeNormal,
      ))
          .data;
    }
    var members = await buildMemberListString(tid, attachment.targetIds!);
    final adminName = await getTeamMemberDisplayName(tid, fromAccId);
    if (team != null && !getIt<TeamProvider>().isGroupTeam(team)) {
      return S.of().chatAdvancedTeamNotifyRemove(members, adminName);
    } else {
      return S.of().chatDiscussTeamNotifyRemove(members);
    }
  }

  static Future<String> buildMemberLeaveNotification(
    String tid,
    String fromAccId, {
    NIMTeam? team,
  }) async {
    final userInfo = getIt<IMLoginService>().userInfo;
    final normalUser =
        (userInfo?.gender ?? CustomUserType.normal) == CustomUserType.normal;
    if (normalUser) {
      return '';
    }
    if (team == null) {
      team = (await NimCore.instance.teamService.getTeamInfo(
        tid,
        NIMTeamType.typeNormal,
      ))
          .data;
    }
    var members = await getTeamMemberDisplayName(tid, fromAccId);
    if (team != null && !getIt<TeamProvider>().isGroupTeam(team)) {
      return S.of().chatAdvancedTeamNotifyLeave(members);
    } else {
      return S.of().chatDiscussTeamNotifyLeave(members);
    }
  }

  static Future<String> buildTeamDismissNotification(
    String tid,
    String fromAccId,
  ) async {
    return S.of().chatTeamNotifyDismiss(
          await getTeamMemberDisplayName(tid, fromAccId),
        );
  }

  static Future<String> buildManagerPassTeamApplyNotification(
    String tid,
    NIMMessageNotificationAttachment attachment,
  ) async {
    return S.of().chatTeamNotifyManagerPass(
          await buildMemberListString(tid, attachment.targetIds!),
        );
  }

  static Future<String> buildTeamTransOwnerNotification(
    String tid,
    String from,
    NIMMessageNotificationAttachment attachment,
  ) async {
    return S.of().chatTeamNotifyTransOwner(
          await buildMemberListString(tid, attachment.targetIds!),
          (await getTeamMemberDisplayName(tid, from)),
        );
  }

  static Future<String> buildTeamAddManagerNotification(
    String tid,
    NIMMessageNotificationAttachment attachment,
  ) async {
    return S.of().chatTeamNotifyAddManager(
          await buildMemberListString(tid, attachment.targetIds!),
        );
  }

  static Future<String> buildTeamRemoveManagerNotification(
    String tid,
    NIMMessageNotificationAttachment attachment,
  ) async {
    return S.of().chatTeamNotifyRemoveManager(
          await buildMemberListString(tid, attachment.targetIds!),
        );
  }

  static Future<String> buildAcceptInviteNotification(
    String tid,
    String from,
    NIMMessageNotificationAttachment attachment,
  ) async {
    final userInfo = getIt<IMLoginService>().userInfo;
    final normalUser =
        (userInfo?.gender ?? CustomUserType.normal) == CustomUserType.normal;
    if (normalUser) {
      return '';
    }
    return S.of().chatTeamNotifyAcceptInvite(
          await buildMemberListString(
            tid,
            attachment.targetIds!,
            needTeamNick: false,
          ),
          (await getTeamMemberDisplayName(tid, from)),
        );
  }

  static Future<String> buildMuteTeamNotification(
    String tid,
    String fromAccId,
    NIMMessageNotificationAttachment attachment,
  ) async {
    final adminName = await getTeamMemberDisplayName(tid, fromAccId);
    if (attachment.chatBanned == true) {
      return S.of().chatTeamNotifyMute(
            await buildMemberListString(tid, attachment.targetIds!),
            adminName,
          );
    } else {
      return S.of().chatTeamNotifyUnMute(
            await buildMemberListString(tid, attachment.targetIds!),
            adminName,
          );
    }
  }

  static Future<String> buildMemberListString(
    String tid,
    List<String> members, {
    String? fromAccount,
    bool needTeamNick = true,
  }) async {
    String memberList = '';
    if (needTeamNick == false) {
      var contactList = await getIt<ContactProvider>().fetchUserList(members);
      for (var contact in contactList) {
        if (fromAccount != contact.user.accountId) {
          if (contact.user.accountId == IMKitClient.account()) {
            memberList = memberList + S.of().chatMessageYou + '、';
          } else {
            memberList = memberList +
                DisplayNameHelper.resolve(
                  displayName: contact.getName(),
                  accountId: contact.user.accountId,
                ) +
                '、';
          }
        }
      }
    } else {
      for (var member in members) {
        if (fromAccount != member) {
          var name = await getTeamMemberDisplayName(tid, member);
          memberList = memberList + name + '、';
        }
      }
    }
    return memberList.endsWith('、')
        ? memberList.substring(0, memberList.length - 1)
        : memberList;
  }

  static Future<String> getTeamMemberDisplayName(
    String tid,
    String accId,
  ) async {
    if (accId == IMKitClient.account()) {
      return S.of().chatMessageYou;
    }
    return getUserNickInTeam(tid, accId);
  }

  static Future<String?> getTeamMemberNick(String tid, String accId) async {
    var memberResult = await NimCore.instance.teamService
        .getTeamMemberListByIds(tid, NIMTeamType.typeNormal, [accId]);
    if (memberResult.isSuccess && memberResult.data?.isNotEmpty == true) {
      return memberResult.data?[0].teamNick;
    }
    return null;
  }

  static String getTeamInvitePermissionName(NIMTeamInviteMode mode) {
    return mode == NIMTeamInviteMode.inviteModeAll
        ? S.of().chatTeamPermissionInviteAll
        : S.of().chatTeamPermissionInviteOnlyOwnerAndManagers;
  }

  static String getTeamUpdatePermissionName(NIMTeamUpdateInfoMode mode) {
    return mode == NIMTeamUpdateInfoMode.updateInfoModeAll
        ? S.of().chatTeamPermissionUpdateAll
        : S.of().chatTeamPermissionUpdateOnlyOwnerAndManagers;
  }
}

class ChatMessageHelper {
  static Future<String> getReplayMessageTextById(
    BuildContext context,
    String messageId,
    String conversationId,
  ) async {
    var messageResult = await NimCore.instance.messageService
        .getMessageListByIds(messageClientIds: [messageId]);
    return _getMessageContent(context, conversationId, messageResult);
  }

  static Future<String> getReplayMessageText(
    BuildContext context,
    NIMMessageRefer messageRefer,
    String conversationId,
  ) async {
    var messageResult = await NimCore.instance.messageService
        .getMessageListByRefers(messageRefers: [messageRefer]);

    return _getMessageContent(context, conversationId, messageResult);
  }

  static Future<String> _getMessageContent(
    BuildContext context,
    String conversationId,
    NIMResult<List<NIMMessage>> messageResult,
  ) async {
    if (messageResult.isSuccess) {
      if (messageResult.data?.isNotEmpty == true) {
        NIMMessage nimMessage = messageResult.data!.first;
        var teamId = null;
        if (nimMessage.conversationType == NIMConversationType.team) {
          teamId =
              (await NimCore.instance.conversationIdUtil.conversationTargetId(
            nimMessage.conversationId!,
          ))
                  .data;
        }
        String nick = nimMessage.conversationType == NIMConversationType.p2p
            ? await nimMessage.senderId!.getUserName()
            : await getUserNickInTeam(
                teamId ?? '',
                nimMessage.senderId!,
                showAlias: false,
              );
        String content = getMessageBrief(nimMessage);
        return '$nick : $content';
      } else {
        return S.of(context).chatMessageHaveBeenRevokedOrDelete;
      }
    } else {
      return S.of(context).chatMessageHaveBeenRevokedOrDelete;
    }
  }

  static String getMessageBrief(NIMMessage message) {
    String brief = 'unknown';
    var customBrief = ChatKitClient.instance.chatUIConfig.getMessageBrief?.call(
      message,
    );
    if (customBrief?.isNotEmpty == true) {
      brief = customBrief!;
      return brief;
    }
    switch (message.messageType) {
      case NIMMessageType.text:
        brief = Encrypt.shared.decrypt(message.text ?? '');
        break;
      case NIMMessageType.image:
        brief = S.of().chatMessageBriefImage;
        break;
      case NIMMessageType.audio:
        brief = S.of().chatMessageBriefAudio;
        break;
      case NIMMessageType.video:
        brief = S.of().chatMessageBriefVideo;
        break;
      case NIMMessageType.location:
        brief = S.of().chatMessageBriefLocation;
        break;
      case NIMMessageType.file:
        brief = S.of().chatMessageBriefFile;
        break;
      case NIMMessageType.call:
        // brief = S.of().chatMessageNonsupport;
        if (message.attachment is NIMMessageCallAttachment) {
          final attachment = message.attachment as NIMMessageCallAttachment;
          if (attachment.type == BillMessage.videoBill) {
            brief = S.of().chatMessageBriefVideoCall;
          } else if (attachment.type == BillMessage.voiceBill) {
            brief = S.of().chatMessageBriefAudioCall;
          }
        }
        break;
      case NIMMessageType.custom:
        String? customRaw;
        try {
          customRaw = message.attachment?.raw;
        } catch (_) {
          customRaw = null;
        }
        if (customRaw != null && customRaw.isNotEmpty) {
          try {
            final decoded = jsonDecode(customRaw);
            if (decoded is Map) {
              final payload = Map<String, dynamic>.from(decoded);
              final claimTip = RedPacketClaimTipData.fromPayloadMap(payload);
              if (claimTip != null) {
                final text = claimTip.buildConversationPreviewBody(
                  i18n: S.of(),
                  viewerAccountId: IMKitClient.account(),
                );
                if (text.isNotEmpty) {
                  brief = '${S.of().moneyConversationRedPacket} $text';
                }
                break;
              }
            }
          } catch (_) {}
        }
        final money = ChatMoneyMessage.fromAttachment(
          customMessageKey: message.text,
          raw: customRaw,
          fallbackSenderId: message.senderId,
          fallbackCreateTime: message.createTime,
        );
        if (money != null) {
          if (money.isRedPacket) {
            final greeting = money.title.trim().isNotEmpty
                ? money.title.trim()
                : S.of().moneyGreetingDefault;
            brief = S.of().moneyBriefRedPacket(greeting);
          } else if (money.isTransfer) {
            final accountId = IMKitClient.account() ?? '';
            brief = transferConversationPreviewText(
              money,
              S.of(),
              accountId,
            );
          } else {
            brief = money.brief;
          }
          break;
        }
        var mergedMessage = MergeMessageHelper.parseMergeMessage(message);
        if (mergedMessage != null) {
          brief = S.of().chatMessageBriefChatHistory;
        } else {
          var multiLineMap = MessageHelper.parseMultiLineMessage(message);
          if (multiLineMap != null &&
              multiLineMap[ChatMessage.keyMultiLineTitle] != null) {
            brief = multiLineMap[ChatMessage.keyMultiLineTitle]!;
          } else {
            brief = S.of().chatMessageBriefCustom;
          }
        }
        break;
      default:
        brief = S.of().chatMessageNonsupport;
        break;
    }
    return brief;
  }

  static bool isRedPacketClaimTip(NIMMessage message) {
    return RedPacketClaimTipData.fromMessage(message) != null;
  }

  static bool isRedPacketClaimTipLastMessage(NIMLastMessage? message) {
    if (message == null || message.messageType != NIMMessageType.custom) {
      return false;
    }
    final raw = message.attachment?.raw;
    if (raw == null || raw.isEmpty) {
      return false;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return RedPacketClaimTipData.fromPayloadMap(
              Map<String, dynamic>.from(decoded),
            ) !=
            null;
      }
    } catch (_) {}
    return false;
  }

  static Future<String> resolveMemberDisplayName({
    required String accountId,
    String? teamId,
  }) async {
    if (accountId.isEmpty) {
      return '';
    }
    if (teamId != null && teamId.isNotEmpty) {
      final teamName = await getUserNickInTeam(teamId, accountId);
      if (teamName.isNotEmpty) {
        return teamName;
      }
    }
    final name = await accountId.getUserName();
    return DisplayNameHelper.resolve(
      displayName: name.isNotEmpty ? name : accountId,
      accountId: accountId,
    );
  }

  /// 会话列表预览：仅当最后一条是「当前用户不可见」的红包领取 tips 时，
  /// 回退到上一条可展示消息；可见的领取 tips 保留为最后一条。
  static Future<NIMMessage?> resolveConversationPreviewMessage({
    required String conversationId,
    required NIMLastMessage? lastMessage,
  }) async {
    if (!isRedPacketClaimTipLastMessage(lastMessage)) {
      return null;
    }
    final raw = lastMessage?.attachment?.raw;
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          final tip = RedPacketClaimTipData.fromPayloadMap(
            Map<String, dynamic>.from(decoded),
          );
          if (tip != null && tip.isVisibleTo(IMKitClient.account())) {
            return null;
          }
        }
      } catch (_) {}
    }
    final option = NIMMessageListOption(
      conversationId: conversationId,
      limit: 30,
      direction: NIMQueryDirection.desc,
      onlyQueryLocal: true,
    );
    final result = await ChatMessageRepo.getMessageList(
      option,
      enablePin: false,
      addUserInfo: false,
    );
    if (!result.isSuccess || result.data == null) {
      return null;
    }
    for (final chatMessage in result.data!) {
      final message = chatMessage.nimMessage;
      if (!isRedPacketClaimTip(message)) {
        return message;
      }
      final tip = RedPacketClaimTipData.fromMessage(message);
      if (tip != null && tip.isVisibleTo(IMKitClient.account())) {
        return message;
      }
    }
    return null;
  }

  ///显示转发选择框
  static void showForwardMessageDialog(
    BuildContext context,
    ForwardMessageFunction forwardMessage, {
    List<String>? filterUser,
    required String sessionName,
    ForwardType type = ForwardType.normal,
  }) {
    // 转发
    showAdaptiveChoose<int>(
      context: context,
      items: [
        AdaptiveChooseItem(
          label: S.of(context).messageForwardToTeam,
          value: 2,
        ),
        AdaptiveChooseItem(
          label: S.of(context).messageForwardToP2p,
          value: 1,
        ),
      ],
    ).then((value) {
      if (value == 1) {
        _goContactSelector(
          context,
          forwardMessage,
          filterUser: filterUser,
          sessionName: sessionName,
          type: type,
        );
      } else if (value == 2) {
        _goTeamSelector(
          context,
          forwardMessage,
          sessionName: sessionName,
          type: type,
        );
      }
    });
  }

  /// 跳转转发选择器
  static void showForwardSelector(
    BuildContext context,
    ForwardMessageFunction forwardMessage, {
    List<String>? filterUser,
    required String sessionName,
    ForwardType type = ForwardType.normal,
  }) {
    // Task 8.1-8.3: 桌面/Web 端使用 Dialog 弹出，移动端保持全屏导航
    void _handleSelectedList(List<SelectedBeam> selectedList) {
      String forwardStr;
      if (type == ForwardType.normal) {
        forwardStr = S.of(context).messageForwardMessageTips(sessionName);
      } else if (type == ForwardType.merge) {
        forwardStr = S.of(context).messageForwardMessageMergedTips(sessionName);
      } else {
        forwardStr =
            S.of(context).messageForwardMessageOneByOneTips(sessionName);
      }
      showChatForwardNewDialog(
        context: context,
        contentStr: forwardStr,
        selectedBeams: selectedList,
      ).then((result) async {
        if (result != null && result.result == true) {
          var recentList = selectedList
              .map(
                (selected) => RecentForward(selected.sessionId!, selected.type),
              )
              .toList(growable: false);
          ChatMessageRepo.saveRecentForward(recentList);
          for (int i = 0; i < selectedList.length; i++) {
            var selected = selectedList[i];
            var conversationId = selected.conversationId;
            forwardMessage(
              conversationId ?? '',
              postScript: result.postScript,
              isLastUser: i == selectedList.length - 1,
            );
          }
        }
      });
    }

    if (ChatKitUtils.isDesktopOrWeb) {
      // Task 8.2: 桌面/Web 端以 Dialog 方式弹出转发选择器
      showDialog<List<SelectedBeam>>(
        context: context,
        barrierDismissible: true,
        builder: (ctx) => Dialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480, maxHeight: 640),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: ChatForwardPage(filterSession: filterUser),
            ),
          ),
        ),
      ).then((selectedList) {
        if (selectedList is List<SelectedBeam>) {
          _handleSelectedList(selectedList);
        }
      });
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) {
            return ChatForwardPage(filterSession: filterUser);
          },
        ),
      ).then((selectedList) {
        if (selectedList is List<SelectedBeam>) {
          _handleSelectedList(selectedList);
        }
      });
    }
  }

  //转发到群
  static void _goTeamSelector(
    BuildContext context,
    ForwardMessageFunction forwardMessage, {
    required String sessionName,
    ForwardType type = ForwardType.normal,
  }) {
    String forwardStr;
    if (type == ForwardType.normal) {
      forwardStr = S.of(context).messageForwardMessageTips(sessionName);
    } else if (type == ForwardType.merge) {
      forwardStr = S.of(context).messageForwardMessageMergedTips(sessionName);
    } else {
      forwardStr = S.of(context).messageForwardMessageOneByOneTips(sessionName);
    }
    goTeamListPage(context, selectorModel: true).then((result) async {
      if (result is NIMTeam) {
        showChatForwardDialog(
          context: context,
          contentStr: forwardStr,
          team: result,
        ).then((forward) async {
          if (forward != null && forward.result == true) {
            var conversationId =
                (await NimCore.instance.conversationIdUtil.teamConversationId(
              result.teamId,
            ))
                    .data;
            forwardMessage(
              conversationId ?? '',
              postScript: forward.postScript,
              isLastUser: true,
            );
          }
          hideKeyboard();
        });
      }
    });
  }

  //转发到个人
  static void _goContactSelector(
    BuildContext context,
    ForwardMessageFunction forwardMessage, {
    required String sessionName,
    List<String>? filterUser,
    ForwardType type = ForwardType.normal,
  }) {
    String forwardStr;
    if (type == ForwardType.normal) {
      forwardStr = S.of(context).messageForwardMessageTips(sessionName);
    } else if (type == ForwardType.merge) {
      forwardStr = S.of(context).messageForwardMessageMergedTips(sessionName);
    } else {
      forwardStr = S.of(context).messageForwardMessageOneByOneTips(sessionName);
    }
    goToContactSelector(
      context,
      filter: filterUser,
      returnContact: true,
      mostCount: 6,
    ).then((selectedUsers) {
      if (selectedUsers is List<ContactInfo>) {
        showChatForwardDialog(
          context: context,
          contentStr: forwardStr,
          contacts: selectedUsers,
        ).then((result) async {
          if (result != null && result.result == true) {
            for (int i = 0; i < selectedUsers.length; i++) {
              var user = selectedUsers[i];
              var conversationId =
                  (await NimCore.instance.conversationIdUtil.p2pConversationId(
                user.user.accountId!,
              ))
                      .data;
              forwardMessage(
                conversationId ?? '',
                postScript: result.postScript,
                isLastUser: i == selectedUsers.length - 1,
              );
            }
          }
        });
      }
    });
  }

  static Map<String, dynamic>? getMultiLineMessageMap({
    String? title,
    String? content,
  }) {
    if (title?.isNotEmpty == true) {
      return {
        CustomMessageKey.type: CustomMessageType.customMultiLineMessageType,
        CustomMessageKey.data: {
          ChatMessage.keyMultiLineTitle: title,
          ChatMessage.keyMultiLineBody: content,
        },
      };
    }
    return null;
  }

  ///解析包含电话号码和URL链接的文本消息
  static List<InlineSpan> buildTextSpansWithPhoneAndUrlDetection(
    BuildContext context,
    bool isSelf,
    String text,
    int startIndex, {
    int? end,
    ChatUIConfig? chatUIConfig,
    dynamic remoteExtension,
    bool isConversationSpan = false,
    void Function(String account, String mentionText)? onTapAitLink,
  }) {
    List<InlineSpan> spans = [];

    // 获取所有匹配项，URL优先匹配
    List<TextMatch> matches = [];

    // 首先添加URL匹配
    urlRegex.allMatches(text).forEach((match) {
      matches.add(
        TextMatch(
          start: match.start,
          end: match.end,
          text: match.group(0)!,
          type: MatchType.url,
        ),
      );
    });

    // 然后添加电话号码匹配
    phoneRegex.allMatches(text).forEach((match) {
      matches.add(
        TextMatch(
          start: match.start,
          end: match.end,
          text: match.group(0)!,
          type: MatchType.phone,
        ),
      );
    });

    // 如果没有匹配项，使用原有逻辑
    if (matches.isEmpty) {
      return ChatMessageHelper.textSpan(
        context,
        isSelf,
        text,
        startIndex,
        end: end,
        chatUIConfig: chatUIConfig,
        remoteExtension: remoteExtension,
        isConversationSpan: isConversationSpan,
        onTapAitLink: onTapAitLink,
      );
    }

    // 去重重叠的匹配项，URL优先
    List<TextMatch> filteredMatches = removeOverlapping(matches);

    // 定义文本字体大小和颜色
    final textSize = (isSelf
            ? chatUIConfig?.sendMessageTextSize
            : chatUIConfig?.receiveMessageTextSize) ??
        16;
    final textAitColor =
        chatUIConfig?.messageLinkColor ?? CommonColors.color_007aff;

    int lastEnd = 0;
    for (final match in filteredMatches) {
      // 添加匹配项前的文本
      if (match.start > lastEnd) {
        spans.addAll(
          ChatMessageHelper.textSpan(
            context,
            isSelf,
            text.substring(lastEnd, match.start),
            startIndex + lastEnd,
            chatUIConfig: chatUIConfig,
            remoteExtension: remoteExtension,
            onTapAitLink: onTapAitLink,
          ),
        );
      }

      // 添加高亮文本（电话号码或URL）
      spans.add(
        TextSpan(
          text: match.text,
          style: TextStyle(
            color: textAitColor,
            fontSize: textSize,
            decoration: TextDecoration.underline,
          ),
          recognizer: TapGestureRecognizer()
            ..onTap = () {
              if (match.type == MatchType.phone) {
                if (ChatKitUtils.isDesktopOrWeb) {
                  // 桌面/Web 端：直接复制号码并弹出 Toast，不弹底部弹框
                  copyPhoneNumber(match.text);
                } else {
                  showPhoneDialog(context, match.text);
                }
              } else if (match.type == MatchType.url) {
                if (ChatKitUtils.isDesktopOrWeb) {
                  // 桌面/Web 端：调用系统浏览器打开，不在应用内打开
                  final uri = Uri.parse(_formatUrl(match.text));
                  launchUrl(uri, mode: LaunchMode.externalApplication);
                } else {
                  handleUrlClick(context, match.text);
                }
              }
            },
        ),
      );

      lastEnd = match.end;
    }

    // 添加剩余文本
    if (lastEnd < text.length) {
      spans.addAll(
        ChatMessageHelper.textSpan(
          context,
          isSelf,
          text.substring(lastEnd),
          startIndex + lastEnd,
          chatUIConfig: chatUIConfig,
          remoteExtension: remoteExtension,
        ),
      );
    }

    return spans;
  }

  // 去除重叠的匹配项，URL优先于电话号码
  static List<TextMatch> removeOverlapping(List<TextMatch> matches) {
    List<TextMatch> result = [];

    // 按类型和位置排序，URL优先
    matches.sort((a, b) {
      int cmp = a.start.compareTo(b.start);
      if (cmp != 0) return cmp;
      // 如果位置相同，URL类型优先
      if (a.type == MatchType.url && b.type == MatchType.phone) return -1;
      if (a.type == MatchType.phone && b.type == MatchType.url) return 1;
      return 0;
    });

    for (TextMatch current in matches) {
      bool shouldAdd = true;

      // 检查是否与已添加的匹配项重叠
      for (int i = 0; i < result.length; i++) {
        TextMatch existing = result[i];

        if (isOverlapping(current, existing)) {
          // 如果重叠，URL优先于电话号码
          if (current.type == MatchType.url &&
              existing.type == MatchType.phone) {
            result.removeAt(i);
            break; // 移除电话号码，准备添加URL
          } else {
            shouldAdd = false; // 已有URL或相同类型，不添加当前项
            break;
          }
        }
      }

      if (shouldAdd) {
        result.add(current);
      }
    }

    // 重新按位置排序
    result.sort((a, b) => a.start.compareTo(b.start));
    return result;
  }

  // 检查两个匹配项是否重叠
  static bool isOverlapping(TextMatch a, TextMatch b) {
    return !(a.end <= b.start || b.end <= a.start);
  }

  // 处理URL点击事件
  static void handleUrlClick(BuildContext context, String url) {
    // 格式化URL，确保有正确的协议前缀
    String formattedUrl = _formatUrl(url);
    // 可以在这里添加打开浏览器、显示预览等功能
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CommonBrowser(
          url: formattedUrl,
          onHttpError: (error) {
            // Fluttertoast.showToast(msg: S.of(context).webConnectError);
          },
          onWebResourceError: (error) {
            // Fluttertoast.showToast(msg: S.of(context).webConnectError);
          },
        ),
      ),
    );
  }

  // 格式化URL，确保有正确的协议前缀
  static String _formatUrl(String url) {
    // 移除首尾空格
    url = url.trim();

    // 如果已经有协议前缀，直接返回
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return url;
    }

    // 如果以www.开头，添加https://前缀
    if (url.startsWith('www.')) {
      return 'https://$url';
    }

    // 如果是纯域名格式（如 baidu.com），添加https://www.前缀
    if (_isDomainFormat(url)) {
      return 'https://www.$url';
    }

    // 默认添加https://前缀
    return 'https://$url';
  }

  // 检查是否是域名格式
  static bool _isDomainFormat(String url) {
    // 简单的域名格式检查：包含点号且不包含空格和特殊字符
    return url.contains('.') &&
        !url.contains(' ') &&
        !url.contains('/') &&
        url.length > 3;
  }

  ///显示号码弹窗
  static void showPhoneDialog(BuildContext context, String phoneNumber) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return Container(
          margin: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 主弹窗
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    // 标题文本
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 20,
                      ),
                      child: Text(
                        S.of().messagePhoneCallTips(phoneNumber),
                        style: const TextStyle(
                          fontSize: 13,
                          color: CommonColors.color_999999,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    // 分割线
                    Container(height: 1, color: '#DEDEDE'.toColor()),
                    // 呼叫按钮
                    GestureDetector(
                      onTap: () {
                        Navigator.pop(context);
                        makePhoneCall(phoneNumber);
                      },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          S.of().chatMessageCall,
                          style: TextStyle(
                            fontSize: 14,
                            color: CommonColors.color_333333,
                            fontWeight: FontWeight.w400,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                    // 分割线
                    Container(height: 1, color: '#DEDEDE'.toColor()),
                    // 复制号码按钮
                    GestureDetector(
                      onTap: () {
                        Navigator.pop(context);
                        copyPhoneNumber(phoneNumber);
                      },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          S.of().chatMessageCopyNumber,
                          style: TextStyle(
                            fontSize: 14,
                            color: CommonColors.color_333333,
                            fontWeight: FontWeight.w400,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // 取消按钮
              GestureDetector(
                onTap: () {
                  Navigator.pop(context);
                },
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    S.of().messageCancel,
                    style: TextStyle(
                      fontSize: 14,
                      color: CommonColors.color_333333,
                      fontWeight: FontWeight.w400,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              // 底部安全区域
              SizedBox(height: MediaQuery.of(context).padding.bottom),
            ],
          ),
        );
      },
    );
  }

  static void makePhoneCall(String phoneNumber) async {
    final Uri phoneUri = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(phoneUri)) {
      await launchUrl(phoneUri);
    } else {
      ChatUIToast.show(S.of().chatMessageCallError);
    }
  }

  static void copyPhoneNumber(String phoneNumber) {
    Clipboard.setData(ClipboardData(text: phoneNumber));
    ChatUIToast.show(S.of().chatMessageCopySuccess);
  }

  ///解析Text消息，将@消息和普通文本分开
  static List<TextSpan> textSpan(
    BuildContext context,
    bool isSelf,
    String text,
    int start, {
    int? end,
    ChatUIConfig? chatUIConfig,
    Map<String, dynamic>? remoteExtension,
    bool isConversationSpan = false,
    void Function(String account, String mentionText)? onTapAitLink,
  }) {
    //定义文本字体大小和颜色
    final textSize = (isSelf
            ? chatUIConfig?.sendMessageTextSize
            : chatUIConfig?.receiveMessageTextSize) ??
        16;
    final textColor = (isSelf
            ? chatUIConfig?.sendMessageTextColor
            : chatUIConfig?.receiveMessageTextColor) ??
        CommonColors.color_333333;
    final textAitColor =
        chatUIConfig?.messageLinkColor ?? CommonColors.color_007aff;

    //需要返回的spans
    final List<TextSpan> spans = [];
    if (isConversationSpan) {
      spans.add(
        TextSpan(
            text: text, style: TextStyle(fontSize: textSize, color: textColor)),
      );
      return spans;
    }

    //如果有@消息，则需要将@消息的文本和普通文本分开
    if (remoteExtension?[ChatMessage.keyAitMsg] != null) {
      //获取@消息的文本list
      List<AitItemModel> aitSegments = [];
      //将所有@的文本和位置提取出来
      try {
        var aitMap = remoteExtension![ChatMessage.keyAitMsg] as Map;
        final AitContactsModel aitContactsModel = AitContactsModel.fromMap(
          Map<String, dynamic>.from(aitMap),
        );
        aitContactsModel.aitBlocks.forEach((key, value) {
          var aitMsg = value as AitMsg;
          aitMsg.segments.forEach((segment) {
            aitSegments.add(AitItemModel(key, aitMsg.text, segment));
          });
        });
      } catch (e) {
        Alog.e(
          tag: 'ChatKitMessageTextItem',
          content: 'aitContactsModel.fromMap error: $e',
        );
      }
      //如果没有解析到@消息，则直接返回
      if (aitSegments.isEmpty) {
        spans.add(
          TextSpan(
            text: text,
            style: TextStyle(fontSize: textSize, color: textColor),
          ),
        );
        return spans;
      }

      // 仅在当前分片范围内渲染@段，避免分片渲染时重复拼接。
      aitSegments.sort((a, b) => a.segment.start.compareTo(b.segment.start));
      final int chunkStart = max(0, start);
      final int rawChunkEnd = end ?? (chunkStart + text.length);
      final int chunkEnd = max(
        chunkStart,
        min(chunkStart + text.length, rawChunkEnd),
      );
      final int visibleLength = chunkEnd - chunkStart;
      if (visibleLength <= 0) {
        return spans;
      }
      final String visibleText = visibleLength == text.length
          ? text
          : text.substring(0, visibleLength);

      int localCursor = 0;
      for (var aitItem in aitSegments) {
        final int segmentStart = aitItem.segment.start;
        final int segmentEnd = aitItem.segment.endIndex;
        if (segmentEnd <= chunkStart || segmentStart >= chunkEnd) {
          continue;
        }

        final int localStart = max(segmentStart, chunkStart) - chunkStart;
        final int localEnd = min(segmentEnd, chunkEnd) - chunkStart;
        if (localEnd <= localStart || localStart >= visibleText.length) {
          continue;
        }
        final int safeLocalEnd = min(localEnd, visibleText.length);

        if (localStart > localCursor) {
          spans.add(
            TextSpan(
              text: visibleText.substring(localCursor, localStart),
              style: TextStyle(fontSize: textSize, color: textColor),
            ),
          );
        }

        final String mentionText =
            visibleText.substring(localStart, safeLocalEnd);
        spans.add(
          TextSpan(
            text: mentionText,
            style: TextStyle(fontSize: textSize, color: textAitColor),
            recognizer: TapGestureRecognizer()
              ..onTap = () {
                //点击@消息，如果有自定义回调，则回调，否则跳转到用户详情页
                if (chatUIConfig?.onTapAitLink != null) {
                  chatUIConfig?.onTapAitLink?.call(
                    aitItem.account,
                    mentionText,
                  );
                } else if (onTapAitLink != null) {
                  onTapAitLink(aitItem.account, mentionText);
                } else if (aitItem.account != AitContactsModel.accountAll) {
                  if (IMKitClient.account() != aitItem.account) {
                    goToContactDetail(context, aitItem.account);
                  } else {
                    gotoMineInfoPage(context);
                  }
                }
              },
          ),
        );
        localCursor = safeLocalEnd;
      }

      if (localCursor < visibleText.length) {
        spans.add(
          TextSpan(
            text: visibleText.substring(localCursor),
            style: TextStyle(fontSize: textSize, color: textColor),
          ),
        );
      }
    } else {
      //没有@消息，直接返回
      spans.add(
        TextSpan(
          text: text,
          style: TextStyle(fontSize: textSize, color: textColor),
        ),
      );
    }
    return spans;
  }

  ///处理文本消息中的表情
  static WidgetSpan? imageSpan(String? tag) {
    var item = EmojiUtil.instance.emojiMap[tag ?? ''];
    if (item == null) return null;
    String source = item.source;
    return WidgetSpan(
      child:
          CommonImage.asset(source, package: kPackage, height: 24, width: 24),
    );
  }

  //获取消息发送前的参数
  static Future<NIMSendMessageParams> getSenderParams(
    NIMMessage message,
    String conversationId, {
    NIMMessagePushConfig? pushConfig,
  }) async {
    //push Config
    pushConfig ??= NIMMessagePushConfig();
    if (ChatKitClient.instance.chatUIConfig.getPushPayload != null) {
      final pushPayload = await ChatKitClient
          .instance.chatUIConfig.getPushPayload!(message, conversationId);
      pushConfig.pushPayload = jsonEncode(pushPayload);
    }
    //message config
    final readEnable = await ConfigRepo.getShowReadStatus();

    final messageConfig = NIMMessageConfig(
      readReceiptEnabled: readEnable,
      unreadEnabled: true,
    );
    NIMSendMessageParams params = NIMSendMessageParams(
      messageConfig: messageConfig,
      pushConfig: pushConfig,
    );
    return params;
  }

  static Map<String, dynamic>? _deviceServerExtension;
  static Future<Map<String, dynamic>?>? _deviceServerExtensionFuture;

  static Future<Map<String, dynamic>?> _ensureDeviceServerExtension() {
    final cached = _deviceServerExtension;
    if (cached != null) {
      return Future.value(cached);
    }
    final pending = _deviceServerExtensionFuture;
    if (pending != null) {
      return pending;
    }
    _deviceServerExtensionFuture = _loadDeviceServerExtension();
    return _deviceServerExtensionFuture!;
  }

  static Future<Map<String, dynamic>?> _loadDeviceServerExtension() async {
    try {
      final result =
          await NimCore.instance.loginService.getCurrentLoginClient();
      final client = result.isSuccess ? result.data : null;
      final extension = _buildDeviceServerExtension(client);
      _deviceServerExtension = extension;
      return extension;
    } catch (_) {
      return null;
    } finally {
      _deviceServerExtensionFuture = null;
    }
  }

  static Map<String, dynamic> _buildDeviceServerExtension(
      NIMLoginClient? client) {
    String typeLabel;
    switch (client?.type) {
      case NIMLoginClientType.loginClientTypeAndroid:
        typeLabel = 'android';
        break;
      case NIMLoginClientType.loginClientTypeIOS:
        typeLabel = 'ios';
        break;
      case NIMLoginClientType.loginClientTypePC:
        typeLabel = 'pc';
        break;
      case NIMLoginClientType.loginClientTypeMac:
        typeLabel = 'mac';
        break;
      case NIMLoginClientType.loginClientTypeWeb:
        typeLabel = 'web';
        break;
      case NIMLoginClientType.loginClientTypeRestful:
        typeLabel = 'rest';
        break;
      case NIMLoginClientType.loginClientTypeHarmony:
        typeLabel = 'harmony';
        break;
      case NIMLoginClientType.loginClientTypeWinPhone:
        typeLabel = 'winphone';
        break;
      case NIMLoginClientType.loginClientTypeUnknown:
      case null:
        typeLabel = 'unknown';
        break;
    }

    return {
      'type': typeLabel,
      'os': client?.os ?? '',
      'clientId': client?.clientId ?? '',
      'clientIp': client?.clientIP ?? '',
    };
  }

  static Future<void> attachDeviceServerExtension(NIMMessage message) async {
    final deviceExtension = await _ensureDeviceServerExtension();
    if (deviceExtension == null || deviceExtension.isEmpty) {
      return;
    }

    final merged = <String, dynamic>{};
    final existingExtension = message.serverExtension;
    if (existingExtension?.isNotEmpty == true) {
      try {
        final decoded = jsonDecode(existingExtension!);
        if (decoded is Map) {
          merged.addAll(Map<String, dynamic>.from(decoded));
        }
      } catch (_) {
        merged['raw'] = existingExtension;
      }
    }

    merged['d'] = deviceExtension;
    message.serverExtension = jsonEncode(merged);
  }

  static Future<void> sendTextMessageWithAckAndDeviceExtension(
    String conversationId,
    String text, {
    NIMMessageAIConfigParams? aiConfigParams,
  }) async {
    final msgBuildResult = await MessageCreator.createTextMessage(text);
    if (!msgBuildResult.isSuccess || msgBuildResult.data == null) {
      return;
    }

    await attachDeviceServerExtension(msgBuildResult.data!);

    final readEnable = await ConfigRepo.getShowReadStatus();
    final params = NIMSendMessageParams(
      messageConfig: NIMMessageConfig(readReceiptEnabled: readEnable),
    );
    params.aiConfig = aiConfigParams;

    final result = await ChatMessageRepo.sendMessage(
      message: msgBuildResult.data!,
      conversationId: conversationId,
      params: params,
    );
    if (!result.isSuccess) {
      if (result.code == ChatMessageRepo.errorInBlackList) {
        ChatMessageRepo.saveTipsMessage(
            conversationId, S.of().chatMessageSendFailedByBlackList);
      }
      if (result.code == 104404) {
        ChatMessageRepo.saveTipsMessage(
            conversationId, S.of().notFriendLocalTips);
      }
    }
  }

  ///根据消息获取内容，作为数字人参数
  static String? getAIContentMsg(NIMMessage? message) {
    if (message == null) {
      return null;
    }

    if (message.messageType == NIMMessageType.text) {
      return Encrypt.shared.decrypt(message.text ?? '');
    }

    if (message.messageType == NIMMessageType.custom) {
      final multiLineMap = MessageHelper.parseMultiLineMessage(message);
      if (multiLineMap != null &&
          multiLineMap[ChatMessage.keyMultiLineTitle] != null) {
        return multiLineMap[ChatMessage.keyMultiLineTitle]! +
            (multiLineMap[ChatMessage.keyMultiLineBody] ?? '');
      }
    }

    return null;
  }

  /// 是否是数字人发送的消息
  static bool isReceivedMessageFromAi(NIMMessage message) {
    final aiConfig = message.aiConfig;
    if (aiConfig != null) {
      return aiConfig.aiStatus == NIMMessageAIStatus.response &&
          aiConfig.accountId?.isNotEmpty == true;
    }
    return false;
  }

  /// 删除群内指定成员的全部消息（云端+本地）
  static Future<void> deleteAllMessagesBySenderInTeam({
    required String teamId,
    required String senderAccountId,
  }) async {
    final conversationId =
        (await NimCore.instance.conversationIdUtil.teamConversationId(teamId))
            .data;
    if (conversationId == null || conversationId.isEmpty) {
      return;
    }
    while (true) {
      final params = NIMMessageSearchExParams(
        conversationId: conversationId,
        senderAccountIds: [senderAccountId],
        direction: NIMSearchDirection.V2NIM_SEARCH_DIRECTION_BACKWARD,
        limit: 50,
      );
      final result = await ChatMessageRepo.searchMessageEx(params, limit: 50);
      if (!result.isSuccess || result.data == null) {
        break;
      }
      final messages = <NIMMessage>[];
      for (final item in result.data!.items ?? []) {
        if (item.conversationId == conversationId) {
          messages.addAll(item.messages ?? []);
        }
      }
      if (messages.isEmpty) {
        break;
      }
      await ChatMessageRepo.deleteMessageList(messages);
      if (result.data!.hasMore != true) {
        break;
      }
    }
  }
}

enum ForwardType { normal, oneByOne, merge }

// 辅助类和方法
class TextMatch {
  final int start;
  final int end;
  final String text;
  final MatchType type;

  TextMatch({
    required this.start,
    required this.end,
    required this.text,
    required this.type,
  });
}

enum MatchType { phone, url }

class AitItemModel {
  String account;
  String text;
  AitSegment segment;

  AitItemModel(this.account, this.text, this.segment);
}

/// 构建消息内容
/// 无边框，无方向
/// 内容不可点击
Widget buildHistoryMessage(
  BuildContext context,
  NIMMessage message, {
  NIMTeam? teamInfo,
  String? keyword,
}) {
  final chatUIConfig = ChatKitClient.instance.chatUIConfig;
  var messageItemBuilder = chatUIConfig.messageBuilder;
  Widget? content;
  switch (message.messageType) {
    case NIMMessageType.text:
      if (messageItemBuilder?.textMessageBuilder != null) {
        content = messageItemBuilder!.textMessageBuilder!(message);
      } else {
        content = Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.only(
              bottomRight: Radius.circular(12),
              bottomLeft: Radius.circular(12),
              topRight: Radius.circular(12),
            ),
            color: '#E8EAED'.toColor(),
          ),
          child: ChatKitMessageTextItem(
            message: message,
            chatUIConfig: chatUIConfig,
          ),
        );
      }
      break;
    case NIMMessageType.audio:
      if (messageItemBuilder?.audioMessageBuilder != null) {
        content = messageItemBuilder!.audioMessageBuilder!(message);
      } else {
        content = Container(
          decoration: BoxDecoration(
            border: Border.all(color: '#F0F0F0'.toColor()),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(12),
              topRight: Radius.circular(12),
              bottomLeft: Radius.circular(12),
              bottomRight: Radius.circular(12),
            ),
          ),
          child: ChatKitMessageAudioItem(
            message: message,
            showDirection: false,
          ),
        );
      }
      break;
    case NIMMessageType.image:
      if (messageItemBuilder?.imageMessageBuilder != null) {
        content = messageItemBuilder!.imageMessageBuilder!(message);
      } else {
        content = ChatKitMessageImageItem(
          message: message,
          showDirection: false,
        );
      }
      break;
    case NIMMessageType.video:
      if (messageItemBuilder?.videoMessageBuilder != null) {
        content = messageItemBuilder!.videoMessageBuilder!(message);
      } else {
        content = ChatKitMessageVideoItem(message: message);
      }
      break;
    case NIMMessageType.notification:
      if (NotifyHelper.shouldPurgeNotification(message)) {
        unawaited(NotifyHelper.purgeNotificationLocally(message));
        return Container();
      }
      //如果被过滤，则返回空Widget
      if (!_filterNotification(message, teamInfo: teamInfo)) {
        return Container();
      }
      if (messageItemBuilder?.notifyMessageBuilder != null) {
        content = messageItemBuilder!.notifyMessageBuilder!(message);
      } else {
        content = ChatKitMessageNotificationItem(
          message: message,
        );
      }
      break;
    case NIMMessageType.tip:
      if (messageItemBuilder?.tipsMessageBuilder != null) {
        content = messageItemBuilder!.tipsMessageBuilder!(message);
      } else {
        content = ChatKitMessageTipsItem(message: message);
      }
      break;
    case NIMMessageType.file:
      if (messageItemBuilder?.fileMessageBuilder != null) {
        content = messageItemBuilder!.fileMessageBuilder!(message);
      } else {
        content = ChatKitMessageFileItem(message: message);
      }
      break;

    case NIMMessageType.location:
    default:
      if (message.messageType == NIMMessageType.location &&
          messageItemBuilder?.locationMessageBuilder != null) {
        content = messageItemBuilder!.locationMessageBuilder!.call(message);
        break;
      }
      if (message.messageType == NIMMessageType.call &&
          messageItemBuilder?.avChatMessageBuilder != null) {
        content = messageItemBuilder!.avChatMessageBuilder!.call(message);
        break;
      }
      if (message.messageType == NIMMessageType.custom) {
        final claimTip = RedPacketClaimTipData.fromMessage(message);
        if (claimTip != null) {
          content = ChatKitMessageTipsItem(message: message);
          break;
        }
        final revokeMessage = RevokeCustomMessageData.fromMessage(message);
        if (revokeMessage != null) {
          content = ChatKitMessageTipsItem(message: message);
          break;
        }
        var mergedMessage = MergeMessageHelper.parseMergeMessage(message);
        var multiLineMap = MessageHelper.parseMultiLineMessage(message);
        var multiLineTitle = multiLineMap?[ChatMessage.keyMultiLineTitle];
        var multiLineBody = multiLineMap?[ChatMessage.keyMultiLineBody];
        if (mergedMessage != null) {
          if (messageItemBuilder?.mergedMessageBuilder != null) {
            content = messageItemBuilder!.mergedMessageBuilder!.call(message);
          } else {
            content = Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.only(
                  bottomRight: Radius.circular(12),
                  bottomLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
                color: '#E8EAED'.toColor(),
              ),
              child: ChatKitMessageMergedItem(
                message: message,
                mergedMessage: mergedMessage,
                showMargin: false,
                diffDirection: false,
                chatUIConfig: ChatKitClient.instance.chatUIConfig,
              ),
            );
          }
          break;
        } else if (multiLineTitle != null) {
          content = Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.only(
                bottomRight: Radius.circular(12),
                bottomLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
              color: '#E8EAED'.toColor(),
            ),
            child: ChatKitMessageMultiLineItem(
              message: message,
              chatUIConfig: ChatKitClient.instance.chatUIConfig,
              title: multiLineTitle,
              body: multiLineBody,
              titleMaxLines: 1,
              bodyMaxLines: 2,
            ),
          );
          break;
        }
      }

      ///插件消息
      Widget? pluginBuilder = NimPluginCoreKit()
          .messageBuilderPool
          .buildMessageContent(context, message);
      if (pluginBuilder != null) {
        return pluginBuilder;
      }
      if (messageItemBuilder?.extendBuilder != null) {
        if (messageItemBuilder?.extendBuilder![message.messageType] != null) {
          content = messageItemBuilder!.extendBuilder![message.messageType]!(
            message,
          );
          break;
        }
      }
      content = ChatKitMessageNonsupportItem();
      break;
  }
  return IgnorePointer(child: content);
}

///过滤消息
///返回结果为是否展示
bool _filterNotification(NIMMessage message, {NIMTeam? teamInfo}) {
  if (NotifyHelper.shouldPurgeNotification(message)) {
    return false;
  }
  if (message.attachment is NIMMessageNotificationAttachment) {
    NIMMessageNotificationAttachment attachment =
        message.attachment as NIMMessageNotificationAttachment;
    if (attachment.type == NIMMessageNotificationType.teamOwnerTransfer &&
        getIt<TeamProvider>().isGroupTeam(teamInfo)) {
      return false;
    }
  }
  return true;
}

/// 转发消息
void showForwardMessageDialog(BuildContext context, NIMMessage message) async {
  final sessionName = await _getSessionName(
    message.conversationId!,
    message.conversationType!,
  );
  ChatMessageHelper.showForwardSelector(context, (
    conversationId, {
    String? postScript,
    bool? isLastUser,
  }) {
    haveConnectivity().then((value) async {
      if (value) {
        final params = await ChatMessageHelper.getSenderParams(
          message,
          conversationId,
        );
        ChatMessageRepo.forwardMessage(
          message,
          conversationId,
          params: params,
        ).then((value) {
          if (value.code == ChatMessageRepo.errorInBlackList) {
            ChatMessageRepo.saveTipsMessage(
              conversationId,
              S.of().chatMessageSendFailedByBlackList,
            );
          }
        });
      }
    });
    if (postScript?.isNotEmpty == true) {
      ChatMessageHelper.sendTextMessageWithAckAndDeviceExtension(
        conversationId,
        postScript!,
      );
    }
  }, sessionName: sessionName);
}

Future<String> _getSessionName(
  String conversationId,
  NIMConversationType conversationType,
) async {
  if (conversationType == NIMConversationType.p2p) {
    final accId = ChatKitUtils.getConversationTargetId(conversationId);
    final contactInfo = await ContactRepo.getFriend(accId);
    return DisplayNameHelper.resolve(
      displayName: contactInfo?.getName(needAlias: false),
      accountId: accId,
    );
  } else {
    final teamId = ChatKitUtils.getConversationTargetId(conversationId);
    var teamInfo = await TeamRepo.getTeamInfo(teamId, NIMTeamType.typeNormal);
    return teamInfo?.name ?? teamId;
  }
}

String getFormatTime(int timestamp, BuildContext context) {
  final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
  final locale = S.of(context).localeName;
  final now = DateTime.now();
  if (date.year == now.year && date.month == now.month && date.day == now.day) {
    return DateFormat.Hm(locale).format(date);
  } else if (date.year == now.year) {
    return '${DateFormat.MMMd(locale).format(date)} ${DateFormat.Hm(locale).format(date)}';
  } else {
    return '${DateFormat.yMMMd(locale).format(date)} ${DateFormat.Hm(locale).format(date)}';
  }
}
