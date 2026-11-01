// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'team_kit_client_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class TeamKitClientLocalizationsEn extends TeamKitClientLocalizations {
  TeamKitClientLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get teamSettingTitle => 'Setting';

  @override
  String get teamInfoTitle => 'Team info';

  @override
  String get teamGroupInfoTitle => 'Team Group info';

  @override
  String get teamNameTitle => 'Team name';

  @override
  String get teamGroupNameTitle => 'Team Group name';

  @override
  String get teamMemberTitle => 'Team member';

  @override
  String get teamGroupMemberTitle => 'Team Group member';

  @override
  String get teamIconTitle => 'Team icon';

  @override
  String get teamGroupIconTitle => 'Team Group icon';

  @override
  String get teamIntroduceTitle => 'Team introduce';

  @override
  String get teamMyNicknameTitle => 'My nickname in Team';

  @override
  String get teamMark => 'Pin';

  @override
  String get teamHistory => 'History';

  @override
  String get teamMessageTip => 'Open message notice';

  @override
  String get teamSessionPin => 'Set session top';

  @override
  String get teamMute => 'Mute';

  @override
  String get teamInviteOtherPermission => 'Invite others permission';

  @override
  String get teamUpdateInfoPermission => 'Permission to modify Team info';

  @override
  String get teamNeedAgreedWhenBeInvitedPermission =>
      'Whether the invitee\'s consent is required';

  @override
  String get teamAdvancedDismiss => 'Disband the Team chat';

  @override
  String get teamAdvancedQuit => 'Exit Team chat';

  @override
  String get teamGroupQuit => 'Exit Team Group chat';

  @override
  String get teamDefaultIcon => 'Choose default icon';

  @override
  String get teamAllMember => 'All member';

  @override
  String get teamOwner => 'Owner';

  @override
  String get teamUpdateIcon => 'Modify avatar';

  @override
  String get teamCancel => 'cancel';

  @override
  String get teamConfirm => 'confirm';

  @override
  String get teamQuitAdvancedTeamQuery => 'Do you want to leave the Team chat?';

  @override
  String get teamQuitGroupTeamQuery =>
      'Do you want to leave the Team Group chat?';

  @override
  String get teamDismissAdvancedTeamQuery => 'Disband the Team chat?';

  @override
  String get teamSave => 'Save';

  @override
  String get teamSearchMember => 'Search Member';

  @override
  String get teamNoPermission => 'No Permission';

  @override
  String get teamNameMustNotEmpty => 'Team name must not empty';

  @override
  String get teamManage => 'Team Manage';

  @override
  String get teamAitPermission => 'Who can @all';

  @override
  String get teamManager => 'Admin';

  @override
  String get teamAddManagers => 'Add Managers';

  @override
  String get teamOwnerManager => 'Owner Add Manager';

  @override
  String get teamMemberRemove => 'Remove';

  @override
  String get teamRemoveConfirm => 'Sure to remove';

  @override
  String get teamRemoveConfirmContent =>
      'This Member will lost Manager Promise after remove';

  @override
  String get teamSettingFailed => 'Setting failed';

  @override
  String get teamMsgAitAllPrivilegeIsAll => '@All privilege update to all';

  @override
  String get teamMsgAitAllPrivilegeIsOwner =>
      '@All privilege update to owner and manager';

  @override
  String get teamManagers => 'Managers';

  @override
  String get teamSelectMembers => 'Select members';

  @override
  String teamManagerLimit(String number) {
    return 'The number of managers cannot exceed $number';
  }

  @override
  String get teamNoOperatePermission => 'No operate permission';

  @override
  String get teamManagerEmpty => 'No manager';

  @override
  String get teamMemberRemoveContent =>
      'This member will leave this team after remove';

  @override
  String get teamRemoveRecent50Messages =>
      'Also delete this member\'s latest 50 messages';

  @override
  String get teamMemberRemoveFailed => 'Remove failed';

  @override
  String get teamManagerManagers => 'Manager managers';

  @override
  String get teamMemberSelect => 'Select member';

  @override
  String get teamPermissionDeny => 'you have no permission';

  @override
  String get teamManagerRemoveFailed => 'Remove failed';

  @override
  String get teamMemberEmpty => 'No member';

  @override
  String get teamEnterManager => 'Enter Manage';

  @override
  String get teamManageJoinNeedAccept => 'Invitation acceptance requirement ';

  @override
  String get teamManageJoinNeedAcceptDetail =>
      'When enabled, inviting someone to join the team requires the invitee\'s approval before they can successfully join.';

  @override
  String get teamManageApplyNeedAccept => 'Require verification to join';

  @override
  String get teamManageApplyNeedAcceptDetail =>
      'When enabled, members must obtain approval from the team owner or administrators before joining the team.';

  @override
  String get teamManageMutedLoadFailed => 'Failed to load muted members';

  @override
  String get teamManageNoOperableMember =>
      'No members available for this action';

  @override
  String get teamManageMutedAlready => 'Selected members are already muted';

  @override
  String get teamManageMutedSuccess => 'Selected members muted';

  @override
  String get teamManageMutedFailed => 'Failed to mute members';

  @override
  String get teamManageMutedPartialFailed => 'Some members failed to mute';

  @override
  String get teamManageUnmuteFailed => 'Failed to unmute';

  @override
  String get teamManageUnmuteSuccess => 'Unmuted successfully';

  @override
  String get teamManageMutedLoading => 'Loading muted members...';

  @override
  String get teamManageUnmuteAction => 'Unmute';

  @override
  String get teamManageSetManager => 'Manage admins';

  @override
  String get teamManageSensitiveWords => 'Manage sensitive words';

  @override
  String get teamManageSensitiveWordsNoPermission =>
      'You don\'t have permission to modify';

  @override
  String get teamManageSensitiveWordsSaveSuccess => 'Saved';

  @override
  String get teamManageSensitiveWordsSaveFailed => 'Save failed';

  @override
  String get teamManageSensitiveWordsHint =>
      'Enter sensitive words, one per line';

  @override
  String get teamManageJoinVerify => 'Join request verification';

  @override
  String get teamManageInviteMembers => 'Invite members';

  @override
  String get teamManageBeInvitedVerify => 'Invitation approval';

  @override
  String get teamManageUpdateProfilePermission => 'Who can edit team profile';

  @override
  String get teamManageUpdating => 'Updating...';

  @override
  String get teamManageForbidRecall => 'Disable member recall';

  @override
  String get teamManageForbidAddFriend => 'Disable members adding each other';

  @override
  String get teamManageTextOnly => 'Text-only mode';

  @override
  String get teamManageAnnouncePopup => 'Announcement popup reminder';

  @override
  String get teamManageMuteAll => 'Enable mute all';

  @override
  String get teamManageSpeakInterval => 'Message interval limit (s)';

  @override
  String get teamManageVirtualMemberCount => 'Virtual member count';

  @override
  String get teamManageMemberLimit => 'Team member limit';

  @override
  String get teamManageMemberLimitRangeInvalid =>
      'Team member limit must be between 3000 and 5000';

  @override
  String get teamManageSpeakIntervalOff => 'Off';

  @override
  String teamManageSpeakIntervalValue(int seconds) {
    return '${seconds}s';
  }

  @override
  String get teamManageMuteAllHint =>
      'Only owners and managers can send messages after enabling.';

  @override
  String get teamManageAddMuted => 'Add muted members';

  @override
  String get teamManageOptionAutoApprove => 'Auto approve';

  @override
  String get teamManageOptionAdminReview => 'Admin approval';

  @override
  String get teamManageOptionRejectJoin => 'Disable joining';

  @override
  String get teamManageOptionAllInvite => 'Anyone can invite';

  @override
  String get teamManageOptionAllEdit => 'Anyone can edit';

  @override
  String get teamManageOptionOnlyManagers => 'Owners and managers only';

  @override
  String get teamManageOptionNeedInviteeAgree => 'Invitee approval required';

  @override
  String get teamManageOptionNoInviteeAgree => 'Invitee approval not required';

  @override
  String get teamManageOptionAllMention => 'Anyone can @all';

  @override
  String get teamManageOptionOnlyManagersMention => 'Only owners and managers';

  @override
  String get teamManageOptionAutoPass => 'Auto pass';

  @override
  String get teamManageOptionNeedMemberAgree => 'Member approval required';

  @override
  String get teamManageEditButton => 'Edit';

  @override
  String teamId(String teamId) {
    return 'Team ID：$teamId';
  }

  @override
  String teamOwnerName(String userName) {
    return 'Team Owner：$userName';
  }

  @override
  String teamIntro(String intro) {
    return 'Team Intro：$intro';
  }

  @override
  String get teamJoinApply => 'Join Team';

  @override
  String get teamChat => 'Chat';

  @override
  String get teamJoinApplicationHaveSent => 'Application Have Sent';

  @override
  String get teamJoinApplicationSendError => 'Application send error';

  @override
  String get teamMemberProfileTitle => 'Member Info';

  @override
  String get teamMemberProfileSendMessage => 'Send Message';

  @override
  String get teamMemberProfileTeamNick => 'Group Nickname';

  @override
  String get teamMemberProfileAccount => 'ID';

  @override
  String get teamMemberProfileJoinTime => 'Join Time';

  @override
  String get teamMemberProfileRole => 'Role';

  @override
  String get teamMemberProfileRoleMember => 'Member';

  @override
  String get teamMemberProfileMuteMember => 'Mute';

  @override
  String get teamMemberProfileNicknameUnset => 'Not set';

  @override
  String get teamMemberProfileManagerSet => 'Set as Admin';

  @override
  String get teamMemberProfileManagerUnset => 'Remove Admin';

  @override
  String get teamMemberProfileNickname => 'Nickname';

  @override
  String get teamMemberProfileSignature => 'Bio';

  @override
  String get teamMemberProfileRemoveFromTeam => 'Remove from group chat';

  @override
  String get teamMemberProfileStickTop => 'Pin chat';

  @override
  String get teamMemberProfileBlockUser => 'Block user';

  @override
  String get teamMemberProfileClearHistory => 'Clear chat history';

  @override
  String get teamMemberProfileClearHistoryConfirm =>
      'Clear this conversation\'s history?';

  @override
  String get teamMemberProfileClearHistorySuccess => 'Chat history cleared';

  @override
  String get teamMemberProfileClearHistoryFailed =>
      'Failed to clear chat history';

  @override
  String get teamMemberProfileDeleteFriend => 'Delete friend';

  @override
  String teamMemberProfileDeleteFriendConfirm(String name) {
    return 'Remove $name from your contacts?';
  }

  @override
  String get teamMemberProfileDeleteFriendSuccess => 'Friend removed';

  @override
  String get teamMemberProfileNoConversation => 'Conversation unavailable';

  @override
  String get teamMemberProfileAddFriend => 'Add Friend';

  @override
  String get teamMemberProfileRequestSent => 'Request Sent';

  @override
  String get teamMemberProfileFriendRequestSent => 'Friend request sent';

  @override
  String get teamMemberProfileRemark => 'Remark';

  @override
  String get teamMemberProfileAddFriendNoPermission =>
      'No permission to add friend';

  @override
  String teamMemberProfileRemarkLabel(String name) {
    return 'Remark: $name';
  }

  @override
  String teamMemberProfileNicknameLabel(String name) {
    return 'Nickname: $name';
  }

  @override
  String get teamMemberProfileRequestAddFriend => 'Request to add friend';

  @override
  String get teamMemberProfileDirectAddFriend => 'Add friend directly';

  @override
  String get teamMemberSelectOnlyOne => 'You can only select one member';

  @override
  String teamMemberSelectMaxCount(int count) {
    return 'You can select up to $count members';
  }

  @override
  String get teamAvatarUploadFailed => 'Avatar upload failed';

  @override
  String get teamAvatarUploading => 'Uploading avatar, please wait';

  @override
  String get avatarEditTitle => 'Edit avatar';

  @override
  String get avatarEditDone => 'Done';

  @override
  String get avatarEditFailed => 'Image edit failed';

  @override
  String get avatarLowResolutionTip =>
      'Image resolution is low; cropped result may be blurry. Please choose a higher-resolution image.';

  @override
  String teamUnmuteConfirmContent(String name) {
    return 'Do you want to lift the ban on $name?';
  }

  @override
  String get teamRoleLabel => 'Role';

  @override
  String get teamJoinTeamTimeLabel => 'Time of joining the group';
}
