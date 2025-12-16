// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'contact_kit_client_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class ContactKitClientLocalizationsEn extends ContactKitClientLocalizations {
  ContactKitClientLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get contactTitle => 'Contacts';

  @override
  String contactNick(String userName) {
    return 'Nick:$userName';
  }

  @override
  String contactAccount(String userName) {
    return 'Account:$userName';
  }

  @override
  String get contactVerifyMessage => 'Verify Message';

  @override
  String get contactBlackList => 'Black List';

  @override
  String get contactTeam => 'My Team';

  @override
  String get contactAIUserList => 'My AI User';

  @override
  String get contactComment => 'Comment';

  @override
  String get contactBirthday => 'Birthday';

  @override
  String get contactPhone => 'Phone';

  @override
  String get contactMail => 'E-Mail';

  @override
  String get contactSignature => 'Signature';

  @override
  String get contactMessageNotice => 'MessageNotice';

  @override
  String get contactAddToBlacklist => 'Add Black List';

  @override
  String get contactChat => 'Go Chat';

  @override
  String get contactDelete => 'Delete Friend';

  @override
  String contactDeleteSpecificFriend(String userName) {
    return 'Delete\"$userName\"';
  }

  @override
  String get contactCancel => 'Cancel';

  @override
  String get contactAddFriend => 'Add Friend';

  @override
  String get contactYouWillNeverReceiveAnyMessageFromThosePerson =>
      'You will never receive any message from those person';

  @override
  String get contactRelease => 'Release';

  @override
  String get contactUserSelector => 'User Selector';

  @override
  String contactSureWithCount(String count) {
    return 'Done($count)';
  }

  @override
  String get contactSelectAsMost => 'Selected too many users';

  @override
  String get contactClean => 'Clean';

  @override
  String get contactAccept => 'Accept';

  @override
  String get contactAccepted => 'Accepted';

  @override
  String get contactRejected => 'Rejected';

  @override
  String get contactIgnored => 'Ignored';

  @override
  String get contactExpired => 'Expired';

  @override
  String get contactReject => 'Reject';

  @override
  String contactApplyFrom(String user) {
    return 'Friend apply $user';
  }

  @override
  String contactSomeoneInviteYourJoinTeam(String user, String team) {
    return '$user had invited you to join $team';
  }

  @override
  String contactSomeAcceptYourApply(String user) {
    return '$user had accepted your apply';
  }

  @override
  String contactSomeRejectYourApply(String user) {
    return '$user had rejected your apply';
  }

  @override
  String contactSomeAcceptYourInvitation(String user) {
    return '$user had accepted your invitation';
  }

  @override
  String contactSomeRejectYourInvitation(String user) {
    return '$user had rejected your invitation';
  }

  @override
  String contactSomeAddYourAsFriend(String user) {
    return '$user have add you as friend';
  }

  @override
  String contactSomeoneApplyJoinTeam(String user, String team) {
    return '$user apply join $team';
  }

  @override
  String contactSomeRejectYourTeamApply(String user) {
    return '$user rejected your team apply';
  }

  @override
  String get contactSave => 'Save';

  @override
  String get contactHaveSendApply => 'Apply have been sent';

  @override
  String get systemVerifyMessageEmpty => 'Verify Message Empty';

  @override
  String get verifyAgreeMessageText => 'Nice to meet you，let\'s chat';

  @override
  String get verifyMessageHaveBeenHandled => 'Already done on other devices';

  @override
  String operationFailed(String code) {
    return 'Handle Fail:$code';
  }

  @override
  String get contactSelectEmptyTip => 'No Member';

  @override
  String get contactFriendEmpty => 'No Friend';

  @override
  String get contactUserOnline => 'Online';

  @override
  String get contactUserOffline => 'Offline';

  @override
  String get myFriend => 'MY FRIENDS';

  @override
  String get aiUsers => 'AI USERS';

  @override
  String get aiUsersEmpty => 'No AIUser';

  @override
  String get team => 'Team';

  @override
  String get friend => 'Friend';

  @override
  String teamJoinApply(String teamName) {
    return 'Apply to join:$teamName';
  }

  @override
  String teamJoinApplyReject(String teamName) {
    return 'Reject your Apply join:$teamName';
  }

  @override
  String teamJoinInvitation(String teamName) {
    return 'Invite you join:$teamName';
  }

  @override
  String teamJoinInvitationReject(String teamName) {
    return 'Reject your Invitation for :$teamName';
  }

  @override
  String get teamMemberLimited => 'Team member limited.';

  @override
  String get teamMemberAlreadyExist => 'Team member already exist';

  @override
  String get teamNotExist => 'Team have Dismissed';

  @override
  String get teamVerifyNoPermission => 'Have No Permission';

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
}
