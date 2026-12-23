// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'chat_kit_client_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class ChatKitClientLocalizationsZh extends ChatKitClientLocalizations {
  ChatKitClientLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String chatMessageSendHint(String userName) {
    return '发送给 $userName';
  }

  @override
  String get chatPressedToSpeak => '按住说话';

  @override
  String get chatMessageVoiceIn => '松开发送，按住滑到空白区域取消';

  @override
  String get chatMessagePickPhoto => '照片';

  @override
  String get chatMessagePickVideo => '视频';

  @override
  String get chatMessageMoreShoot => '拍摄';

  @override
  String get chatMessageTakePhoto => '拍照';

  @override
  String get chatMessageTakeVideo => '摄像';

  @override
  String get chatMessageNonsupport => '当前版本暂不支持该消息体';

  @override
  String get chatMessageMoreFile => '文件';

  @override
  String get chatMessageMoreTranslate => '翻译';

  @override
  String get chatTranslateTo => '翻译为...';

  @override
  String get chatTranslateSure => '译文';

  @override
  String get chatTranslating => '翻译中...';

  @override
  String get chatTranslateUse => '使用↓';

  @override
  String get chatTranslateLanguageTitle => '将输入内容翻译为';

  @override
  String get chatTranslateChangeLanguage => '更改翻译语言';

  @override
  String get chatMessageCancelTranslate => '取消翻译';

  @override
  String get chatMessageVoiceToText => '转文字';

  @override
  String get chatMessageCancelVoiceToText => '取消转文字';

  @override
  String get chatMessageMoreLocation => '位置';

  @override
  String get chatMessageAMapNotFound => '未检测到高德地图';

  @override
  String get chatMessageTencentMapNotFound => '未检测到腾讯地图';

  @override
  String get chatMessageAMap => '高德地图';

  @override
  String get chatMessageTencentMap => '腾讯地图';

  @override
  String get chatMessageUnknownType => '未知类型';

  @override
  String get chatMessageImageSave => '图片已保存';

  @override
  String get chatMessageImageSaveFail => '图片保存失败';

  @override
  String get chatMessageVideoSave => '视频已保存';

  @override
  String get chatMessageVideoSaveFail => '视频保存失败';

  @override
  String get chatMessageActionCopy => '复制';

  @override
  String get chatMessageActionCopyData => '复制数据';

  @override
  String get chatMessageActionCopyText => '复制文本';

  @override
  String get chatMessageActionCopyMoneyAnalysis => '复制分析数据';

  @override
  String get chatMessageCopyMoneyAnalysisSuccess => '数据已复制';

  @override
  String get chatMessageActionSave => '保存';

  @override
  String get chatMessageActionReply => '回复';

  @override
  String get chatMessageActionEdit => '编辑';

  @override
  String get chatMessageActionForward => '转发';

  @override
  String get chatMessageActionPin => '置顶';

  @override
  String get chatMessageActionUnPin => '取消置顶';

  @override
  String get chatMessageActionMultiSelect => '多选';

  @override
  String get chatMessageActionCollect => '收藏';

  @override
  String get chatSearchLocateMessage => '定位到聊天';

  @override
  String get chatMessageActionDelete => '删除';

  @override
  String get chatMessageActionRevoke => '撤回';

  @override
  String chatMessagePopSeen(String count) {
    return '已读 $count';
  }

  @override
  String chatMessagePopUnseen(String count) {
    return '未读 $count';
  }

  @override
  String get chatMessageAckAllUnread => '全部成员未读';

  @override
  String get chatMessageAckAllRead => '全部成员已读';

  @override
  String chatMessageAckReadCount(int count) {
    return '$count个成员已读';
  }

  @override
  String get chatMessageCopySuccess => '复制成功';

  @override
  String get chatMessageCollectSuccess => '收藏成功';

  @override
  String get chatMessageDeleteConfirm => '删除此消息？';

  @override
  String get chatMessageRevokeConfirm => '撤回此消息？';

  @override
  String get chatMessageHaveBeenRevokedOrDelete => '该消息已被撤回或者删除';

  @override
  String chatMessageRevokedOperatorTip(
      String revoker, String target, String message) {
    return '$revoker 撤回了 $target 的$message';
  }

  @override
  String chatMessageRevokeSelfTip(String message) {
    return '您撤回了$message';
  }

  @override
  String chatMessageRevokeUserTip(String revoker, String message) {
    return '$revoker撤回了$message';
  }

  @override
  String get chatMessageRevokedContentText => '一条文本消息';

  @override
  String get chatMessageRevokedContentImage => '一张图片';

  @override
  String get chatMessageRevokedContentAudio => '一条语音';

  @override
  String get chatMessageRevokedContentVideo => '一段视频';

  @override
  String get chatMessageRevokedContentFile => '一个文件';

  @override
  String get chatMessageRevokedContentLocation => '一个位置';

  @override
  String get chatMessageRevokedContentCall => '一次通话';

  @override
  String get chatMessageRevokedContentGeneric => '一条消息';

  @override
  String get chatMessageRevokedContentSticker => '一个贴纸表情';

  @override
  String chatMessagePinMessage(String userName) {
    return '$userName置顶了这条信息，对话内容双方均可见';
  }

  @override
  String chatMessagePinMessageForTeam(String userName) {
    return '$userName置顶了这条信息，所有群成员均可见';
  }

  @override
  String get chatMessageHaveBeenRevoked => '此消息已撤回';

  @override
  String get chatMessageReedit => ' 重新编辑 >';

  @override
  String get chatMessageYou => '你';

  @override
  String chatMessageEditedHint(String displayName, String time) {
    return '$displayName 已于 $time 重新编辑';
  }

  @override
  String get chatMessageEditTitle => '编辑消息';

  @override
  String get chatMessageEditOriginalContent => '编辑前的内容会显示在这里';

  @override
  String get chatMessageEditOriginalContentInInput => '编辑前的内容如下';

  @override
  String get chatMessageRevokeOverTime => '已超过时间无法撤回';

  @override
  String get chatMessageRevokeFailed => '撤回失败';

  @override
  String chatMessageReplySomeone(String content) {
    return '回复 $content';
  }

  @override
  String get chatMessageBriefImage => '[图片]';

  @override
  String get chatSendImageTitle => '发送图片';

  @override
  String get chatImageCaptionHint => '添加说明';

  @override
  String get chatMessageBriefAudio => '[语音]';

  @override
  String get chatMessageBriefVideo => '[视频]';

  @override
  String get chatMessageBriefLocation => '[地理位置]';

  @override
  String get chatMessageBriefFile => '[文件]';

  @override
  String get chatMessageBriefCustom => '[自定义消息]';

  @override
  String get chatMessageBriefChatHistory => '[聊天记录]';

  @override
  String get chatSetting => '聊天设置';

  @override
  String get chatMessageSignal => '置顶消息';

  @override
  String get chatMessageOpenMessageNotice => '开启消息提醒';

  @override
  String get chatMessageSetTop => '聊天置顶';

  @override
  String get chatMessageSetPin => 'PIN置顶';

  @override
  String get chatMessageSend => '发送';

  @override
  String chatAdviceTeamNotifyInvite(String user, String members) {
    return '$user 邀请$members加入群组';
  }

  @override
  String chatDiscussTeamNotifyInvite(String user, String members) {
    return '$user邀请$members加入讨论组';
  }

  @override
  String chatDiscussTeamNotifyRemove(String users) {
    return '$users已被移出讨论组';
  }

  @override
  String chatAdvancedTeamNotifyRemove(String users, String admin) {
    return '$users已被$admin移出群';
  }

  @override
  String chatDiscussTeamNotifyLeave(String users) {
    return '$users离开了讨论组';
  }

  @override
  String chatAdvancedTeamNotifyLeave(String user) {
    return '$user 退出了群组';
  }

  @override
  String chatTeamNotifyDismiss(String users) {
    return '$users解散了群';
  }

  @override
  String chatTeamNotifyManagerPass(String members) {
    return '管理员通过用户$members的入群申请';
  }

  @override
  String chatTeamNotifyTransOwner(String members, String user) {
    return '$user将群转移给$members';
  }

  @override
  String chatTeamNotifyAddManager(String member) {
    return '$member被任命为管理员';
  }

  @override
  String chatTeamNotifyRemoveManager(String member) {
    return '$member被撤销管理员身份';
  }

  @override
  String chatTeamNotifyAcceptInvite(String members, String user) {
    return '$user接受了$members的入群邀请';
  }

  @override
  String chatTeamNotifyMute(String user, String admin) {
    return '$user被$admin禁言';
  }

  @override
  String chatTeamNotifyUnMute(String user, String admin) {
    return '$user被$admin解除禁言';
  }

  @override
  String get chatMessageUnknownNotification => '未知通知';

  @override
  String chatTeamNotifyUpdateName(String user, String name) {
    return '$user 更新群名称为\"$name\"';
  }

  @override
  String chatTeamNotifyUpdateIntroduction(String user) {
    return '$user 更新了群介绍';
  }

  @override
  String chatTeamNoticeUpdate(String notice) {
    return '群公告变更为$notice';
  }

  @override
  String chatTeamVerifyUpdateAsNeedVerify(String name) {
    return '$name开启了入群审核';
  }

  @override
  String chatTeamVerifyUpdateAsNeedNoVerify(String name) {
    return '$name关闭了入群审核';
  }

  @override
  String chatTeamInviteUpdateAsNeedVerify(String name) {
    return '$name开启了入群邀请需要同意';
  }

  @override
  String chatTeamInviteUpdateAsNeedNoVerify(String name) {
    return '$name关闭了入群邀请需要同意';
  }

  @override
  String get chatTeamVerifyUpdateAsDisallowAnyoneJoin => '群身份验证权限更新为不容许任何人申请加入';

  @override
  String chatTeamNotifyUpdateExtension(String name) {
    return '扩展字段被更新为$name';
  }

  @override
  String chatTeamNotifyUpdateExtensionServer(String name) {
    return '扩展字段（服务器）被更新为$name';
  }

  @override
  String chatTeamNotifyUpdateTeamAvatar(String user) {
    return '$user 更新了群头像';
  }

  @override
  String chatTeamInvitationPermissionUpdate(String user, String permission) {
    return '$user 更新了群权限\"邀请他人权限\"为\"$permission\"';
  }

  @override
  String chatTeamModifyResourcePermissionUpdate(
      String user, String permission) {
    return '$user 更新了群权限\"群资料修改权限\"为\"$permission\"';
  }

  @override
  String chatTeamInvitedIdVerifyPermissionUpdate(String permission) {
    return '群被邀请人身份验证权限被更新为$permission';
  }

  @override
  String chatTeamModifyExtensionPermissionUpdate(String permission) {
    return '群扩展字段修改权限被更新为$permission';
  }

  @override
  String get chatTeamAllMute => '当前群主设置为禁言';

  @override
  String chatTeamCancelAllMute(String name) {
    return '$name 关闭了全员禁言';
  }

  @override
  String chatTeamFullMute(String name) {
    return '$name 开启了全员禁言';
  }

  @override
  String get chatMuteNicknameForbiddenUser => '您的昵称包含违禁词，请修改后发言';

  @override
  String get chatMuteNicknameForbiddenTeam => '群名称包含违禁词，请等群主修改后发言';

  @override
  String get chatSensitiveContentForbidden => '消息内容包含违禁词，发送失败';

  @override
  String get chatMuteAllEnabled => '全员禁言中';

  @override
  String get chatMuteYouAreMuted => '您已被禁言';

  @override
  String chatTeamUpdate(String key, String value) {
    return '群$key被更新为$value';
  }

  @override
  String get chatAvatarMuteMember => '禁言';

  @override
  String get chatAvatarUnmuteMember => '取消禁言';

  @override
  String get chatAvatarViewHistory => '查看发言记录';

  @override
  String get chatAvatarViewCloudHistory => '查看云端发言记录';

  @override
  String get chatAvatarRemoveMember => '移出群聊';

  @override
  String get chatAvatarRemoveConfirm => '确定移除该成员？';

  @override
  String get chatAvatarRemoveRecent50Messages => '同时删除该成员最近50条发言';

  @override
  String get chatAvatarDeleteAllMessages => '删除此人所有发言';

  @override
  String get chatAvatarRevokeAllMessages => '撤回此人最近10条发言';

  @override
  String get chatAvatarDeleteAllMessagesConfirm => '确定删除此人在本群的全部发言？';

  @override
  String get chatAvatarRevokeAllMessagesConfirm => '确定撤回此人在本群最近10条发言？';

  @override
  String get chatAvatarMemberMessagesProcessing => '正在处理发言...';

  @override
  String get chatAvatarMemberMessagesEmpty => '没有可处理的发言';

  @override
  String get chatAvatarDeleteMessagesSuccess => '已删除此人的发言';

  @override
  String get chatAvatarDeleteMessagesFallback => '删除失败的发言已改为撤回';

  @override
  String get chatAvatarDeleteMessagesRevoked => '删除失败，已改为撤回';

  @override
  String get chatAvatarDeleteMessagesPartial => '已处理此人的部分发言';

  @override
  String get chatAvatarDeleteMessagesFailed => '删除发言失败';

  @override
  String get chatAvatarRevokeMessagesSuccess => '已撤回此人的发言';

  @override
  String get chatAvatarRevokeMessagesPartial => '已撤回此人的部分发言';

  @override
  String get chatAvatarRevokeMessagesFailed => '撤回发言失败';

  @override
  String get messageSearchTitle => '历史记录';

  @override
  String get messageSearchHint => '搜索聊天内容';

  @override
  String get searchTeamMember => '搜索群成员';

  @override
  String get messageSearchEmpty => '暂无聊天记录';

  @override
  String get messageSearchEntryMember => '群成员';

  @override
  String get messageSearchEntryDate => '日期';

  @override
  String get messageSearchEntryMedia => '图片与视频';

  @override
  String get messageSearchEntryUserCard => '名片';

  @override
  String get messageSearchEntrySticker => '贴纸表情';

  @override
  String get messageSearchResultMember => '按群成员查找';

  @override
  String get messageSearchResultDate => '按日期查找';

  @override
  String get messageSearchResultMedia => '查找图片与视频消息';

  @override
  String get messageSearchResultUserCard => '查找名片消息';

  @override
  String get messageSearchResultSticker => '查找贴纸表情消息';

  @override
  String get historyImageTitle => '图片';

  @override
  String get historyNoRelatedMessages => '暂无相关消息';

  @override
  String get historyNoMoreMessages => '没有更多了';

  @override
  String get historyCustomMessageFallback => '[自定义消息]';

  @override
  String get dateSearchPickerTitle => '按日期搜索';

  @override
  String get dateSearchPickerDone => '完成';

  @override
  String get dateSearchPickerToday => '今天';

  @override
  String get dateSearchPickerLast7Days => '近7天';

  @override
  String get dateSearchPickerLast30Days => '近30天';

  @override
  String get messageForwardToP2p => '转发到个人';

  @override
  String get messageForwardToTeam => '转发到群组';

  @override
  String get messageForwardTo => '发送给';

  @override
  String get messageCancel => '取消';

  @override
  String messageForwardMessageTips(String user) {
    return '[转发]$user的会话记录';
  }

  @override
  String get messageReadStatus => '消息阅读状态';

  @override
  String get messageReadLoading => '加载中...';

  @override
  String get messageReadLoadFailed => '加载失败';

  @override
  String get messageReadDetailBack => '返回';

  @override
  String messageReadWithNumber(String num) {
    return '已读($num)';
  }

  @override
  String messageUnreadWithNumber(String num) {
    return '未读($num)';
  }

  @override
  String get messageAllRead => '全部成员已读';

  @override
  String get messageAllUnread => '全部成员未读';

  @override
  String get chatIsTyping => '正在输入中...';

  @override
  String get chatMessageAitContactTitle => '选择提醒';

  @override
  String get chatAitMemberEmpty => '暂无匹配成员';

  @override
  String get chatTeamAitAll => '所有人';

  @override
  String chatMessageFileSizeOverLimit(String size) {
    return '当前文件大小超出${size}M发送限制，请重新选择';
  }

  @override
  String get chatTeamPermissionInviteAll => '所有人';

  @override
  String get chatTeamPermissionInviteOnlyOwner => '仅群主';

  @override
  String get chatTeamPermissionUpdateAll => '所有人';

  @override
  String get chatTeamPermissionUpdateOnlyOwner => '仅群主';

  @override
  String get microphoneDeniedTips => '请在设置页面添加麦克风权限';

  @override
  String get locationDeniedTips => '请在设置页面添加定位权限';

  @override
  String get chatSpeakTooShort => '说话时间太短';

  @override
  String get chatTeamBeRemovedTitle => '提醒';

  @override
  String get chatTeamBeRemovedContent => '该群组已被解散';

  @override
  String get chatMessageSendFailedByBlackList => '对方已将您拉黑，消息发送失败';

  @override
  String get chatHaveNoPinMessage => '暂无置顶消息';

  @override
  String get chatPinnedMessageTitle => '置顶消息';

  @override
  String get chatMessageMergeForward => '合并转发';

  @override
  String get chatMessageItemsForward => '逐条转发';

  @override
  String chatMessageMergedTitle(String user) {
    return '$user的消息';
  }

  @override
  String get chatMessageChatHistory => '聊天记录';

  @override
  String get chatMessagePostScript => '留言';

  @override
  String get chatMessageMergeMessageError => '系统异常，转发失败';

  @override
  String get chatMessageInputTitle => '请输入标题';

  @override
  String get chatMessageNotSupportEmptyMessage => '不支持发送空消息';

  @override
  String chatSpeakIntervalCountdown(int seconds) {
    return '$seconds秒后可以继续发言';
  }

  @override
  String chatMessageMergedForwardLimitOut(String number) {
    return '合并转发限制$number条消息';
  }

  @override
  String chatMessageForwardOneByOneLimitOut(String number) {
    return '逐条转发限制$number条消息';
  }

  @override
  String messageForwardMessageOneByOneTips(String user) {
    return '[逐条转发]$user的会话记录';
  }

  @override
  String messageForwardMessageMergedTips(String user) {
    return '[合并转发]$user的会话记录';
  }

  @override
  String get chatMessageHaveMessageCantForward => '存在不可转发的消息体';

  @override
  String get chatMessageInfoError => '信息获取失败';

  @override
  String get chatMessageMergeDepthOut => '存在超出合并限制的消息，无法合并转发，是否去除后发送?';

  @override
  String get chatMessageExitMessageCannotForward => '存在不可转发的消息体';

  @override
  String get chatTeamPermissionInviteOnlyOwnerAndManagers => '群主和管理员';

  @override
  String get chatTeamPermissionUpdateOnlyOwnerAndManagers => '群主和管理员';

  @override
  String get chatTeamHaveBeenKick => '您已被移除群组';

  @override
  String get chatMessageHaveCannotForwardMessages => '存在不可转发的消息体，是否去除后发送？';

  @override
  String get teamMsgAitAllPrivilegeIsAll => '@所有人权限更新为所有人';

  @override
  String get teamMsgAitAllPrivilegeIsOwner => '@所有人权限更新为群主和管理员';

  @override
  String get chatMessagePinLimitTips => '已超出pin数量上限';

  @override
  String get chatMessageRemovedTip => '该消息已撤回或删除';

  @override
  String get chatAiSearchError => '模型请求异常';

  @override
  String get chatAiMessageTypeUnsupport => '暂不支持该格式';

  @override
  String get chatAiErrorUserNotExist => '用户不存在';

  @override
  String get chatAiErrorFailedRequestToTheLlm => '请求大语言模型失败';

  @override
  String get chatAiErrorAiMessagesFunctionDisabled => 'AI消息功能未开通';

  @override
  String get chatAiErrorUserBanned => '用户被禁用';

  @override
  String get chatAiErrorUserChatBanned => '用户被禁言';

  @override
  String get chatAiErrorMessageHitAntispam => '消息命中反垃圾';

  @override
  String get chatAiErrorNotAnAiAccount => '不是数字人账号';

  @override
  String get chatAiErrorTeamMemberNotExist => '群成员不存在';

  @override
  String get chatAiErrorTeamNormalMemberChatBanned => '群普通成员禁言';

  @override
  String get chatAiErrorTeamMemberChatBanned => '群成员被禁言';

  @override
  String get chatAiErrorCannotBlocklistAnAiAccount => '不允许对数字人进行黑名单操作';

  @override
  String get chatAiErrorRateLimitExceeded => '频率超限';

  @override
  String get chatAiErrorParameter => '参数错误';

  @override
  String get chatUserOnline => '[在线]';

  @override
  String get chatUserOffline => '[从未上线]';

  @override
  String chatUserLastOnline(String time) {
    return '最后在线: $time';
  }

  @override
  String get chatAnnouncementTitle => '群公告';

  @override
  String get chatAnnouncementIKnow => '我知道了';

  @override
  String get chatSystemSecuritySettings => '安全设置';

  @override
  String get chatSystemOnlineDevices => '在线设备';

  @override
  String get forwardSelect => '选择';

  @override
  String get multiSelect => '多选';

  @override
  String get forwardSearch => '搜索';

  @override
  String get forwardRecentForward => '最近转发';

  @override
  String get forwardRecentConversation => '最近会话';

  @override
  String get forwardMyFriends => '我的好友';

  @override
  String get forwardTeam => '我的群组';

  @override
  String get forwardConversationEmpty => '暂无会话';

  @override
  String get forwardContactEmpty => '暂无好友';

  @override
  String get forwardTeamEmpty => '暂无群组';

  @override
  String get forwardSelectedTitle => '已选';

  @override
  String get messageSure => '确定';

  @override
  String get chatNewMessagesBelow => '以下为新消息';

  @override
  String get chatMessageCallError => '呼叫出错';

  @override
  String get chatMessageCopyNumber => '复制号码';

  @override
  String get chatMessageCall => '呼叫';

  @override
  String messagePhoneCallTips(String number) {
    return '$number可能是一个电话号码，你可以';
  }

  @override
  String searchResultEmpty(String keyword) {
    return '未搜索到$keyword相关结果';
  }

  @override
  String get chatSearchNoMembers => '暂无成员';

  @override
  String get chatSearchRoleOwner => '群主';

  @override
  String get chatSearchRoleManager => '管理员';

  @override
  String chatLastLoginInfo(String location) {
    return '最后登录IP:$location';
  }

  @override
  String get chatAvatarAt => '@他/她';

  @override
  String get chatMessageNameCard => '名片';

  @override
  String maxSelectConversationLimit(String number) {
    return '最多只能选择$number个会话';
  }

  @override
  String get webConnectError => '页面加载失败';

  @override
  String get chatMessageCallFile => '音视频通话';

  @override
  String get chatMessageVideoCallAction => '视频通话';

  @override
  String get chatMessageAudioCallAction => '语音通话';

  @override
  String get chatMessageBriefVideoCall => '[视频通话]';

  @override
  String get chatMessageBriefAudioCall => '[语音通话]';

  @override
  String get chatMessageAudioCallText => '[语音通话]';

  @override
  String get chatMessageVideoCallText => '[视频通话]';

  @override
  String get chatMessageCallCancel => '已取消';

  @override
  String get chatMessageCallRefused => '已拒绝';

  @override
  String get chatMessageCallTimeout => '未接听';

  @override
  String get chatMessageCallBusy => '忙线未接听';

  @override
  String get chatMessageCallCompleted => '通话时长';

  @override
  String get chatVoiceFromSpeaker => '扬声器';

  @override
  String get chatVoiceFromEarSpeaker => '听筒播放';

  @override
  String get chatVoiceFromSpeakerTips => '扬声器播放';

  @override
  String get chatVoiceFromEarSpeakerTips => '切换听筒播放模式，请贴近手机聆听';

  @override
  String get chatBeenBlockByOthers => '您已被对方拉黑';

  @override
  String get chatPermissionDeniedTitle => '权限被拒绝';

  @override
  String get chatPermissionGoSetting => '前往设置';

  @override
  String get chatPermissionSystemCheck => '权限获取失败，请前往系统设置页面设置';

  @override
  String get permissionCameraTitle => '相机权限使用说明';

  @override
  String get permissionCameraContent => '用户拍照，视频录制， 视频通话等场景';

  @override
  String get permissionStorageTitle => '存储权限使用说明';

  @override
  String get permissionStorageContent => '用户发送文件、图片、视频等场景';

  @override
  String get permissionAudioTitle => '麦克风权限使用说明';

  @override
  String get permissionAudioContent => '用户录制， 音频通话等场景';

  @override
  String get chatMessageDesktopHint => '按\"Enter\"发送，\"Shift + Enter\"换行。';

  @override
  String get chatMessageSendAction => '发送';

  @override
  String get groupQuickSearch => '快速搜索聊天内容';

  @override
  String get stickerMessageType => '[贴纸表情]';

  @override
  String get nameCardMessageType => '[名片]';

  @override
  String get bottomInputTooltipSticker => '表情';

  @override
  String get bottomInputTooltipImage => '图片';

  @override
  String get bottomInputTooltipAudio => '音频';

  @override
  String get bottomInputTooltipVideo => '视频';

  @override
  String get bottomInputTooltipNamecard => '名片';

  @override
  String get bottomInputAttachmentAlbum => '相册';

  @override
  String get chatTextOnlyModeToast => '当前仅可发送文本消息';

  @override
  String get chatQuickReplyMultiSendTip => '多条快捷回复请双击发送';

  @override
  String get chatQuickReplyImageAutofillUnsupported => '图片类快捷回复暂不支持自动填充';

  @override
  String get chatQuickReplyImageInvalidPath => '图片路径无效，发送失败';

  @override
  String get chatQuickReplyImageMissing => '图片不存在或已删除，发送失败';

  @override
  String get chatQuickReplyImageSendFailed => '图片发送失败，请稍后重试';

  @override
  String get chatAitSectionOwnerAndManagers => '群主和管理员';

  @override
  String get chatAitSectionMembers => '群成员';

  @override
  String chatUserCardId(String id) {
    return 'ID: $id';
  }

  @override
  String get chatRoleOwner => '群主';

  @override
  String get chatRoleManager => '管理员';

  @override
  String get chatPronounSelf => '您';

  @override
  String get chatUnknownUserDisplayName => '未知用户';

  @override
  String get quickReplyImageNotFound => '图片不存在';

  @override
  String get quickReplyImageLoading => '加载中...';

  @override
  String get quickReplyImageLoadFailed => '图片加载失败';

  @override
  String get quickReplyImageInvalid => '[无效图片]';

  @override
  String get quickReplyImagePathInvalid => '图片路径无效';

  @override
  String get quickReplyTitleRequired => '请输入标题';

  @override
  String get quickReplyContentRequired => '请至少添加一条内容';

  @override
  String get quickReplyAddTitle => '添加快捷回复';

  @override
  String get quickReplyEditTitle => '编辑快捷回复';

  @override
  String get quickReplyDeleteTitle => '删除快捷回复';

  @override
  String quickReplyDeleteConfirm(String title) {
    return '确定要删除 \"$title\" 吗？';
  }

  @override
  String get quickReplyClose => '关闭';

  @override
  String get quickReplyTitleLabel => '标题';

  @override
  String get quickReplyTitleHint => '请输入快捷回复标题';

  @override
  String get quickReplyContentLabel => '内容';

  @override
  String get quickReplyAddText => '新增文本';

  @override
  String get quickReplyAddImage => '新增图片';

  @override
  String quickReplyItemCount(int count) {
    return '共 $count 条';
  }

  @override
  String get quickReplyContentHint => '请输入快捷回复内容';

  @override
  String get quickReplyCancel => '取消';

  @override
  String get quickReplySave => '保存';

  @override
  String get quickReplyReplaceImage => '替换图片';

  @override
  String get quickReplyNoData => '暂无快捷回复';

  @override
  String get quickReplyClearTitle => '确认清空';

  @override
  String get quickReplyClearConfirm => '确认要清空所有快捷回复吗？';

  @override
  String get quickReplyClearSuccess => '已清空';

  @override
  String get quickReplyImportFailedEmpty => '导入失败，文件为空';

  @override
  String get quickReplyImportFinishedEmpty => '导入完成：无有效数据';

  @override
  String quickReplyImportFinishedCount(int count) {
    return '导入完成：共 $count 条';
  }

  @override
  String quickReplyImportFailedMessage(String error) {
    return '导入失败：$error';
  }

  @override
  String get quickReplyExportNoData => '暂无可导出的数据';

  @override
  String get quickReplyExportDialogTitle => '选择保存位置';

  @override
  String get quickReplyExportFileName => '快捷回复.txt';

  @override
  String get quickReplyExportSuccess => '导出成功';

  @override
  String quickReplyExportFailedMessage(String error) {
    return '导出失败：$error';
  }

  @override
  String get quickReplyTemplateFileName => '快捷回复模板.txt';

  @override
  String get quickReplyTemplateExported => '模板已导出';

  @override
  String get quickReplyManageTitle => '快捷回复';

  @override
  String get quickReplyManageIntro =>
      '预先设置一些常见问题的回复用语，帮助客服人员提高服务效率\n对话界面双击快速发送，单击编辑框编辑发送\n支持批量导入：使用 | 分割标题与内容(标题|内容)，每项使用 ---- 分割；如需多条内容，请在同一项中用 (++) 分割各条内容。';

  @override
  String get quickReplyManageSaveTemplate => '保存模板';

  @override
  String get quickReplyManageAdd => '+添加快捷回复';

  @override
  String get quickReplyManageImport => '↑批量导入快捷回复';

  @override
  String get quickReplyManageExport => '↓批量导出快捷回复';

  @override
  String get quickReplyManageClear => '-全部清空';

  @override
  String get quickReplyPreviewNoContent => '暂无内容';

  @override
  String quickReplyTemplateSampleTitle(int index) {
    return '标题$index';
  }

  @override
  String quickReplyTemplateSampleContent(int index) {
    return '内容$index';
  }

  @override
  String quickReplyTemplateSampleContentLine2(int index) {
    return '内容$index第二行';
  }

  @override
  String get newMessagePush => '你收到一条新消息';

  @override
  String get chatUserNotInTeam => '该成员已不在群内！';

  @override
  String get teamGetMemberInfoError => '获取群成员信息失败，请稍候再试！';

  @override
  String chatTeamMemberCount(int count) {
    return '$count 位成员';
  }

  @override
  String pendingNewMessageCountTips(int count) {
    return '$count条未读消息';
  }

  @override
  String get notFriendLocalTips => '你还不是他(她)的好友，请重新申请添加对方，对方通过后，才能聊天。';

  @override
  String get translateFailed => '翻译失败';

  @override
  String get selectAll => '全选';

  @override
  String get teamMessageHistory => '历史聊天记录';

  @override
  String chatMessageRevokeOtherTip(String message) {
    return '您撤回了对方的$message';
  }

  @override
  String chatMessageDeleteOtherTip(String message) {
    return '您删除了对方的$message';
  }

  @override
  String chatMessageDeleteSelfTip(String message) {
    return '您删除了自己的$message';
  }

  @override
  String get bottomInputTooltipMessageTime => '消息时间';

  @override
  String get bottomInputTooltipRedPacket => '红包';

  @override
  String get bottomInputTooltipTransfer => '转账';

  @override
  String get bottomInputToggleAccountType => '账号类型';

  @override
  String get bottomInputToggleDeviceInfo => '设备信息';

  @override
  String get chatDeviceInfoCopied => '设备信息已复制';

  @override
  String get chatAccountTypeInternal => '内部号';

  @override
  String get chatAccountTypeNormal => '普通号';

  @override
  String get chatUserLevelNormal => '普通星';

  @override
  String get chatUserLevelAdvanced => '高级星';

  @override
  String get chatUserLevelCore => '核心星';

  @override
  String get moneyActionSendRedPacket => '红包';

  @override
  String get moneyActionTransfer => '转账';

  @override
  String get moneyTeamOwnerOnly => '仅群主可发送红包和转账';

  @override
  String get luckyBagAction => '福袋';

  @override
  String get luckyBagSendTitle => '发送福袋';

  @override
  String get luckyBagSendAction => '发送福袋';

  @override
  String get luckyBagPrizeName => '福袋奖品名称';

  @override
  String get luckyBagPrizeNameHint => '请输入奖品名称';

  @override
  String get luckyBagPrizeLabel => '奖品';

  @override
  String get luckyBagWinnerSlotsLabel => '中奖名额';

  @override
  String get luckyBagEnterPrizeName => '请输入奖品名称';

  @override
  String get luckyBagWinnerCount => '中奖人数';

  @override
  String get luckyBagNumRangeHint => '人数范围 1-200';

  @override
  String get luckyBagJoinCondition => '参与条件';

  @override
  String get luckyBagJoinMethod => '参与方式';

  @override
  String luckyBagNumberLabel(String id) {
    return '福袋编号: $id';
  }

  @override
  String get luckyBagCountdownLabel => '倒计时';

  @override
  String luckyBagDetailCountdown(String mm, String ss) {
    return '倒计时 $mm:$ss';
  }

  @override
  String luckyBagJoinCodeDisplay(String code) {
    return '参与口令 $code';
  }

  @override
  String get luckyBagDurationMinutes => '开奖时长';

  @override
  String get luckyBagDurationRangeHint => '时长范围 1-99 分钟';

  @override
  String get luckyBagMinuteUnit => '分钟';

  @override
  String get luckyBagConditionNone => '无门槛';

  @override
  String get luckyBagConditionFollow => '关注群主';

  @override
  String get luckyBagConditionComment => '发送评论';

  @override
  String get luckyBagMethodTap => '点击参与';

  @override
  String get luckyBagMethodComment => '评论口令';

  @override
  String get luckyBagSelectOption => '请选择';

  @override
  String get luckyBagOwnerOnly => '仅群主可发送福袋';

  @override
  String get luckyBagJoinAction => '参与福袋';

  @override
  String get luckyBagGoJoin => '参与福袋';

  @override
  String get luckyBagResultTitle => '福袋开奖结果';

  @override
  String get luckyBagResultWinners => '中奖用户';

  @override
  String get luckyBagResultEmpty => '本次无人中奖';

  @override
  String get luckyBagKnow => '知道了';

  @override
  String get luckyBagJoined => '已参与';

  @override
  String get luckyBagWinTitle => '恭喜你！';

  @override
  String get luckyBagWinSubtitle => '请留意后续奖品发放';

  @override
  String get luckyBagViewWinnersList => '查看中奖名单 >';

  @override
  String get luckyBagContactClaimPrize => '请联系客服领奖！';

  @override
  String get luckyBagLoseTitle => '没抽中福袋';

  @override
  String get luckyBagLoseSubtitle => '送你一个好运气～';

  @override
  String get luckyBagWinnersListTitle => '中奖名单';

  @override
  String luckyBagWinnersCount(int count) {
    return '共$count人';
  }

  @override
  String get luckyBagWinnerObtained => '获得';

  @override
  String get luckyBagDrawing => '开奖中';

  @override
  String get luckyBagInProgress => '进行中';

  @override
  String get luckyBagDrawn => '已开奖';

  @override
  String luckyBagCountdown(String mm, String ss) {
    return '$mm:$ss后开奖';
  }

  @override
  String luckyBagWinnerCountLabel(int count) {
    return '中奖名额 $count';
  }

  @override
  String luckyBagBagCountLabel(int count) {
    return '$count个福袋';
  }

  @override
  String luckyBagSendMessageJoinCode(String code) {
    return '发送消息: $code';
  }

  @override
  String get luckyBagConditionMet => '已达成';

  @override
  String get luckyBagConditionNotMet => '未达成';

  @override
  String get luckyBagConditionUnlimited => '无限制';

  @override
  String get luckyBagJoinFailed => '参与失败';

  @override
  String get luckyBagJoinCode => '参与口令';

  @override
  String get luckyBagJoinCodeHint => '请输入参与口令';

  @override
  String get luckyBagEnterJoinCode => '请输入参与口令';

  @override
  String get luckyBagFixedWinners => '内定中奖人';

  @override
  String luckyBagFixedWinnersHint(int count) {
    return '最多$count人';
  }

  @override
  String get luckyBagFixedWinnersSelect => '选择群成员';

  @override
  String get luckyBagFixedWinnersOverLimit => '内定人数不能超过中奖人数';

  @override
  String get moneySendRedPacketTitle => '发红包';

  @override
  String get moneySendTransferTitle => '转账';

  @override
  String get moneyGreetingDefault => '恭喜发财，大吉大利';

  @override
  String get moneyModeLuck => '拼手气红包';

  @override
  String get moneyModeNormal => '普通红包';

  @override
  String get moneyModeExclusive => '专属红包';

  @override
  String get moneyExclusiveTo => '发给谁';

  @override
  String get moneyRedPacketCount => '红包个数';

  @override
  String get moneySingleAmount => '单个金额';

  @override
  String get moneyTotalAmount => '总金额';

  @override
  String get moneyAmount => '金额';

  @override
  String get moneyGreeting => '祝福语';

  @override
  String get moneyFillCount => '填写红包个数';

  @override
  String get moneyCountUnit => '个';

  @override
  String moneyGroupMemberCount(int count) {
    return '本群共$count人';
  }

  @override
  String get moneyRedPacketClaimVisibleHint => '红包被领取后，领取金额对群成员可见';

  @override
  String get moneyRedPacketPayHint => '可直接使用零钱发红包';

  @override
  String get moneyLoadingMembers => '加载中...';

  @override
  String get moneySelectMember => '请选择';

  @override
  String get moneySelectExclusive => '请选择发给谁';

  @override
  String get moneyEnterAmount => '请输入红包金额';

  @override
  String get moneyEnterCount => '请输入红包个数';

  @override
  String get moneyNoMembers => '暂无可选群成员';

  @override
  String moneyRedPacketNormalHint(int count, String amount) {
    return '共 $count 个红包，合计 ¥$amount';
  }

  @override
  String get moneyRedPacketLuckHint => '拼手气红包，总金额将随机分配';

  @override
  String get moneyRedPacketExclusiveHint => '仅指定成员可领取';

  @override
  String get moneyRedPacketSubmit => '塞钱进红包';

  @override
  String get moneyRedPacketSingleAmountMax => '单个红包金额不可超过200元';

  @override
  String get moneyRedPacketCountExceedsGroup => '红包个数不可超过当前群聊人数';

  @override
  String get moneyRedPacketCountExceedsMax => '红包个数不可超过200个';

  @override
  String get moneyRedPacketRefundHint => '未领取的红包，将于24小时后发起退款';

  @override
  String get moneyRedPacketExpiredRefundHint => '未领取的红包过期后会发起退款';

  @override
  String moneyRedPacketExpiredSummary(
      int claimed, int total, String claimedAmount, String totalAmount) {
    return '该红包已过期，已领取$claimed/$total个，共$claimedAmount/$totalAmount元';
  }

  @override
  String moneyRedPacketExpiredSummaryCountOnly(int claimed, int total) {
    return '该红包已过期，已领取$claimed/$total个';
  }

  @override
  String moneyTransferTo(String name) {
    return '转账给 $name';
  }

  @override
  String get moneyTransferAddRemark => '添加转账说明';

  @override
  String get moneyRemarkHint => '收付款双方可见，最多 60 个字。';

  @override
  String get moneyTransferRemarkTitle => '转账说明';

  @override
  String get moneyTransferAmountLabel => '转账金额';

  @override
  String moneyTransferIdLabel(String id) {
    return 'ID: $id';
  }

  @override
  String moneyTransferPayTo(String name) {
    return '向$name转账';
  }

  @override
  String get moneyPay => '支付';

  @override
  String get moneyPaymentSuccess => '支付成功';

  @override
  String moneyTransferWaitNameConfirm(String name) {
    return '待$name确认收款';
  }

  @override
  String get moneyEnterTransferAmount => '请输入转账金额';

  @override
  String get moneyPaying => '正在支付...';

  @override
  String get moneyBrandRedPacket => '红包';

  @override
  String get moneyBrandTransfer => '转账';

  @override
  String get moneyBubbleTransfer => '转账';

  @override
  String get moneyBubbleExpired => '已过期';

  @override
  String get moneyBubbleAllClaimed => '已被领完';

  @override
  String get moneyBubbleClaimed => '已领取';

  @override
  String get moneyBubbleWasClaimed => '已被领取';

  @override
  String get moneyBubbleRefunded => '已退还';

  @override
  String get moneyBubbleWasRefunded => '已被退还';

  @override
  String get moneyBubbleReceived => '已收款';

  @override
  String get moneyBubblePeerReceived => '已被接收';

  @override
  String get moneyBubbleWaitPeer => '你发起了一笔转账';

  @override
  String get moneyBubbleWaitYou => '请收款';

  @override
  String get moneyBubbleNoNeedReceive => '你无需收款';

  @override
  String get moneyBubbleNoNeedClaim => '你无需领取';

  @override
  String moneyTipsYouClaimed(String name) {
    return '🧧 你领取了$name的红包';
  }

  @override
  String get moneyTipsYouClaimedOwn => '🧧 你领取了自己的红包';

  @override
  String moneyTipsClaimedYours(String name) {
    return '🧧 $name领取了你的红包';
  }

  @override
  String moneyBubbleExclusiveFor(String name) {
    return '给$name的红包';
  }

  @override
  String moneyBubbleGroupTransferTo(String name) {
    return '向$name转账';
  }

  @override
  String moneyBubbleGroupTransferToAmount(String name, String amount) {
    return '向$name转账¥$amount';
  }

  @override
  String moneyBubbleGroupTransferFrom(String name) {
    return '来自$name的转账';
  }

  @override
  String moneyBubbleGroupTransferFromAmount(String name, String amount) {
    return '来自$name的¥$amount';
  }

  @override
  String get moneyToastExpired => '该红包已过期';

  @override
  String get moneyToastEmpty => '手慢了，红包派完了';

  @override
  String get moneyRedPacketDetailTitle => '红包详情';

  @override
  String moneyRedPacketFrom(String name) {
    return '$name发出的红包';
  }

  @override
  String get moneySavedToBalance => '已存入零钱，可用于发红包 >';

  @override
  String moneyClaimProgress(
      int claimed, int total, String claimedAmount, String totalAmount) {
    return '已领取$claimed/$total个，共$claimedAmount/$totalAmount元';
  }

  @override
  String moneyClaimProgressCountOnly(int claimed, int total) {
    return '已领取$claimed/$total个';
  }

  @override
  String get moneyNoClaimYet => '还没有人领取';

  @override
  String get moneyBestLuck => '👑手气最佳';

  @override
  String get moneyOpenDetail => '查看领取详情 >';

  @override
  String get moneyViewClaimDetail => '查看领取详情';

  @override
  String moneyRedPacketExpiredOnDate(String date) {
    return '该红包已于$date过期';
  }

  @override
  String get moneyRedPacketExpiredOver24Hours => '该红包已超过24小时，无法领取。';

  @override
  String get moneyClaimedLabel => '已领取';

  @override
  String get moneyTransferRejectTitle => '退还转账';

  @override
  String get moneyTransferRejectConfirm => '确认退还这笔转账？';

  @override
  String get moneyTransferSelfInit => '你发起了一笔转账';

  @override
  String get moneyTransferReceived => '你已收款，资金已存入零钱';

  @override
  String get moneyTransferRejected => '你已退还，资金将退回对方';

  @override
  String get moneyTransferWaitPeer => '待对方收款';

  @override
  String moneyTransferGroupObserverInit(String sender, String receiver) {
    return '$sender向$receiver发起的转账';
  }

  @override
  String get moneyTransferWaitYou => '待你收款';

  @override
  String get moneyTransferPeerReceived => '对方已收款';

  @override
  String get moneyTransferPeerRefunded => '对方已退还';

  @override
  String moneyTransferNameReceived(String name) {
    return '$name已收款';
  }

  @override
  String moneyTransferNameRefunded(String name) {
    return '$name已退还';
  }

  @override
  String get moneyConfirmReceive => '确认收款';

  @override
  String get moneyReceive => '收款';

  @override
  String get moneyRefund => '退还';

  @override
  String get moneyDone => '完成';

  @override
  String get moneyTransferExpireHint => '1天内未确认，将退还给对方';

  @override
  String get moneyTransferExpireHintSender => '1天内对方未收款，将退还给你。';

  @override
  String get moneyTransferExpireHintReceiver => '1天内未确认，将退还给对方。';

  @override
  String get moneyRemindPeerReceive => '提醒对方收款';

  @override
  String get moneyRemindDialogTitle => '提醒对方收款';

  @override
  String get moneyTransferRemindMessage => '你有一笔待接收的转账';

  @override
  String get moneyRemindDialogDesc => '你将在聊天里发送一条消息，对方将收到一次收款提醒（不可撤回）。';

  @override
  String get moneyRemindSend => '发送提醒';

  @override
  String get moneyTransferTime => '转账时间';

  @override
  String get moneyTransferStatusLabel => '转账状态';

  @override
  String get moneyTransferStatusWaitPeer => '待对方收款';

  @override
  String get moneyTransferStatusPeerReceived => '收款方已收款';

  @override
  String get moneyTransferStatusPeerExpiredRefunded => '收款方过期未收款，已退还';

  @override
  String get moneyTransferStatusPeerRefunded => '收款方已退还';

  @override
  String get moneyReceiveTime => '收款时间';

  @override
  String get moneyRefundTime => '退款时间';

  @override
  String moneyTransferExpiredRefunded(String name) {
    return '$name过期未收款，已退还';
  }

  @override
  String get moneyTransferSelfExpiredRefunded => '你过期未收款，已退还';

  @override
  String get moneyRefundedToBalance => '已退款到零钱';

  @override
  String get moneyBillDetail => '账单详情';

  @override
  String get moneyBalanceLabel => '零钱';

  @override
  String get moneyTransferSavedToBalanceBefore => '资金已存入';

  @override
  String get moneyPaymentMethod => '付款方式';

  @override
  String get moneyPaymentMethodChange => '更改';

  @override
  String moneyOnlyExclusive(String name) {
    return '仅$name可领取';
  }

  @override
  String get moneyExclusivePacket => '专属红包';

  @override
  String moneyBriefRedPacket(String greeting) {
    return '[红包] $greeting';
  }

  @override
  String moneyBriefTransfer(String title) {
    return '[转账] $title';
  }

  @override
  String get moneyBriefTransferDone => '[转账] 已处理';

  @override
  String get moneyConversationRedPacket => '[红包]';

  @override
  String get moneyConversationTransfer => '[转账]';

  @override
  String get moneyConversationPendingTransfer => '请收款';

  @override
  String moneyRedPacketOf(String name) {
    return '$name的红包';
  }

  @override
  String moneyClaimFinished(int count, String amount) {
    return '$count个红包共$amount元';
  }

  @override
  String moneyClaimFinishedCountOnly(int count) {
    return '$count个红包';
  }

  @override
  String moneyClaimFinishedWithDuration(
      int count, String amount, String duration) {
    return '$count个红包共$amount元，$duration被抢光';
  }

  @override
  String moneyClaimFinishedWithDurationCountOnly(int count, String duration) {
    return '$count个红包，$duration被抢光';
  }

  @override
  String moneyGrabDurationSeconds(int seconds) {
    return '$seconds秒';
  }

  @override
  String moneyGrabDurationMinutes(int minutes) {
    return '$minutes分钟';
  }

  @override
  String moneyGrabDurationMinutesSeconds(int minutes, int seconds) {
    return '$minutes分$seconds秒';
  }

  @override
  String moneyGrabDurationHoursMinutes(int hours, int minutes) {
    return '$hours小时$minutes分';
  }

  @override
  String get moneyCurrencyYuan => '元';

  @override
  String moneyAmountWithUnit(String amount) {
    return '$amount元';
  }

  @override
  String get chatImageConvertFailed => '图片转换错误';

  @override
  String get chatImageSendFailed => '图片发送错误';
}
