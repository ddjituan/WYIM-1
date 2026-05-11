// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'contact_kit_client_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class ContactKitClientLocalizationsZh extends ContactKitClientLocalizations {
  ContactKitClientLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get contactTitle => '联系人';

  @override
  String contactNick(String userName) {
    return '昵称:$userName';
  }

  @override
  String contactAccount(String userName) {
    return '账号:$userName';
  }

  @override
  String get contactVerifyMessage => '验证消息';

  @override
  String get contactBlackList => '黑名单';

  @override
  String get contactTeam => '我的群组';

  @override
  String get contactAIUserList => '我的数字人';

  @override
  String get contactComment => '备注名';

  @override
  String get contactBirthday => '生日';

  @override
  String get contactPhone => '手机';

  @override
  String get contactMail => '邮箱';

  @override
  String get contactSignature => '个性签名';

  @override
  String get contactMessageNotice => '消息提醒';

  @override
  String get contactAddToBlacklist => '加入黑名单';

  @override
  String get contactChat => '聊天';

  @override
  String get contactDelete => '删除好友';

  @override
  String contactDeleteSpecificFriend(String userName) {
    return '将联系人\"$userName\"删除';
  }

  @override
  String get contactCancel => '取消';

  @override
  String get contactAddFriend => '添加好友';

  @override
  String get contactYouWillNeverReceiveAnyMessageFromThosePerson =>
      '你不会收到列表中任何联系人的消息';

  @override
  String get contactRelease => '解除';

  @override
  String get contactUserSelector => '人员选择';

  @override
  String contactSureWithCount(String count) {
    return '确定($count)';
  }

  @override
  String get contactSelectAsMost => '选择人员已达上限';

  @override
  String get contactClean => '清空';

  @override
  String get contactAccept => '同意';

  @override
  String get contactAccepted => '已同意';

  @override
  String get contactRejected => '已拒绝';

  @override
  String get contactIgnored => '已忽略';

  @override
  String get contactExpired => '已过期';

  @override
  String get contactReject => '拒绝';

  @override
  String get contactYouAreNowFriends => '已添加你为好友';

  @override
  String get contactHeIsNowFriends => '已添加对方为好友';

  @override
  String contactApplyFrom(String user) {
    return '$user好友申请';
  }

  @override
  String contactSomeoneInviteYourJoinTeam(String user, String team) {
    return '$user邀请您加入群组\"$team\"';
  }

  @override
  String contactSomeAcceptYourApply(String user) {
    return '$user通过了好友申请';
  }

  @override
  String contactSomeRejectYourApply(String user) {
    return '$user拒绝了好友申请';
  }

  @override
  String contactSomeAcceptYourInvitation(String user) {
    return '$user通过入群邀请';
  }

  @override
  String contactSomeRejectYourInvitation(String user) {
    return '$user拒绝了入群邀请';
  }

  @override
  String contactSomeAddYourAsFriend(String user) {
    return '$user已经添加你为好友';
  }

  @override
  String contactSomeoneApplyJoinTeam(String user, String team) {
    return '$user申请加入$team';
  }

  @override
  String contactSomeRejectYourTeamApply(String user) {
    return '$user拒绝了你入群申请';
  }

  @override
  String get contactSave => '保存';

  @override
  String get contactHaveSendApply => '已发送申请';

  @override
  String get systemVerifyMessageEmpty => '暂无验证消息';

  @override
  String get verifyAgreeMessageText => '我通过了你的好友申请，现在可以开始聊天了';

  @override
  String get verifyMessageHaveBeenHandled => '该验证消息已在其他端处理';

  @override
  String operationFailed(String code) {
    return '操作失败:$code';
  }

  @override
  String get contactSelectEmptyTip => '请选择联系人';

  @override
  String get contactFriendEmpty => '暂无好友';

  @override
  String get contactUserOnline => '在线';

  @override
  String get contactUserOffline => '从未上线';

  @override
  String get myFriend => '我的好友';

  @override
  String get aiUsers => '数字人';

  @override
  String get aiUsersEmpty => '暂无数字人';

  @override
  String get team => '群';

  @override
  String get friend => '好友';

  @override
  String teamJoinApply(String teamName) {
    return '申请加入:$teamName';
  }

  @override
  String teamJoinApplyReject(String teamName) {
    return '拒绝了申请入群请求:$teamName';
  }

  @override
  String teamJoinInvitation(String teamName) {
    return '邀请你加入:$teamName';
  }

  @override
  String teamJoinInvitationReject(String teamName) {
    return '拒绝了入群邀请 :$teamName';
  }

  @override
  String get teamJoinedTip => '你已加入群组';

  @override
  String get teamMemberLimited => '群组人数达到上限';

  @override
  String get teamMemberAlreadyExist => '已在群组';

  @override
  String get teamNotExist => '群组已解散';

  @override
  String get teamVerifyNoPermission => '暂无权限';

  @override
  String get contactNoConversation => '暂无会话';

  @override
  String get contactFriendRequestSent => '已发送好友申请';

  @override
  String get contactAddFriendSuccess => '添加成功!';

  @override
  String get contactNoPermissionAddFriend => '无权限添加好友';

  @override
  String get contactServiceException => '服务异常';

  @override
  String get contactNoChatHistory => '暂无聊天记录';

  @override
  String get contactClearHistorySuccess => '聊天记录已清除';

  @override
  String get contactClearHistoryFailed => '清除聊天记录失败';

  @override
  String get contactClearHistoryTitle => '清除聊天记录';

  @override
  String get contactClearHistoryContent => '确定要清除当前会话的聊天记录吗？';

  @override
  String get contactConfirm => '确定';

  @override
  String get contactFindChatContent => '查找聊天内容';

  @override
  String get contactDoNotDisturb => '消息免打扰';

  @override
  String get contactStickConversation => '置顶聊天';

  @override
  String get contactBlockUser => '拉黑用户';

  @override
  String get contactClearChatHistory => '清除聊天记录';

  @override
  String get contactDeleteFriendAction => '删除好友';

  @override
  String get contactBlacklistNotice => '已添加至黑名单，你将不再收到对方消息';

  @override
  String get contactNickname => '昵称';

  @override
  String get contactSendMessage => '发送消息';

  @override
  String get contactProfileEdit => '编辑';

  @override
  String get contactSearchHint => '搜索联系人';

  @override
  String contactLastOnline(String time) {
    return '最后在线:$time';
  }

  @override
  String get contactSearchTeamHint => '搜索群组';
}
