// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'team_kit_client_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class TeamKitClientLocalizationsZh extends TeamKitClientLocalizations {
  TeamKitClientLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get teamSettingTitle => '设置';

  @override
  String get teamInfoTitle => '群信息';

  @override
  String get teamGroupInfoTitle => '讨论组信息';

  @override
  String get teamNameTitle => '群名称';

  @override
  String get teamGroupNameTitle => '讨论组名称';

  @override
  String get teamMemberTitle => '群成员';

  @override
  String get teamGroupMemberTitle => '讨论组成员';

  @override
  String get teamIconTitle => '群头像';

  @override
  String get teamGroupIconTitle => '讨论组头像';

  @override
  String get teamIntroduceTitle => '群介绍';

  @override
  String get teamMyNicknameTitle => '我在群里的昵称';

  @override
  String get teamMark => '置顶';

  @override
  String get teamHistory => '历史记录';

  @override
  String get teamMessageTip => '开启消息提醒';

  @override
  String get teamSessionPin => '聊天置顶';

  @override
  String get teamMute => '群禁言';

  @override
  String get teamInviteOtherPermission => '谁可以添加群成员';

  @override
  String get teamUpdateInfoPermission => '谁可以编辑群信息';

  @override
  String get teamNeedAgreedWhenBeInvitedPermission => '是否需要被邀请者同意';

  @override
  String get teamAdvancedDismiss => '解散群组';

  @override
  String get teamAdvancedQuit => '退出群组';

  @override
  String get teamGroupQuit => '退出讨论组';

  @override
  String get teamDefaultIcon => '选择默认图标';

  @override
  String get teamAllMember => '所有人';

  @override
  String get teamOwner => '群主';

  @override
  String get teamUpdateIcon => '修改头像';

  @override
  String get teamCancel => '取消';

  @override
  String get teamConfirm => '确认';

  @override
  String get teamQuitAdvancedTeamQuery => '是否退出群组？';

  @override
  String get teamQuitGroupTeamQuery => '是否退出讨论组？';

  @override
  String get teamDismissAdvancedTeamQuery => '是否解散群组？';

  @override
  String get teamSave => '保存';

  @override
  String get teamSearchMember => '搜索成员';

  @override
  String get teamNoPermission => '没有修改权限';

  @override
  String get teamNameMustNotEmpty => '群名称不可为空';

  @override
  String get teamManage => '群管理';

  @override
  String get teamAitPermission => '谁可以@所有人';

  @override
  String get teamManager => '管理员';

  @override
  String get teamAddManagers => '添加管理员';

  @override
  String get teamOwnerManager => '群主和管理员';

  @override
  String get teamMemberRemove => '移除';

  @override
  String get teamRemoveConfirm => '是否移除';

  @override
  String get teamRemoveConfirmContent => '移除后该成员将无管理权限';

  @override
  String get teamSettingFailed => '设置失败';

  @override
  String get teamMsgAitAllPrivilegeIsAll => '@所有人权限更新为所有人';

  @override
  String get teamMsgAitAllPrivilegeIsOwner => '@所有人权限更新为群主和管理员';

  @override
  String get teamManagers => '群管理员';

  @override
  String get teamSelectMembers => '请选择成员';

  @override
  String teamManagerLimit(String number) {
    return '最多只能设置$number个管理员';
  }

  @override
  String get teamNoOperatePermission => '您暂无操作权限';

  @override
  String get teamManagerEmpty => '暂无群管理人员';

  @override
  String get teamMemberRemoveContent => '移除后该成员将离开当前群组';

  @override
  String get teamRemoveRecent50Messages => '同时删除该成员最近50条发言';

  @override
  String get teamMemberRemoveFailed => '移除失败';

  @override
  String get teamManagerManagers => '管理管理员';

  @override
  String get teamMemberSelect => '人员选择';

  @override
  String get teamPermissionDeny => '您暂无权限操作';

  @override
  String get teamManagerRemoveFailed => '管理员移除失败';

  @override
  String get teamMemberEmpty => '暂无成员';

  @override
  String get teamEnterManager => '进群管理';

  @override
  String get teamManageJoinNeedAccept => '入群邀请需同意';

  @override
  String get teamManageJoinNeedAcceptDetail => '开启后，拉入入群， 需被邀请人同意后才可成功';

  @override
  String get teamManageApplyNeedAccept => '入群审核';

  @override
  String get teamManageApplyNeedAcceptDetail => '开启后，成员入群时需要群主或管理同意后才可加入';

  @override
  String get teamManageMutedLoadFailed => '禁言成员加载失败';

  @override
  String get teamManageNoOperableMember => '暂无可操作成员';

  @override
  String get teamManageMutedAlready => '所选成员已在禁言列表';

  @override
  String get teamManageMutedSuccess => '已禁言所选成员';

  @override
  String get teamManageMutedFailed => '禁言成员失败';

  @override
  String get teamManageMutedPartialFailed => '部分成员禁言失败';

  @override
  String get teamManageUnmuteFailed => '取消禁言失败';

  @override
  String get teamManageUnmuteSuccess => '已取消禁言';

  @override
  String get teamManageMutedLoading => '正在加载禁言成员...';

  @override
  String get teamManageUnmuteAction => '取消禁言';

  @override
  String get teamManageSetManager => '设置管理员';

  @override
  String get teamManageSensitiveWords => '设置群敏感词';

  @override
  String get teamManageSensitiveWordsNoPermission => '当前账号无权限修改';

  @override
  String get teamManageSensitiveWordsSaveSuccess => '保存成功';

  @override
  String get teamManageSensitiveWordsSaveFailed => '保存失败';

  @override
  String get teamManageSensitiveWordsHint => '请输入敏感词，每行一个';

  @override
  String get teamManageJoinVerify => '申请入群验证';

  @override
  String get teamManageInviteMembers => '邀请成员入群';

  @override
  String get teamManageBeInvitedVerify => '被邀入群验证';

  @override
  String get teamManageUpdateProfilePermission => '谁可以编辑群资料';

  @override
  String get teamManageUpdating => '更新中...';

  @override
  String get teamManageForbidRecall => '禁止群成员撤回';

  @override
  String get teamManageForbidAddFriend => '禁止群成员互加';

  @override
  String get teamManageTextOnly => '仅文本消息';

  @override
  String get teamManageAnnouncePopup => '群公告弹窗提示';

  @override
  String get teamManageMuteAll => '开启全员禁言';

  @override
  String get teamManageSpeakInterval => '发言频率限制(秒)';

  @override
  String get teamManageVirtualMemberCount => '虚拟人数';

  @override
  String get teamManageMemberLimit => '群人数上限';

  @override
  String get teamManageMemberLimitRangeInvalid => '群人数上限需在3000-5000之间';

  @override
  String get teamManageSpeakIntervalOff => '关闭';

  @override
  String teamManageSpeakIntervalValue(int seconds) {
    return '$seconds秒';
  }

  @override
  String get teamManageMuteAllHint => '启用后，仅群主和管理员可以发送消息。';

  @override
  String get teamManageAddMuted => '添加禁言成员';

  @override
  String get teamManageOptionAutoApprove => '自动同意';

  @override
  String get teamManageOptionAdminReview => '管理员审核';

  @override
  String get teamManageOptionRejectJoin => '禁止加群';

  @override
  String get teamManageOptionAllInvite => '所有人可邀请';

  @override
  String get teamManageOptionAllEdit => '所有人可编辑';

  @override
  String get teamManageOptionOnlyManagers => '仅群主和管理员';

  @override
  String get teamManageOptionNeedInviteeAgree => '需要被邀请人同意';

  @override
  String get teamManageOptionNoInviteeAgree => '不需要被邀请人同意';

  @override
  String get teamManageOptionAllMention => '所有人可@所有人';

  @override
  String get teamManageOptionOnlyManagersMention => '仅群主和管理员';

  @override
  String get teamManageOptionAutoPass => '自动通过';

  @override
  String get teamManageOptionNeedMemberAgree => '需成员同意';

  @override
  String get teamManageEditButton => '编辑';

  @override
  String teamId(String teamId) {
    return '群号：$teamId';
  }

  @override
  String teamOwnerName(String userName) {
    return '群主：$userName';
  }

  @override
  String teamIntro(String intro) {
    return '群介绍：$intro';
  }

  @override
  String get teamJoinApply => '加入群组';

  @override
  String get teamChat => '聊天';

  @override
  String get teamJoinApplicationHaveSent => '申请已发送';

  @override
  String get teamJoinApplicationSendError => '申请发送失败';

  @override
  String get teamMemberProfileTitle => '成员资料';

  @override
  String get teamMemberProfileSendMessage => '发送消息';

  @override
  String get teamMemberProfileTeamNick => '群昵称';

  @override
  String get teamMemberProfileAccount => 'ID';

  @override
  String get teamMemberProfileJoinTime => '入群时间';

  @override
  String get teamMemberProfileRole => '身份';

  @override
  String get teamMemberProfileRoleMember => '普通成员';

  @override
  String get teamMemberProfileMuteMember => '禁言';

  @override
  String get teamMemberProfileNicknameUnset => '未设置';

  @override
  String get teamMemberProfileManagerSet => '设为管理员';

  @override
  String get teamMemberProfileManagerUnset => '取消管理员';

  @override
  String get teamMemberProfileNickname => '昵称';

  @override
  String get teamMemberProfileSignature => '个人简介';

  @override
  String get teamMemberProfileRemoveFromTeam => '移出群组';

  @override
  String get teamMemberProfileStickTop => '置顶聊天';

  @override
  String get teamMemberProfileBlockUser => '拉黑用户';

  @override
  String get teamMemberProfileClearHistory => '清除聊天记录';

  @override
  String get teamMemberProfileClearHistoryConfirm => '确定清除当前会话的聊天记录？';

  @override
  String get teamMemberProfileClearHistorySuccess => '聊天记录已清除';

  @override
  String get teamMemberProfileClearHistoryFailed => '清除聊天记录失败';

  @override
  String get teamMemberProfileDeleteFriend => '删除好友';

  @override
  String teamMemberProfileDeleteFriendConfirm(String name) {
    return '是否删除好友$name？';
  }

  @override
  String get teamMemberProfileDeleteFriendSuccess => '已删除好友';

  @override
  String get teamMemberProfileNoConversation => '暂无会话';

  @override
  String get teamMemberProfileAddFriend => '添加好友';

  @override
  String get teamMemberProfileRequestSent => '已发送申请';

  @override
  String get teamMemberProfileFriendRequestSent => '好友申请已发送';

  @override
  String get teamMemberProfileRemark => '备注';

  @override
  String get teamMemberProfileAddFriendNoPermission => '无权限添加好友';

  @override
  String teamMemberProfileRemarkLabel(String name) {
    return '备注: $name';
  }

  @override
  String teamMemberProfileNicknameLabel(String name) {
    return '昵称: $name';
  }

  @override
  String get teamMemberProfileRequestAddFriend => '请求添加好友';

  @override
  String get teamMemberProfileDirectAddFriend => '直接添加好友';

  @override
  String get teamMemberSelectOnlyOne => '只能选择一位成员';

  @override
  String teamMemberSelectMaxCount(int count) {
    return '最多选择$count人';
  }

  @override
  String get teamAvatarUploadFailed => '头像上传失败';

  @override
  String get teamAvatarUploading => '头像上传中，请稍后';

  @override
  String get avatarEditTitle => '编辑头像';

  @override
  String get avatarEditDone => '完成';

  @override
  String get avatarEditFailed => '图片编辑失败';

  @override
  String get avatarLowResolutionTip => '图片分辨率较低，裁剪后可能模糊，建议选择更大图片';

  @override
  String teamUnmuteConfirmContent(String name) {
    return '是否取消 $name 的禁言';
  }

  @override
  String get teamRoleLabel => '角色';

  @override
  String get teamJoinTeamTimeLabel => '加入群组时间';
}
