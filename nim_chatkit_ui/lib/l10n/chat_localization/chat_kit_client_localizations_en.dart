// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'chat_kit_client_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class ChatKitClientLocalizationsEn extends ChatKitClientLocalizations {
  ChatKitClientLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String chatMessageSendHint(String userName) {
    return 'Send to $userName';
  }

  @override
  String get chatPressedToSpeak => 'Pressed to speak';

  @override
  String get chatMessageVoiceIn =>
      'Release to send, hold and swipe to an empty area to cancel';

  @override
  String get chatMessagePickPhoto => 'Pick photo';

  @override
  String get chatMessagePickVideo => 'Pick video';

  @override
  String get chatMessageMoreShoot => 'Shooting';

  @override
  String get chatMessageTakePhoto => 'Take photo';

  @override
  String get chatMessageTakeVideo => 'Take video';

  @override
  String get chatMessageNonsupport => 'Nonsupport message Type';

  @override
  String get chatMessageMoreFile => 'File';

  @override
  String get chatMessageMoreTranslate => 'Translate';

  @override
  String get chatTranslateTo => 'Translate to';

  @override
  String get chatTranslateSure => 'Translation';

  @override
  String get chatTranslating => 'Translating...';

  @override
  String get chatTranslateUse => 'Translate to';

  @override
  String get chatTranslateLanguageTitle => 'Use↓';

  @override
  String get chatTranslateChangeLanguage => 'Change Translation Language';

  @override
  String get chatMessageCancelTranslate => 'Cancel Translation';

  @override
  String get chatMessageVoiceToText => 'Voice To Text';

  @override
  String get chatMessageCancelVoiceToText => 'Cancel Voice To Text';

  @override
  String get chatMessageMoreLocation => 'Location';

  @override
  String get chatMessageAMapNotFound => 'ALi Map not found';

  @override
  String get chatMessageTencentMapNotFound => 'Tencent Map not found';

  @override
  String get chatMessageAMap => 'ALi Map';

  @override
  String get chatMessageTencentMap => 'Tencent Map';

  @override
  String get chatMessageUnknownType => 'Unknown Type';

  @override
  String get chatMessageImageSave => 'Image saved successfully';

  @override
  String get chatMessageImageSaveFail => 'Failed to save image';

  @override
  String get chatMessageVideoSave => 'Video saved successfully';

  @override
  String get chatMessageVideoSaveFail => 'Failed to save video';

  @override
  String get chatMessageActionCopy => 'copy';

  @override
  String get chatMessageActionCopyData => 'Copy data';

  @override
  String get chatMessageActionCopyText => 'Copy text';

  @override
  String get chatMessageActionCopyMoneyAnalysis => 'Copy analysis data';

  @override
  String get chatMessageCopyMoneyAnalysisSuccess => 'Data copied';

  @override
  String get chatMessageActionSave => 'save';

  @override
  String get chatMessageActionReply => 'reply';

  @override
  String get chatMessageActionEdit => 'edit';

  @override
  String get chatMessageActionForward => 'forward';

  @override
  String get chatMessageActionPin => 'pin';

  @override
  String get chatMessageActionUnPin => 'unPin';

  @override
  String get chatMessageActionMultiSelect => 'multiSelect';

  @override
  String get chatMessageActionCollect => 'collect';

  @override
  String get chatSearchLocateMessage => 'Navigate to the chat';

  @override
  String get chatMessageActionDelete => 'delete';

  @override
  String get chatMessageActionRevoke => 'revoke';

  @override
  String chatMessagePopSeen(String count) {
    return '$count Seen';
  }

  @override
  String chatMessagePopUnseen(String count) {
    return '$count Unseen';
  }

  @override
  String get chatMessageAckAllUnread => 'All members unread';

  @override
  String get chatMessageAckAllRead => 'All members read';

  @override
  String chatMessageAckReadCount(int count) {
    return '$count members read';
  }

  @override
  String get chatMessageCopySuccess => 'Copy Success';

  @override
  String get chatMessageCollectSuccess => 'Collect Success';

  @override
  String get chatMessageDeleteConfirm => 'Delete this message?';

  @override
  String get chatMessageRevokeConfirm => 'Revoke this message?';

  @override
  String get chatMessageHaveBeenRevokedOrDelete =>
      'this message have been revoked or deleted';

  @override
  String chatMessageRevokedOperatorTip(
      String revoker, String target, String message) {
    return '$revoker recalled $target\'s $message';
  }

  @override
  String chatMessageRevokeSelfTip(String message) {
    return 'You recalled $message';
  }

  @override
  String chatMessageRevokeUserTip(String revoker, String message) {
    return '$revoker recalled $message';
  }

  @override
  String get chatMessageRevokedContentText => 'a text message';

  @override
  String get chatMessageRevokedContentImage => 'an image';

  @override
  String get chatMessageRevokedContentAudio => 'a voice message';

  @override
  String get chatMessageRevokedContentVideo => 'a video';

  @override
  String get chatMessageRevokedContentFile => 'a file';

  @override
  String get chatMessageRevokedContentLocation => 'a location';

  @override
  String get chatMessageRevokedContentCall => 'a call';

  @override
  String get chatMessageRevokedContentGeneric => 'a message';

  @override
  String get chatMessageRevokedContentSticker => '一个贴纸表情';

  @override
  String chatMessagePinMessage(String userName) {
    return 'Pined by $userName，visible to both of you';
  }

  @override
  String chatMessagePinMessageForTeam(String userName) {
    return 'Pined by $userName，visible to everyone';
  }

  @override
  String get chatMessageHaveBeenRevoked => 'Message revoked';

  @override
  String get chatMessageReedit => ' Reedit >';

  @override
  String get chatMessageYou => 'You';

  @override
  String chatMessageEditedHint(String displayName, String time) {
    return '$displayName edited at $time';
  }

  @override
  String get chatMessageEditTitle => 'Edit message';

  @override
  String get chatMessageEditOriginalContent =>
      'The original content is shown here before editing';

  @override
  String get chatMessageEditOriginalContentInInput =>
      'The original content is shown below';

  @override
  String get chatMessageRevokeOverTime => 'Over Time,Revoke failed';

  @override
  String get chatMessageRevokeFailed => 'Revoke failed';

  @override
  String chatMessageReplySomeone(String content) {
    return 'Reply $content';
  }

  @override
  String get chatMessageBriefImage => '[Image]';

  @override
  String get chatSendImageTitle => 'Send Image';

  @override
  String get chatImageCaptionHint => 'Add a caption';

  @override
  String get chatMessageBriefAudio => '[Audio]';

  @override
  String get chatMessageBriefVideo => '[Video]';

  @override
  String get chatMessageBriefLocation => '[Location]';

  @override
  String get chatMessageBriefFile => '[File]';

  @override
  String get chatMessageBriefCustom => '[Custom Message]';

  @override
  String get chatMessageBriefChatHistory => '[Chat History]';

  @override
  String get chatSetting => 'Chat setting';

  @override
  String get chatMessageSignal => 'Pinned message';

  @override
  String get chatMessageOpenMessageNotice => 'Open message notice';

  @override
  String get chatMessageSetTop => 'Set session top';

  @override
  String get chatMessageSetPin => 'PIN';

  @override
  String get chatMessageSend => 'Send';

  @override
  String chatAdviceTeamNotifyInvite(String user, String members) {
    return '$user had invited $members to join the team';
  }

  @override
  String chatDiscussTeamNotifyInvite(String user, String members) {
    return '$user invited $members join discuss team';
  }

  @override
  String chatDiscussTeamNotifyRemove(String users) {
    return '$users have been removed from discuss team';
  }

  @override
  String chatAdvancedTeamNotifyRemove(String users, String admin) {
    return '$users have been removed from team by $admin';
  }

  @override
  String chatDiscussTeamNotifyLeave(String users) {
    return '${users}have left discuss team';
  }

  @override
  String chatAdvancedTeamNotifyLeave(String user) {
    return '$user had exited team';
  }

  @override
  String chatTeamNotifyDismiss(String users) {
    return '${users}dismissed team';
  }

  @override
  String chatTeamNotifyManagerPass(String members) {
    return 'Manager accepted $members team apply';
  }

  @override
  String chatTeamNotifyTransOwner(String members, String user) {
    return '$user transfer owner to $members';
  }

  @override
  String chatTeamNotifyAddManager(String member) {
    return '$member set as manager';
  }

  @override
  String chatTeamNotifyRemoveManager(String member) {
    return '${member}remove from managers';
  }

  @override
  String chatTeamNotifyAcceptInvite(String members, String user) {
    return '$user accept $members\'s invite and join';
  }

  @override
  String chatTeamNotifyMute(String user, String admin) {
    return '$user muted by $admin';
  }

  @override
  String chatTeamNotifyUnMute(String user, String admin) {
    return '$user unmuted by $admin';
  }

  @override
  String get chatMessageUnknownNotification => 'Unknown Notification';

  @override
  String chatTeamNotifyUpdateName(String user, String name) {
    return '$user had updated team name:\"$name\"';
  }

  @override
  String chatTeamNotifyUpdateIntroduction(String user) {
    return '$user had updated team introduction';
  }

  @override
  String chatTeamNoticeUpdate(String notice) {
    return 'team announcement update as $notice';
  }

  @override
  String chatTeamVerifyUpdateAsNeedVerify(String name) {
    return '$name enabled group join approval';
  }

  @override
  String chatTeamVerifyUpdateAsNeedNoVerify(String name) {
    return '$name disabled group join approval';
  }

  @override
  String chatTeamInviteUpdateAsNeedVerify(String name) {
    return '$name enabled invitation approval for joining the group';
  }

  @override
  String chatTeamInviteUpdateAsNeedNoVerify(String name) {
    return '$name disabled invitation approval for joining the group';
  }

  @override
  String get chatTeamVerifyUpdateAsDisallowAnyoneJoin =>
      'update as disallow anyone join';

  @override
  String chatTeamNotifyUpdateExtension(String name) {
    return 'team extension update as $name';
  }

  @override
  String chatTeamNotifyUpdateExtensionServer(String name) {
    return 'team extension (server) update as$name';
  }

  @override
  String chatTeamNotifyUpdateTeamAvatar(String user) {
    return '$user had updated team avatar';
  }

  @override
  String chatTeamInvitationPermissionUpdate(String user, String permission) {
    return '$user had updated team invite permission:\"$permission\"';
  }

  @override
  String chatTeamModifyResourcePermissionUpdate(
      String user, String permission) {
    return '$user had updated team resource permission: \"$permission\"';
  }

  @override
  String chatTeamInvitedIdVerifyPermissionUpdate(String permission) {
    return 'team invited verify update as $permission';
  }

  @override
  String chatTeamModifyExtensionPermissionUpdate(String permission) {
    return 'team extension update permission as $permission';
  }

  @override
  String get chatTeamAllMute => 'Mute';

  @override
  String chatTeamCancelAllMute(String name) {
    return 'cancel all mute';
  }

  @override
  String chatTeamFullMute(String name) {
    return 'mute all';
  }

  @override
  String get chatMuteNicknameForbiddenUser =>
      'Your nickname contains sensitive words. Please rename before sending messages.';

  @override
  String get chatMuteNicknameForbiddenTeam =>
      'Group name contains sensitive words. Please ask the owner to rename before sending messages.';

  @override
  String get chatSensitiveContentForbidden =>
      'Message contains sensitive words and could not be sent.';

  @override
  String get chatMuteAllEnabled => 'Group-wide mute is enabled';

  @override
  String get chatMuteYouAreMuted => 'You are muted';

  @override
  String chatTeamUpdate(String key, String value) {
    return 'team $key updated as $value';
  }

  @override
  String get chatAvatarMuteMember => 'Mute member';

  @override
  String get chatAvatarUnmuteMember => 'Unmute member';

  @override
  String get chatAvatarViewHistory => 'View history';

  @override
  String get chatAvatarViewCloudHistory => '查看云端发言记录';

  @override
  String get chatAvatarRemoveMember => 'Remove from group';

  @override
  String get chatAvatarRemoveConfirm => 'Remove this member from the chat?';

  @override
  String get chatAvatarRemoveRecent50Messages =>
      'Also delete this member\'s latest 50 messages';

  @override
  String get chatAvatarDeleteAllMessages =>
      'Delete all messages from this person';

  @override
  String get chatAvatarRevokeAllMessages =>
      'Recall this person\'s last 10 messages';

  @override
  String get chatAvatarDeleteAllMessagesConfirm =>
      'Delete all messages this person sent in this group?';

  @override
  String get chatAvatarRevokeAllMessagesConfirm =>
      'Recall this person\'s last 10 messages in this group?';

  @override
  String get chatAvatarMemberMessagesProcessing => 'Processing messages...';

  @override
  String get chatAvatarMemberMessagesEmpty => 'No messages to process';

  @override
  String get chatAvatarDeleteMessagesSuccess =>
      'Deleted this person\'s messages';

  @override
  String get chatAvatarDeleteMessagesFallback =>
      'Messages that failed to delete were recalled';

  @override
  String get chatAvatarDeleteMessagesRevoked =>
      'Delete failed, recalled instead';

  @override
  String get chatAvatarDeleteMessagesPartial =>
      'Processed some of this person\'s messages';

  @override
  String get chatAvatarDeleteMessagesFailed => 'Failed to delete messages';

  @override
  String get chatAvatarRevokeMessagesSuccess =>
      'Recalled this person\'s messages';

  @override
  String get chatAvatarRevokeMessagesPartial =>
      'Recalled some of this person\'s messages';

  @override
  String get chatAvatarRevokeMessagesFailed => 'Failed to recall messages';

  @override
  String get messageSearchTitle => 'Search History';

  @override
  String get messageSearchHint => 'Search chat content';

  @override
  String get searchTeamMember => '搜索群成员';

  @override
  String get messageSearchEmpty => 'No chat history';

  @override
  String get messageSearchEntryMember => 'Group members';

  @override
  String get messageSearchEntryDate => 'By date';

  @override
  String get messageSearchEntryMedia => 'Images & videos';

  @override
  String get messageSearchEntryUserCard => 'Business cards';

  @override
  String get messageSearchEntrySticker => 'Stickers';

  @override
  String get messageSearchResultMember => 'Find by member';

  @override
  String get messageSearchResultDate => 'Find by date';

  @override
  String get messageSearchResultMedia => 'Find image/video messages';

  @override
  String get messageSearchResultUserCard => 'Find business card messages';

  @override
  String get messageSearchResultSticker => 'Find sticker messages';

  @override
  String get historyImageTitle => 'Images';

  @override
  String get historyNoRelatedMessages => 'No related messages';

  @override
  String get historyNoMoreMessages => 'No more messages';

  @override
  String get historyCustomMessageFallback => '[Custom message]';

  @override
  String get dateSearchPickerTitle => 'Search by date';

  @override
  String get dateSearchPickerDone => 'Done';

  @override
  String get dateSearchPickerToday => 'Today';

  @override
  String get dateSearchPickerLast7Days => 'Last 7 days';

  @override
  String get dateSearchPickerLast30Days => 'Last 30 days';

  @override
  String get messageForwardToP2p => 'Forward to person';

  @override
  String get messageForwardToTeam => 'Forward to team';

  @override
  String get messageForwardTo => 'Send to';

  @override
  String get messageCancel => 'Cancel';

  @override
  String messageForwardMessageTips(String user) {
    return '[Forward]$user message';
  }

  @override
  String get messageReadStatus => 'Message read status';

  @override
  String get messageReadLoading => 'Loading...';

  @override
  String get messageReadLoadFailed => 'Failed to load';

  @override
  String get messageReadDetailBack => 'Back';

  @override
  String messageReadWithNumber(String num) {
    return 'Read ($num)';
  }

  @override
  String messageUnreadWithNumber(String num) {
    return 'Unread ($num)';
  }

  @override
  String get messageAllRead => 'All member have read';

  @override
  String get messageAllUnread => 'All member unread';

  @override
  String get chatIsTyping => 'Is Typing';

  @override
  String get chatMessageAitContactTitle => 'Choose a reminder';

  @override
  String get chatAitMemberEmpty => 'No matching members';

  @override
  String get chatTeamAitAll => 'All';

  @override
  String chatMessageFileSizeOverLimit(String size) {
    return 'Oops! File size limit ${size}M.';
  }

  @override
  String get chatTeamPermissionInviteAll => 'all';

  @override
  String get chatTeamPermissionInviteOnlyOwner => 'owner';

  @override
  String get chatTeamPermissionUpdateAll => 'all';

  @override
  String get chatTeamPermissionUpdateOnlyOwner => 'owner';

  @override
  String get microphoneDeniedTips => 'Please give your phone micro permission';

  @override
  String get locationDeniedTips => 'Please give your location permission';

  @override
  String get chatSpeakTooShort => 'Talk too short';

  @override
  String get chatTeamBeRemovedTitle => 'Tip';

  @override
  String get chatTeamBeRemovedContent => 'This group is disbanded';

  @override
  String get chatMessageSendFailedByBlackList =>
      'Send failed, you are in the blacklist';

  @override
  String get chatHaveNoPinMessage => 'No pinned message';

  @override
  String get chatPinnedMessageTitle => 'Pinned messages';

  @override
  String get chatMessageMergeForward => 'Merge Forward';

  @override
  String get chatMessageItemsForward => 'Items Forward';

  @override
  String chatMessageMergedTitle(String user) {
    return '${user}History Message';
  }

  @override
  String get chatMessageChatHistory => 'Chat History';

  @override
  String get chatMessagePostScript => 'Post Script';

  @override
  String get chatMessageMergeMessageError => 'System Error，Forward Error';

  @override
  String get chatMessageInputTitle => 'Input Title';

  @override
  String get chatMessageNotSupportEmptyMessage => 'Not support empty message';

  @override
  String chatSpeakIntervalCountdown(int seconds) {
    return 'You can send again in ${seconds}s';
  }

  @override
  String chatMessageMergedForwardLimitOut(String number) {
    return 'Merge message limit$number';
  }

  @override
  String chatMessageForwardOneByOneLimitOut(String number) {
    return 'Forward message one by one limit$number';
  }

  @override
  String messageForwardMessageOneByOneTips(String user) {
    return '[Forward One by One]${user}Chat History';
  }

  @override
  String messageForwardMessageMergedTips(String user) {
    return '[Merged Forward]${user}Chat History';
  }

  @override
  String get chatMessageHaveMessageCantForward =>
      'There are messages that cannot be forwarded';

  @override
  String get chatMessageInfoError => 'Message info error';

  @override
  String get chatMessageMergeDepthOut =>
      'The message exceeds the merging limit and cannot be forwarded as is. Should it be sent without merging?';

  @override
  String get chatMessageExitMessageCannotForward =>
      'Exit message cannot be forwarded';

  @override
  String get chatTeamPermissionInviteOnlyOwnerAndManagers =>
      'Owner and managers';

  @override
  String get chatTeamPermissionUpdateOnlyOwnerAndManagers =>
      'Owner and managers';

  @override
  String get chatTeamHaveBeenKick => 'You have been kicked';

  @override
  String get chatMessageHaveCannotForwardMessages =>
      'There are messages that cannot be forwarded';

  @override
  String get teamMsgAitAllPrivilegeIsAll => '@All privilege update to all';

  @override
  String get teamMsgAitAllPrivilegeIsOwner =>
      '@All privilege update to owner and manager';

  @override
  String get chatMessagePinLimitTips => 'Number of pin reaches the limit.';

  @override
  String get chatMessageRemovedTip => 'The message was removed.';

  @override
  String get chatAiSearchError => 'AI error';

  @override
  String get chatAiMessageTypeUnsupport => 'Unsupported format';

  @override
  String get chatAiErrorUserNotExist => 'User does not exist';

  @override
  String get chatAiErrorFailedRequestToTheLlm =>
      'Failed request to the language model';

  @override
  String get chatAiErrorAiMessagesFunctionDisabled =>
      'AI messaging function not enabled';

  @override
  String get chatAiErrorUserBanned => 'User banned';

  @override
  String get chatAiErrorUserChatBanned => 'User chat banned';

  @override
  String get chatAiErrorMessageHitAntispam => 'Message hit anti-spam';

  @override
  String get chatAiErrorNotAnAiAccount => 'Not an AI account';

  @override
  String get chatAiErrorTeamMemberNotExist => 'Team member does not exist';

  @override
  String get chatAiErrorTeamNormalMemberChatBanned =>
      'Team normal member chat banned';

  @override
  String get chatAiErrorTeamMemberChatBanned => 'Team member chat banned';

  @override
  String get chatAiErrorCannotBlocklistAnAiAccount =>
      'Cannot blocklist an AI account';

  @override
  String get chatAiErrorRateLimitExceeded => 'Rate limit exceeded';

  @override
  String get chatAiErrorParameter => 'Parameter error';

  @override
  String get chatUserOnline => '[Online]';

  @override
  String get chatUserOffline => '[Offline]';

  @override
  String chatUserLastOnline(String time) {
    return 'Last online: $time';
  }

  @override
  String get chatAnnouncementTitle => 'Group announcement';

  @override
  String get chatAnnouncementIKnow => 'Got it';

  @override
  String get chatSystemSecuritySettings => 'Security settings';

  @override
  String get chatSystemOnlineDevices => 'Online devices';

  @override
  String get forwardSelect => 'Select';

  @override
  String get multiSelect => 'Multi-Select';

  @override
  String get forwardSearch => 'Search';

  @override
  String get forwardRecentForward => 'Recent Forward';

  @override
  String get forwardRecentConversation => 'Recent Chat';

  @override
  String get forwardMyFriends => 'Friends';

  @override
  String get forwardTeam => 'Teams';

  @override
  String get forwardConversationEmpty => 'No Conversation';

  @override
  String get forwardContactEmpty => 'No Friend';

  @override
  String get forwardTeamEmpty => 'No Team';

  @override
  String get forwardSelectedTitle => 'Selected';

  @override
  String get messageSure => 'Sure';

  @override
  String get chatNewMessagesBelow => 'New messages below';

  @override
  String get chatMessageCallError => 'Call Error';

  @override
  String get chatMessageCopyNumber => 'Copy Number';

  @override
  String get chatMessageCall => 'Call';

  @override
  String messagePhoneCallTips(String number) {
    return '$number Maybe a phone number,you can';
  }

  @override
  String searchResultEmpty(String keyword) {
    return 'Have no result for $keyword';
  }

  @override
  String get chatSearchNoMembers => 'No members';

  @override
  String get chatSearchRoleOwner => 'Owner';

  @override
  String get chatSearchRoleManager => 'Manager';

  @override
  String chatLastLoginInfo(String location) {
    return 'Last login IP: $location';
  }

  @override
  String get chatAvatarAt => '@them';

  @override
  String get chatMessageNameCard => 'Name card';

  @override
  String maxSelectConversationLimit(String number) {
    return 'Can not select more than $number chats';
  }

  @override
  String get webConnectError => 'Web view loading error';

  @override
  String get chatMessageCallFile => 'Call';

  @override
  String get chatMessageVideoCallAction => 'Video Call';

  @override
  String get chatMessageAudioCallAction => 'Voice Call';

  @override
  String get chatMessageBriefVideoCall => '[Video Call]';

  @override
  String get chatMessageBriefAudioCall => '[Voice Call]';

  @override
  String get chatMessageAudioCallText => '[Voice Call]';

  @override
  String get chatMessageVideoCallText => '[Video Call]';

  @override
  String get chatMessageCallCancel => 'Canceled';

  @override
  String get chatMessageCallRefused => 'Refused';

  @override
  String get chatMessageCallTimeout => 'Time Out';

  @override
  String get chatMessageCallBusy => 'Busy';

  @override
  String get chatMessageCallCompleted => 'Call';

  @override
  String get chatVoiceFromSpeaker => 'turn on speaker';

  @override
  String get chatVoiceFromEarSpeaker => 'turn off speaker';

  @override
  String get chatVoiceFromSpeakerTips => 'turn on speaker';

  @override
  String get chatVoiceFromEarSpeakerTips =>
      'Switched to ear speaker，Move phone to ear to hear audio';

  @override
  String get chatBeenBlockByOthers => 'You have been blocked.';

  @override
  String get chatPermissionDeniedTitle => 'Permission Denied';

  @override
  String get chatPermissionGoSetting => 'Settings';

  @override
  String get chatPermissionSystemCheck =>
      'Failed to get permission. Please go to system settings to grant it.';

  @override
  String get permissionCameraTitle => 'The camera is used for';

  @override
  String get permissionCameraContent =>
      'Photo-taking, video records, video calls, ...';

  @override
  String get permissionStorageTitle => 'The storage is used for';

  @override
  String get permissionStorageContent => 'Files, photos, videos, ...';

  @override
  String get permissionAudioTitle => 'The micro is used for';

  @override
  String get permissionAudioContent => 'Voice records, voice calls, ...';

  @override
  String get chatMessageDesktopHint =>
      'Press \"Enter\" to send, and \"Shift + Enter\" to create a newline.';

  @override
  String get chatMessageSendAction => 'Send';

  @override
  String get groupQuickSearch => 'Quickly search chat content';

  @override
  String get stickerMessageType => '[Sticker emoji]';

  @override
  String get nameCardMessageType => '[business card]';

  @override
  String get bottomInputTooltipSticker => 'Emoji';

  @override
  String get bottomInputTooltipImage => 'Image';

  @override
  String get bottomInputTooltipAudio => 'Audio';

  @override
  String get bottomInputTooltipVideo => 'Video';

  @override
  String get bottomInputTooltipNamecard => 'Namecard';

  @override
  String get bottomInputAttachmentAlbum => 'Album';

  @override
  String get chatTextOnlyModeToast => 'Only text messages can be sent now';

  @override
  String get chatQuickReplyMultiSendTip =>
      'Double-tap to send multiple quick replies';

  @override
  String get chatQuickReplyImageAutofillUnsupported =>
      'Image quick replies do not support auto-fill';

  @override
  String get chatQuickReplyImageInvalidPath =>
      'Invalid image path, failed to send';

  @override
  String get chatQuickReplyImageMissing =>
      'Image does not exist or was deleted, failed to send';

  @override
  String get chatQuickReplyImageSendFailed =>
      'Failed to send image, please try again later';

  @override
  String get chatAitSectionOwnerAndManagers => 'Owners & managers';

  @override
  String get chatAitSectionMembers => 'Members';

  @override
  String chatUserCardId(String id) {
    return 'ID: $id';
  }

  @override
  String get chatRoleOwner => 'Owner';

  @override
  String get chatRoleManager => 'Manager';

  @override
  String get chatPronounSelf => 'You';

  @override
  String get chatUnknownUserDisplayName => 'Unknown user';

  @override
  String get quickReplyImageNotFound => 'Image not found';

  @override
  String get quickReplyImageLoading => 'Loading...';

  @override
  String get quickReplyImageLoadFailed => 'Image failed to load';

  @override
  String get quickReplyImageInvalid => '[Invalid image]';

  @override
  String get quickReplyImagePathInvalid => 'Invalid image path';

  @override
  String get quickReplyTitleRequired => 'Please enter a title';

  @override
  String get quickReplyContentRequired => 'Please add at least one item';

  @override
  String get quickReplyAddTitle => 'Add quick reply';

  @override
  String get quickReplyEditTitle => 'Edit quick reply';

  @override
  String get quickReplyDeleteTitle => 'Delete quick reply';

  @override
  String quickReplyDeleteConfirm(String title) {
    return 'Delete \"$title\"?';
  }

  @override
  String get quickReplyClose => 'Close';

  @override
  String get quickReplyTitleLabel => 'Title';

  @override
  String get quickReplyTitleHint => 'Enter quick reply title';

  @override
  String get quickReplyContentLabel => 'Content';

  @override
  String get quickReplyAddText => 'Add text';

  @override
  String get quickReplyAddImage => 'Add image';

  @override
  String quickReplyItemCount(int count) {
    return 'Total $count';
  }

  @override
  String get quickReplyContentHint => 'Enter quick reply content';

  @override
  String get quickReplyCancel => 'Cancel';

  @override
  String get quickReplySave => 'Save';

  @override
  String get quickReplyReplaceImage => 'Replace image';

  @override
  String get quickReplyNoData => 'No quick replies';

  @override
  String get quickReplyClearTitle => 'Clear all';

  @override
  String get quickReplyClearConfirm => 'Clear all quick replies?';

  @override
  String get quickReplyClearSuccess => 'Cleared';

  @override
  String get quickReplyImportFailedEmpty => 'Import failed: file is empty';

  @override
  String get quickReplyImportFinishedEmpty => 'Import completed: no valid data';

  @override
  String quickReplyImportFinishedCount(int count) {
    return 'Import completed: $count items';
  }

  @override
  String quickReplyImportFailedMessage(String error) {
    return 'Import failed: $error';
  }

  @override
  String get quickReplyExportNoData => 'No data to export';

  @override
  String get quickReplyExportDialogTitle => 'Choose save location';

  @override
  String get quickReplyExportFileName => 'quick_reply.txt';

  @override
  String get quickReplyExportSuccess => 'Exported successfully';

  @override
  String quickReplyExportFailedMessage(String error) {
    return 'Export failed: $error';
  }

  @override
  String get quickReplyTemplateFileName => 'quick_reply_template.txt';

  @override
  String get quickReplyTemplateExported => 'Template exported';

  @override
  String get quickReplyManageTitle => 'Quick replies';

  @override
  String get quickReplyManageIntro =>
      'Preconfigure common replies to boost service efficiency.\nDouble-tap in the chat window to send; single-tap to edit before sending.\nBatch import: use | to split title and content (title|content), separate entries with ----; within an entry, split multiple contents with (++).';

  @override
  String get quickReplyManageSaveTemplate => 'Save template';

  @override
  String get quickReplyManageAdd => '+ Add quick reply';

  @override
  String get quickReplyManageImport => '↑ Import quick replies';

  @override
  String get quickReplyManageExport => '↓ Export quick replies';

  @override
  String get quickReplyManageClear => '- Clear all';

  @override
  String get quickReplyPreviewNoContent => 'No content';

  @override
  String quickReplyTemplateSampleTitle(int index) {
    return 'Title $index';
  }

  @override
  String quickReplyTemplateSampleContent(int index) {
    return 'Content $index';
  }

  @override
  String quickReplyTemplateSampleContentLine2(int index) {
    return 'Content $index line 2';
  }

  @override
  String get newMessagePush => 'You have a new message.';

  @override
  String get chatUserNotInTeam => 'This member is no longer in the group!';

  @override
  String get teamGetMemberInfoError =>
      'Failed to retrieve group member information. Please try again later.';

  @override
  String chatTeamMemberCount(int count) {
    return '$count members';
  }

  @override
  String pendingNewMessageCountTips(int count) {
    return '${count}unread messages';
  }

  @override
  String get notFriendLocalTips =>
      'You are not yet friends with this person. Please send a new friend request. You can only chat after they accept your request.';

  @override
  String get translateFailed => 'Translation failed';

  @override
  String get selectAll => 'Select all';

  @override
  String get teamMessageHistory => 'Chat history';

  @override
  String chatMessageRevokeOtherTip(String message) {
    return 'You recalled the other party\'s $message';
  }

  @override
  String chatMessageDeleteOtherTip(String message) {
    return 'You deleted the other party\'s $message';
  }

  @override
  String chatMessageDeleteSelfTip(String message) {
    return 'You deleted your $message';
  }

  @override
  String get bottomInputTooltipMessageTime => 'Message time';

  @override
  String get bottomInputTooltipRedPacket => 'Red Packet';

  @override
  String get bottomInputTooltipTransfer => 'Transfer';

  @override
  String get bottomInputToggleAccountType => 'Account type';

  @override
  String get bottomInputToggleDeviceInfo => 'Device info';

  @override
  String get chatDeviceInfoCopied => 'Device info copied';

  @override
  String get chatAccountTypeInternal => 'Internal';

  @override
  String get chatAccountTypeNormal => 'Normal';

  @override
  String get chatUserLevelNormal => 'Normal star';

  @override
  String get chatUserLevelAdvanced => 'Advanced star';

  @override
  String get chatUserLevelCore => 'Core star';

  @override
  String get moneyActionSendRedPacket => 'Red Packet';

  @override
  String get moneyActionTransfer => 'Transfer';

  @override
  String get moneyTeamOwnerOnly =>
      'Only the group owner can send red packets and transfers';

  @override
  String get luckyBagAction => 'Lucky Bag';

  @override
  String get luckyBagSendTitle => 'Send Lucky Bag';

  @override
  String get luckyBagSendAction => 'Send';

  @override
  String get luckyBagPrizeName => 'Prize name';

  @override
  String get luckyBagPrizeNameHint => 'Enter prize name';

  @override
  String get luckyBagPrizeLabel => 'Prize';

  @override
  String get luckyBagWinnerSlotsLabel => 'Winner slots';

  @override
  String get luckyBagEnterPrizeName => 'Please enter prize name';

  @override
  String get luckyBagWinnerCount => 'Winners';

  @override
  String get luckyBagNumRangeHint => 'Range 1-200';

  @override
  String get luckyBagJoinCondition => 'Join condition';

  @override
  String get luckyBagJoinMethod => 'Join method';

  @override
  String luckyBagNumberLabel(String id) {
    return 'Lucky bag No.: $id';
  }

  @override
  String get luckyBagCountdownLabel => 'Countdown';

  @override
  String luckyBagDetailCountdown(String mm, String ss) {
    return 'Countdown $mm:$ss';
  }

  @override
  String luckyBagJoinCodeDisplay(String code) {
    return 'Join code $code';
  }

  @override
  String get luckyBagDurationMinutes => 'Duration';

  @override
  String get luckyBagDurationRangeHint => 'Range 1-99 minutes';

  @override
  String get luckyBagMinuteUnit => 'min';

  @override
  String get luckyBagConditionNone => 'No requirement';

  @override
  String get luckyBagConditionFollow => 'Follow owner';

  @override
  String get luckyBagConditionComment => 'Post a comment';

  @override
  String get luckyBagMethodTap => 'Tap to join';

  @override
  String get luckyBagMethodComment => 'Comment keyword';

  @override
  String get luckyBagSelectOption => 'Select';

  @override
  String get luckyBagOwnerOnly => 'Only the group owner can send a lucky bag';

  @override
  String get luckyBagJoinAction => 'Join';

  @override
  String get luckyBagGoJoin => 'Join now';

  @override
  String get luckyBagResultTitle => 'Lucky Bag Result';

  @override
  String get luckyBagResultWinners => 'Winners';

  @override
  String get luckyBagResultEmpty => 'No winners this time';

  @override
  String get luckyBagKnow => 'OK';

  @override
  String get luckyBagJoined => 'Joined';

  @override
  String get luckyBagWinTitle => 'Congratulations!';

  @override
  String get luckyBagWinSubtitle => 'Your prize will be delivered soon';

  @override
  String get luckyBagViewWinnersList => 'View winners >';

  @override
  String get luckyBagContactClaimPrize =>
      'Please contact support to claim your prize!';

  @override
  String get luckyBagLoseTitle => 'No lucky bag this time';

  @override
  String get luckyBagLoseSubtitle => 'Better luck next time~';

  @override
  String get luckyBagWinnersListTitle => 'Winners list';

  @override
  String luckyBagWinnersCount(int count) {
    return '$count total';
  }

  @override
  String get luckyBagWinnerObtained => 'Won';

  @override
  String get luckyBagDrawing => 'Drawing';

  @override
  String get luckyBagInProgress => 'In progress';

  @override
  String get luckyBagDrawn => 'Drawn';

  @override
  String luckyBagCountdown(String mm, String ss) {
    return 'Draw in $mm:$ss';
  }

  @override
  String luckyBagWinnerCountLabel(int count) {
    return '$count winner slots';
  }

  @override
  String luckyBagBagCountLabel(int count) {
    return '$count lucky bags';
  }

  @override
  String luckyBagSendMessageJoinCode(String code) {
    return 'Send message: $code';
  }

  @override
  String get luckyBagConditionMet => 'Met';

  @override
  String get luckyBagConditionNotMet => 'Not met';

  @override
  String get luckyBagConditionUnlimited => 'No limit';

  @override
  String get luckyBagJoinFailed => 'Failed to join';

  @override
  String get luckyBagJoinCode => 'Join code';

  @override
  String get luckyBagJoinCodeHint => 'Enter join code';

  @override
  String get luckyBagEnterJoinCode => 'Please enter join code';

  @override
  String get luckyBagFixedWinners => 'Fixed winners';

  @override
  String luckyBagFixedWinnersHint(int count) {
    return 'Up to $count, optional';
  }

  @override
  String get luckyBagFixedWinnersSelect => 'Select members';

  @override
  String get luckyBagFixedWinnersOverLimit =>
      'Fixed winners cannot exceed winner count';

  @override
  String get moneySendRedPacketTitle => 'Send Red Packet';

  @override
  String get moneySendTransferTitle => 'Transfer';

  @override
  String get moneyGreetingDefault => 'Best wishes';

  @override
  String get moneyModeLuck => 'Lucky Draw';

  @override
  String get moneyModeNormal => 'Identical Amount';

  @override
  String get moneyModeExclusive => 'Exclusive';

  @override
  String get moneyExclusiveTo => 'Send to';

  @override
  String get moneyRedPacketCount => 'Quantity';

  @override
  String get moneySingleAmount => 'Amount each';

  @override
  String get moneyTotalAmount => 'Total amount';

  @override
  String get moneyAmount => 'Amount';

  @override
  String get moneyGreeting => 'Greeting';

  @override
  String get moneyFillCount => 'Enter quantity';

  @override
  String get moneyCountUnit => '';

  @override
  String moneyGroupMemberCount(int count) {
    return '$count members in this group';
  }

  @override
  String get moneyRedPacketClaimVisibleHint =>
      'Claimed amounts are visible to group members';

  @override
  String get moneyRedPacketPayHint =>
      'Can send red packets directly with balance';

  @override
  String get moneyLoadingMembers => 'Loading...';

  @override
  String get moneySelectMember => 'Select';

  @override
  String get moneySelectExclusive => 'Please select recipient';

  @override
  String get moneyEnterAmount => 'Please enter amount';

  @override
  String get moneyEnterCount => 'Please enter quantity';

  @override
  String get moneyNoMembers => 'No members available';

  @override
  String moneyRedPacketNormalHint(int count, String amount) {
    return '$count packets, total ¥$amount';
  }

  @override
  String get moneyRedPacketLuckHint => 'Total amount will be split randomly';

  @override
  String get moneyRedPacketExclusiveHint => 'Only selected member can claim';

  @override
  String get moneyRedPacketSubmit => 'Send Packet';

  @override
  String get moneyRedPacketSingleAmountMax =>
      'Single red packet amount cannot exceed 200 CNY';

  @override
  String get moneyRedPacketCountExceedsGroup =>
      'Red packet count cannot exceed group members';

  @override
  String get moneyRedPacketCountExceedsMax =>
      'Red packet count cannot exceed 200';

  @override
  String get moneyRedPacketRefundHint => 'Unclaimed packets refund in 24 hours';

  @override
  String get moneyRedPacketExpiredRefundHint =>
      'Unclaimed packets will be refunded after expiration';

  @override
  String moneyRedPacketExpiredSummary(
      int claimed, int total, String claimedAmount, String totalAmount) {
    return 'This red packet has expired, claimed $claimed/$total, ¥$claimedAmount/$totalAmount total';
  }

  @override
  String moneyRedPacketExpiredSummaryCountOnly(int claimed, int total) {
    return 'This red packet has expired, claimed $claimed/$total';
  }

  @override
  String moneyTransferTo(String name) {
    return 'Transfer to $name';
  }

  @override
  String get moneyTransferAddRemark => 'Add a note';

  @override
  String get moneyRemarkHint => 'Visible to both parties, up to 60 characters.';

  @override
  String get moneyTransferRemarkTitle => 'Transfer note';

  @override
  String get moneyTransferAmountLabel => 'Amount';

  @override
  String moneyTransferIdLabel(String id) {
    return 'ID: $id';
  }

  @override
  String moneyTransferPayTo(String name) {
    return 'Transfer to $name';
  }

  @override
  String get moneyPay => 'Pay';

  @override
  String get moneyPaymentSuccess => 'Payment successful';

  @override
  String moneyTransferWaitNameConfirm(String name) {
    return 'Waiting for $name to confirm';
  }

  @override
  String get moneyEnterTransferAmount => 'Please enter transfer amount';

  @override
  String get moneyPaying => 'Processing payment...';

  @override
  String get moneyBrandRedPacket => 'Red Packet';

  @override
  String get moneyBrandTransfer => 'Transfer';

  @override
  String get moneyBubbleTransfer => 'Transfer';

  @override
  String get moneyBubbleExpired => 'Expired';

  @override
  String get moneyBubbleAllClaimed => 'All claimed';

  @override
  String get moneyBubbleClaimed => 'Claimed';

  @override
  String get moneyBubbleWasClaimed => 'Was claimed';

  @override
  String get moneyBubbleRefunded => 'Refunded';

  @override
  String get moneyBubbleWasRefunded => 'Was refunded';

  @override
  String get moneyBubbleReceived => 'Received';

  @override
  String get moneyBubblePeerReceived => 'Been received';

  @override
  String get moneyBubbleWaitPeer => 'You initiated a transfer';

  @override
  String get moneyBubbleWaitYou => 'Please receive';

  @override
  String get moneyBubbleNoNeedReceive => 'No need to receive';

  @override
  String get moneyBubbleNoNeedClaim => 'No need to claim';

  @override
  String moneyTipsYouClaimed(String name) {
    return '🧧 You claimed $name\'s red packet';
  }

  @override
  String get moneyTipsYouClaimedOwn => '🧧 You claimed your own red packet';

  @override
  String moneyTipsClaimedYours(String name) {
    return '🧧 $name claimed your red packet';
  }

  @override
  String moneyBubbleExclusiveFor(String name) {
    return 'Red packet for $name';
  }

  @override
  String moneyBubbleGroupTransferTo(String name) {
    return 'Transfer to $name';
  }

  @override
  String moneyBubbleGroupTransferToAmount(String name, String amount) {
    return 'Transfer to $name ¥$amount';
  }

  @override
  String moneyBubbleGroupTransferFrom(String name) {
    return 'Transfer from $name';
  }

  @override
  String moneyBubbleGroupTransferFromAmount(String name, String amount) {
    return '¥$amount from $name';
  }

  @override
  String get moneyToastExpired => 'This red packet has expired';

  @override
  String get moneyToastEmpty => 'Too slow, all claimed';

  @override
  String get moneyRedPacketDetailTitle => 'Red Packet Details';

  @override
  String moneyRedPacketFrom(String name) {
    return 'Red packet from $name';
  }

  @override
  String get moneySavedToBalance =>
      'Deposited to balance, tap to send red packets >';

  @override
  String moneyClaimProgress(
      int claimed, int total, String claimedAmount, String totalAmount) {
    return 'Claimed $claimed/$total, ¥$claimedAmount/$totalAmount';
  }

  @override
  String moneyClaimProgressCountOnly(int claimed, int total) {
    return 'Claimed $claimed/$total';
  }

  @override
  String get moneyNoClaimYet => 'No one has claimed yet';

  @override
  String get moneyBestLuck => 'Best luck';

  @override
  String get moneyOpenDetail => 'View details >';

  @override
  String get moneyViewClaimDetail => 'View claim details';

  @override
  String moneyRedPacketExpiredOnDate(String date) {
    return 'This red packet expired on $date';
  }

  @override
  String get moneyRedPacketExpiredOver24Hours =>
      'This red packet has exceeded 24 hours.';

  @override
  String get moneyClaimedLabel => 'Claimed';

  @override
  String get moneyTransferRejectTitle => 'Refund transfer';

  @override
  String get moneyTransferRejectConfirm => 'Refund this transfer?';

  @override
  String get moneyTransferSelfInit => 'You initiated a transfer';

  @override
  String get moneyTransferReceived =>
      'Received. Funds credited to your balance';

  @override
  String get moneyTransferRejected => 'Refunded to sender';

  @override
  String get moneyTransferWaitPeer => 'Waiting for recipient';

  @override
  String moneyTransferGroupObserverInit(String sender, String receiver) {
    return 'Transfer from $sender to $receiver';
  }

  @override
  String get moneyTransferWaitYou => 'Waiting for you to receive';

  @override
  String get moneyTransferPeerReceived => 'Received by recipient';

  @override
  String get moneyTransferPeerRefunded => 'Refunded by recipient';

  @override
  String moneyTransferNameReceived(String name) {
    return '$name has received';
  }

  @override
  String moneyTransferNameRefunded(String name) {
    return '$name has refunded';
  }

  @override
  String get moneyConfirmReceive => 'Confirm';

  @override
  String get moneyReceive => 'Receive';

  @override
  String get moneyRefund => 'Refund';

  @override
  String get moneyDone => 'Done';

  @override
  String get moneyTransferExpireHint =>
      'Refunded if not confirmed within 1 day';

  @override
  String get moneyTransferExpireHintSender =>
      'If not received within 1 day, it will be returned to you. ';

  @override
  String get moneyTransferExpireHintReceiver =>
      'If not confirmed within 1 day, it will be returned. ';

  @override
  String get moneyRemindPeerReceive => 'Remind to receive';

  @override
  String get moneyRemindDialogTitle => 'Remind to receive';

  @override
  String get moneyTransferRemindMessage => 'You have a pending transfer';

  @override
  String get moneyRemindDialogDesc =>
      'A chat message will be sent. The recipient will get a payment reminder (cannot be recalled).';

  @override
  String get moneyRemindSend => 'Send reminder';

  @override
  String get moneyTransferTime => 'Transfer time';

  @override
  String get moneyTransferStatusLabel => 'Transfer status';

  @override
  String get moneyTransferStatusWaitPeer => 'Waiting for recipient';

  @override
  String get moneyTransferStatusPeerReceived => 'Recipient has received';

  @override
  String get moneyTransferStatusPeerExpiredRefunded =>
      'Recipient expired without receiving, refunded';

  @override
  String get moneyTransferStatusPeerRefunded => 'Recipient has refunded';

  @override
  String get moneyReceiveTime => 'Received time';

  @override
  String get moneyRefundTime => 'Refund time';

  @override
  String moneyTransferExpiredRefunded(String name) {
    return '$name did not receive in time, refunded';
  }

  @override
  String get moneyTransferSelfExpiredRefunded =>
      'You did not receive in time, refunded';

  @override
  String get moneyRefundedToBalance => 'Refunded to balance';

  @override
  String get moneyBillDetail => 'Bill details';

  @override
  String get moneyBalanceLabel => 'Balance';

  @override
  String get moneyTransferSavedToBalanceBefore => 'Funds deposited to ';

  @override
  String get moneyPaymentMethod => 'Payment method';

  @override
  String get moneyPaymentMethodChange => 'Change';

  @override
  String moneyOnlyExclusive(String name) {
    return 'Only $name can claim';
  }

  @override
  String get moneyExclusivePacket => 'Exclusive packet';

  @override
  String moneyBriefRedPacket(String greeting) {
    return '[Red Packet] $greeting';
  }

  @override
  String moneyBriefTransfer(String title) {
    return '[Transfer] $title';
  }

  @override
  String get moneyBriefTransferDone => '[Transfer] Completed';

  @override
  String get moneyConversationRedPacket => '[Red Packet]';

  @override
  String get moneyConversationTransfer => '[Transfer]';

  @override
  String get moneyConversationPendingTransfer => 'Please receive';

  @override
  String moneyRedPacketOf(String name) {
    return '$name\'s red packet';
  }

  @override
  String moneyClaimFinished(int count, String amount) {
    return '$count packets, ¥$amount total';
  }

  @override
  String moneyClaimFinishedCountOnly(int count) {
    return '$count packets';
  }

  @override
  String moneyClaimFinishedWithDuration(
      int count, String amount, String duration) {
    return '$count packets, ¥$amount total, gone in $duration';
  }

  @override
  String moneyClaimFinishedWithDurationCountOnly(int count, String duration) {
    return '$count packets, gone in $duration';
  }

  @override
  String moneyGrabDurationSeconds(int seconds) {
    return '${seconds}s';
  }

  @override
  String moneyGrabDurationMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String moneyGrabDurationMinutesSeconds(int minutes, int seconds) {
    return '${minutes}m ${seconds}s';
  }

  @override
  String moneyGrabDurationHoursMinutes(int hours, int minutes) {
    return '${hours}h ${minutes}m';
  }

  @override
  String get moneyCurrencyYuan => 'CNY';

  @override
  String moneyAmountWithUnit(String amount) {
    return '$amount CNY';
  }

  @override
  String get chatImageConvertFailed => 'Image conversion failed';

  @override
  String get chatImageSendFailed => 'Image send failed';
}
