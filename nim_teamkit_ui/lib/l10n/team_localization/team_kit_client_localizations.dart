// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'team_kit_client_localizations_en.dart';
import 'team_kit_client_localizations_vi.dart';
import 'team_kit_client_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of TeamKitClientLocalizations
/// returned by `TeamKitClientLocalizations.of(context)`.
///
/// Applications need to include `TeamKitClientLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'team_localization/team_kit_client_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: TeamKitClientLocalizations.localizationsDelegates,
///   supportedLocales: TeamKitClientLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the TeamKitClientLocalizations.supportedLocales
/// property.
abstract class TeamKitClientLocalizations {
  TeamKitClientLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static TeamKitClientLocalizations? of(BuildContext context) {
    return Localizations.of<TeamKitClientLocalizations>(
        context, TeamKitClientLocalizations);
  }

  static const LocalizationsDelegate<TeamKitClientLocalizations> delegate =
      _TeamKitClientLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('vi'),
    Locale('zh')
  ];

  /// No description provided for @teamSettingTitle.
  ///
  /// In en, this message translates to:
  /// **'Setting'**
  String get teamSettingTitle;

  /// No description provided for @teamInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Team info'**
  String get teamInfoTitle;

  /// No description provided for @teamGroupInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Team Group info'**
  String get teamGroupInfoTitle;

  /// No description provided for @teamNameTitle.
  ///
  /// In en, this message translates to:
  /// **'Team name'**
  String get teamNameTitle;

  /// No description provided for @teamGroupNameTitle.
  ///
  /// In en, this message translates to:
  /// **'Team Group name'**
  String get teamGroupNameTitle;

  /// No description provided for @teamMemberTitle.
  ///
  /// In en, this message translates to:
  /// **'Team member'**
  String get teamMemberTitle;

  /// No description provided for @teamGroupMemberTitle.
  ///
  /// In en, this message translates to:
  /// **'Team Group member'**
  String get teamGroupMemberTitle;

  /// No description provided for @teamIconTitle.
  ///
  /// In en, this message translates to:
  /// **'Team icon'**
  String get teamIconTitle;

  /// No description provided for @teamGroupIconTitle.
  ///
  /// In en, this message translates to:
  /// **'Team Group icon'**
  String get teamGroupIconTitle;

  /// No description provided for @teamIntroduceTitle.
  ///
  /// In en, this message translates to:
  /// **'Team introduce'**
  String get teamIntroduceTitle;

  /// No description provided for @teamMyNicknameTitle.
  ///
  /// In en, this message translates to:
  /// **'My nickname in Team'**
  String get teamMyNicknameTitle;

  /// No description provided for @teamMark.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get teamMark;

  /// No description provided for @teamHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get teamHistory;

  /// No description provided for @teamMessageTip.
  ///
  /// In en, this message translates to:
  /// **'Open message notice'**
  String get teamMessageTip;

  /// No description provided for @teamSessionPin.
  ///
  /// In en, this message translates to:
  /// **'Set session top'**
  String get teamSessionPin;

  /// No description provided for @teamMute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get teamMute;

  /// No description provided for @teamInviteOtherPermission.
  ///
  /// In en, this message translates to:
  /// **'Invite others permission'**
  String get teamInviteOtherPermission;

  /// No description provided for @teamUpdateInfoPermission.
  ///
  /// In en, this message translates to:
  /// **'Permission to modify Team info'**
  String get teamUpdateInfoPermission;

  /// No description provided for @teamNeedAgreedWhenBeInvitedPermission.
  ///
  /// In en, this message translates to:
  /// **'Whether the invitee\'s consent is required'**
  String get teamNeedAgreedWhenBeInvitedPermission;

  /// No description provided for @teamAdvancedDismiss.
  ///
  /// In en, this message translates to:
  /// **'Disband the Team chat'**
  String get teamAdvancedDismiss;

  /// No description provided for @teamAdvancedQuit.
  ///
  /// In en, this message translates to:
  /// **'Exit Team chat'**
  String get teamAdvancedQuit;

  /// No description provided for @teamGroupQuit.
  ///
  /// In en, this message translates to:
  /// **'Exit Team Group chat'**
  String get teamGroupQuit;

  /// No description provided for @teamDefaultIcon.
  ///
  /// In en, this message translates to:
  /// **'Choose default icon'**
  String get teamDefaultIcon;

  /// No description provided for @teamAllMember.
  ///
  /// In en, this message translates to:
  /// **'All member'**
  String get teamAllMember;

  /// No description provided for @teamOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get teamOwner;

  /// No description provided for @teamUpdateIcon.
  ///
  /// In en, this message translates to:
  /// **'Modify avatar'**
  String get teamUpdateIcon;

  /// No description provided for @teamCancel.
  ///
  /// In en, this message translates to:
  /// **'cancel'**
  String get teamCancel;

  /// No description provided for @teamConfirm.
  ///
  /// In en, this message translates to:
  /// **'confirm'**
  String get teamConfirm;

  /// No description provided for @teamQuitAdvancedTeamQuery.
  ///
  /// In en, this message translates to:
  /// **'Do you want to leave the Team chat?'**
  String get teamQuitAdvancedTeamQuery;

  /// No description provided for @teamQuitGroupTeamQuery.
  ///
  /// In en, this message translates to:
  /// **'Do you want to leave the Team Group chat?'**
  String get teamQuitGroupTeamQuery;

  /// No description provided for @teamDismissAdvancedTeamQuery.
  ///
  /// In en, this message translates to:
  /// **'Disband the Team chat?'**
  String get teamDismissAdvancedTeamQuery;

  /// No description provided for @teamSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get teamSave;

  /// No description provided for @teamSearchMember.
  ///
  /// In en, this message translates to:
  /// **'Search Member'**
  String get teamSearchMember;

  /// No description provided for @teamNoPermission.
  ///
  /// In en, this message translates to:
  /// **'No Permission'**
  String get teamNoPermission;

  /// No description provided for @teamNameMustNotEmpty.
  ///
  /// In en, this message translates to:
  /// **'Team name must not empty'**
  String get teamNameMustNotEmpty;

  /// No description provided for @teamManage.
  ///
  /// In en, this message translates to:
  /// **'Team Manage'**
  String get teamManage;

  /// No description provided for @teamAitPermission.
  ///
  /// In en, this message translates to:
  /// **'Who can @all'**
  String get teamAitPermission;

  /// No description provided for @teamManager.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get teamManager;

  /// No description provided for @teamAddManagers.
  ///
  /// In en, this message translates to:
  /// **'Add Managers'**
  String get teamAddManagers;

  /// No description provided for @teamOwnerManager.
  ///
  /// In en, this message translates to:
  /// **'Owner Add Manager'**
  String get teamOwnerManager;

  /// No description provided for @teamMemberRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get teamMemberRemove;

  /// No description provided for @teamRemoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Sure to remove'**
  String get teamRemoveConfirm;

  /// No description provided for @teamRemoveConfirmContent.
  ///
  /// In en, this message translates to:
  /// **'This Member will lost Manager Promise after remove'**
  String get teamRemoveConfirmContent;

  /// No description provided for @teamSettingFailed.
  ///
  /// In en, this message translates to:
  /// **'Setting failed'**
  String get teamSettingFailed;

  /// No description provided for @teamMsgAitAllPrivilegeIsAll.
  ///
  /// In en, this message translates to:
  /// **'@All privilege update to all'**
  String get teamMsgAitAllPrivilegeIsAll;

  /// No description provided for @teamMsgAitAllPrivilegeIsOwner.
  ///
  /// In en, this message translates to:
  /// **'@All privilege update to owner and manager'**
  String get teamMsgAitAllPrivilegeIsOwner;

  /// No description provided for @teamManagers.
  ///
  /// In en, this message translates to:
  /// **'Managers'**
  String get teamManagers;

  /// No description provided for @teamSelectMembers.
  ///
  /// In en, this message translates to:
  /// **'Select members'**
  String get teamSelectMembers;

  /// No description provided for @teamManagerLimit.
  ///
  /// In en, this message translates to:
  /// **'The number of managers cannot exceed {number}'**
  String teamManagerLimit(String number);

  /// No description provided for @teamNoOperatePermission.
  ///
  /// In en, this message translates to:
  /// **'No operate permission'**
  String get teamNoOperatePermission;

  /// No description provided for @teamManagerEmpty.
  ///
  /// In en, this message translates to:
  /// **'No manager'**
  String get teamManagerEmpty;

  /// No description provided for @teamMemberRemoveContent.
  ///
  /// In en, this message translates to:
  /// **'This member will leave this team after remove'**
  String get teamMemberRemoveContent;

  /// No description provided for @teamRemoveRecent50Messages.
  ///
  /// In en, this message translates to:
  /// **'Also delete this member\'s latest 50 messages'**
  String get teamRemoveRecent50Messages;

  /// No description provided for @teamMemberRemoveFailed.
  ///
  /// In en, this message translates to:
  /// **'Remove failed'**
  String get teamMemberRemoveFailed;

  /// No description provided for @teamManagerManagers.
  ///
  /// In en, this message translates to:
  /// **'Manager managers'**
  String get teamManagerManagers;

  /// No description provided for @teamMemberSelect.
  ///
  /// In en, this message translates to:
  /// **'Select member'**
  String get teamMemberSelect;

  /// No description provided for @teamPermissionDeny.
  ///
  /// In en, this message translates to:
  /// **'you have no permission'**
  String get teamPermissionDeny;

  /// No description provided for @teamManagerRemoveFailed.
  ///
  /// In en, this message translates to:
  /// **'Remove failed'**
  String get teamManagerRemoveFailed;

  /// No description provided for @teamMemberEmpty.
  ///
  /// In en, this message translates to:
  /// **'No member'**
  String get teamMemberEmpty;

  /// No description provided for @teamEnterManager.
  ///
  /// In en, this message translates to:
  /// **'Enter Manage'**
  String get teamEnterManager;

  /// No description provided for @teamManageJoinNeedAccept.
  ///
  /// In en, this message translates to:
  /// **'Invitation acceptance requirement '**
  String get teamManageJoinNeedAccept;

  /// No description provided for @teamManageJoinNeedAcceptDetail.
  ///
  /// In en, this message translates to:
  /// **'When enabled, inviting someone to join the team requires the invitee\'s approval before they can successfully join.'**
  String get teamManageJoinNeedAcceptDetail;

  /// No description provided for @teamManageApplyNeedAccept.
  ///
  /// In en, this message translates to:
  /// **'Require verification to join'**
  String get teamManageApplyNeedAccept;

  /// No description provided for @teamManageApplyNeedAcceptDetail.
  ///
  /// In en, this message translates to:
  /// **'When enabled, members must obtain approval from the team owner or administrators before joining the team.'**
  String get teamManageApplyNeedAcceptDetail;

  /// No description provided for @teamManageMutedLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load muted members'**
  String get teamManageMutedLoadFailed;

  /// No description provided for @teamManageNoOperableMember.
  ///
  /// In en, this message translates to:
  /// **'No members available for this action'**
  String get teamManageNoOperableMember;

  /// No description provided for @teamManageMutedAlready.
  ///
  /// In en, this message translates to:
  /// **'Selected members are already muted'**
  String get teamManageMutedAlready;

  /// No description provided for @teamManageMutedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Selected members muted'**
  String get teamManageMutedSuccess;

  /// No description provided for @teamManageMutedFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to mute members'**
  String get teamManageMutedFailed;

  /// No description provided for @teamManageMutedPartialFailed.
  ///
  /// In en, this message translates to:
  /// **'Some members failed to mute'**
  String get teamManageMutedPartialFailed;

  /// No description provided for @teamManageUnmuteFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to unmute'**
  String get teamManageUnmuteFailed;

  /// No description provided for @teamManageUnmuteSuccess.
  ///
  /// In en, this message translates to:
  /// **'Unmuted successfully'**
  String get teamManageUnmuteSuccess;

  /// No description provided for @teamManageMutedLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading muted members...'**
  String get teamManageMutedLoading;

  /// No description provided for @teamManageUnmuteAction.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get teamManageUnmuteAction;

  /// No description provided for @teamManageSetManager.
  ///
  /// In en, this message translates to:
  /// **'Manage admins'**
  String get teamManageSetManager;

  /// No description provided for @teamManageSensitiveWords.
  ///
  /// In en, this message translates to:
  /// **'Manage sensitive words'**
  String get teamManageSensitiveWords;

  /// No description provided for @teamManageSensitiveWordsNoPermission.
  ///
  /// In en, this message translates to:
  /// **'You don\'t have permission to modify'**
  String get teamManageSensitiveWordsNoPermission;

  /// No description provided for @teamManageSensitiveWordsSaveSuccess.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get teamManageSensitiveWordsSaveSuccess;

  /// No description provided for @teamManageSensitiveWordsSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Save failed'**
  String get teamManageSensitiveWordsSaveFailed;

  /// No description provided for @teamManageSensitiveWordsHint.
  ///
  /// In en, this message translates to:
  /// **'Enter sensitive words, one per line'**
  String get teamManageSensitiveWordsHint;

  /// No description provided for @teamManageJoinVerify.
  ///
  /// In en, this message translates to:
  /// **'Join request verification'**
  String get teamManageJoinVerify;

  /// No description provided for @teamManageInviteMembers.
  ///
  /// In en, this message translates to:
  /// **'Invite members'**
  String get teamManageInviteMembers;

  /// No description provided for @teamManageBeInvitedVerify.
  ///
  /// In en, this message translates to:
  /// **'Invitation approval'**
  String get teamManageBeInvitedVerify;

  /// No description provided for @teamManageUpdateProfilePermission.
  ///
  /// In en, this message translates to:
  /// **'Who can edit team profile'**
  String get teamManageUpdateProfilePermission;

  /// No description provided for @teamManageUpdating.
  ///
  /// In en, this message translates to:
  /// **'Updating...'**
  String get teamManageUpdating;

  /// No description provided for @teamManageForbidRecall.
  ///
  /// In en, this message translates to:
  /// **'Disable member recall'**
  String get teamManageForbidRecall;

  /// No description provided for @teamManageForbidAddFriend.
  ///
  /// In en, this message translates to:
  /// **'Disable members adding each other'**
  String get teamManageForbidAddFriend;

  /// No description provided for @teamManageTextOnly.
  ///
  /// In en, this message translates to:
  /// **'Text-only mode'**
  String get teamManageTextOnly;

  /// No description provided for @teamManageAnnouncePopup.
  ///
  /// In en, this message translates to:
  /// **'Announcement popup reminder'**
  String get teamManageAnnouncePopup;

  /// No description provided for @teamManageMuteAll.
  ///
  /// In en, this message translates to:
  /// **'Enable mute all'**
  String get teamManageMuteAll;

  /// No description provided for @teamManageSpeakInterval.
  ///
  /// In en, this message translates to:
  /// **'Message interval limit (s)'**
  String get teamManageSpeakInterval;

  /// No description provided for @teamManageVirtualMemberCount.
  ///
  /// In en, this message translates to:
  /// **'Virtual member count'**
  String get teamManageVirtualMemberCount;

  /// No description provided for @teamManageMemberLimit.
  ///
  /// In en, this message translates to:
  /// **'Team member limit'**
  String get teamManageMemberLimit;

  /// No description provided for @teamManageMemberLimitRangeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Team member limit must be between 3000 and 5000'**
  String get teamManageMemberLimitRangeInvalid;

  /// No description provided for @teamManageSpeakIntervalOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get teamManageSpeakIntervalOff;

  /// No description provided for @teamManageSpeakIntervalValue.
  ///
  /// In en, this message translates to:
  /// **'{seconds}s'**
  String teamManageSpeakIntervalValue(int seconds);

  /// No description provided for @teamManageMuteAllHint.
  ///
  /// In en, this message translates to:
  /// **'Only owners and managers can send messages after enabling.'**
  String get teamManageMuteAllHint;

  /// No description provided for @teamManageAddMuted.
  ///
  /// In en, this message translates to:
  /// **'Add muted members'**
  String get teamManageAddMuted;

  /// No description provided for @teamManageOptionAutoApprove.
  ///
  /// In en, this message translates to:
  /// **'Auto approve'**
  String get teamManageOptionAutoApprove;

  /// No description provided for @teamManageOptionAdminReview.
  ///
  /// In en, this message translates to:
  /// **'Admin approval'**
  String get teamManageOptionAdminReview;

  /// No description provided for @teamManageOptionRejectJoin.
  ///
  /// In en, this message translates to:
  /// **'Disable joining'**
  String get teamManageOptionRejectJoin;

  /// No description provided for @teamManageOptionAllInvite.
  ///
  /// In en, this message translates to:
  /// **'Anyone can invite'**
  String get teamManageOptionAllInvite;

  /// No description provided for @teamManageOptionAllEdit.
  ///
  /// In en, this message translates to:
  /// **'Anyone can edit'**
  String get teamManageOptionAllEdit;

  /// No description provided for @teamManageOptionOnlyManagers.
  ///
  /// In en, this message translates to:
  /// **'Owners and managers only'**
  String get teamManageOptionOnlyManagers;

  /// No description provided for @teamManageOptionNeedInviteeAgree.
  ///
  /// In en, this message translates to:
  /// **'Invitee approval required'**
  String get teamManageOptionNeedInviteeAgree;

  /// No description provided for @teamManageOptionNoInviteeAgree.
  ///
  /// In en, this message translates to:
  /// **'Invitee approval not required'**
  String get teamManageOptionNoInviteeAgree;

  /// No description provided for @teamManageOptionAllMention.
  ///
  /// In en, this message translates to:
  /// **'Anyone can @all'**
  String get teamManageOptionAllMention;

  /// No description provided for @teamManageOptionOnlyManagersMention.
  ///
  /// In en, this message translates to:
  /// **'Only owners and managers'**
  String get teamManageOptionOnlyManagersMention;

  /// No description provided for @teamManageOptionAutoPass.
  ///
  /// In en, this message translates to:
  /// **'Auto pass'**
  String get teamManageOptionAutoPass;

  /// No description provided for @teamManageOptionNeedMemberAgree.
  ///
  /// In en, this message translates to:
  /// **'Member approval required'**
  String get teamManageOptionNeedMemberAgree;

  /// No description provided for @teamManageEditButton.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get teamManageEditButton;

  /// No description provided for @teamId.
  ///
  /// In en, this message translates to:
  /// **'Team ID：{teamId}'**
  String teamId(String teamId);

  /// No description provided for @teamOwnerName.
  ///
  /// In en, this message translates to:
  /// **'Team Owner：{userName}'**
  String teamOwnerName(String userName);

  /// No description provided for @teamIntro.
  ///
  /// In en, this message translates to:
  /// **'Team Intro：{intro}'**
  String teamIntro(String intro);

  /// No description provided for @teamJoinApply.
  ///
  /// In en, this message translates to:
  /// **'Join Team'**
  String get teamJoinApply;

  /// No description provided for @teamChat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get teamChat;

  /// No description provided for @teamJoinApplicationHaveSent.
  ///
  /// In en, this message translates to:
  /// **'Application Have Sent'**
  String get teamJoinApplicationHaveSent;

  /// No description provided for @teamJoinApplicationSendError.
  ///
  /// In en, this message translates to:
  /// **'Application send error'**
  String get teamJoinApplicationSendError;

  /// No description provided for @teamMemberProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Member Info'**
  String get teamMemberProfileTitle;

  /// No description provided for @teamMemberProfileSendMessage.
  ///
  /// In en, this message translates to:
  /// **'Send Message'**
  String get teamMemberProfileSendMessage;

  /// No description provided for @teamMemberProfileTeamNick.
  ///
  /// In en, this message translates to:
  /// **'Group Nickname'**
  String get teamMemberProfileTeamNick;

  /// No description provided for @teamMemberProfileAccount.
  ///
  /// In en, this message translates to:
  /// **'ID'**
  String get teamMemberProfileAccount;

  /// No description provided for @teamMemberProfileJoinTime.
  ///
  /// In en, this message translates to:
  /// **'Join Time'**
  String get teamMemberProfileJoinTime;

  /// No description provided for @teamMemberProfileRole.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get teamMemberProfileRole;

  /// No description provided for @teamMemberProfileRoleMember.
  ///
  /// In en, this message translates to:
  /// **'Member'**
  String get teamMemberProfileRoleMember;

  /// No description provided for @teamMemberProfileMuteMember.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get teamMemberProfileMuteMember;

  /// No description provided for @teamMemberProfileNicknameUnset.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get teamMemberProfileNicknameUnset;

  /// No description provided for @teamMemberProfileManagerSet.
  ///
  /// In en, this message translates to:
  /// **'Set as Admin'**
  String get teamMemberProfileManagerSet;

  /// No description provided for @teamMemberProfileManagerUnset.
  ///
  /// In en, this message translates to:
  /// **'Remove Admin'**
  String get teamMemberProfileManagerUnset;

  /// No description provided for @teamMemberProfileNickname.
  ///
  /// In en, this message translates to:
  /// **'Nickname'**
  String get teamMemberProfileNickname;

  /// No description provided for @teamMemberProfileSignature.
  ///
  /// In en, this message translates to:
  /// **'Bio'**
  String get teamMemberProfileSignature;

  /// No description provided for @teamMemberProfileRemoveFromTeam.
  ///
  /// In en, this message translates to:
  /// **'Remove from group chat'**
  String get teamMemberProfileRemoveFromTeam;

  /// No description provided for @teamMemberProfileStickTop.
  ///
  /// In en, this message translates to:
  /// **'Pin chat'**
  String get teamMemberProfileStickTop;

  /// No description provided for @teamMemberProfileBlockUser.
  ///
  /// In en, this message translates to:
  /// **'Block user'**
  String get teamMemberProfileBlockUser;

  /// No description provided for @teamMemberProfileClearHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear chat history'**
  String get teamMemberProfileClearHistory;

  /// No description provided for @teamMemberProfileClearHistoryConfirm.
  ///
  /// In en, this message translates to:
  /// **'Clear this conversation\'s history?'**
  String get teamMemberProfileClearHistoryConfirm;

  /// No description provided for @teamMemberProfileClearHistorySuccess.
  ///
  /// In en, this message translates to:
  /// **'Chat history cleared'**
  String get teamMemberProfileClearHistorySuccess;

  /// No description provided for @teamMemberProfileClearHistoryFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to clear chat history'**
  String get teamMemberProfileClearHistoryFailed;

  /// No description provided for @teamMemberProfileDeleteFriend.
  ///
  /// In en, this message translates to:
  /// **'Delete friend'**
  String get teamMemberProfileDeleteFriend;

  /// No description provided for @teamMemberProfileDeleteFriendConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} from your contacts?'**
  String teamMemberProfileDeleteFriendConfirm(String name);

  /// No description provided for @teamMemberProfileDeleteFriendSuccess.
  ///
  /// In en, this message translates to:
  /// **'Friend removed'**
  String get teamMemberProfileDeleteFriendSuccess;

  /// No description provided for @teamMemberProfileNoConversation.
  ///
  /// In en, this message translates to:
  /// **'Conversation unavailable'**
  String get teamMemberProfileNoConversation;

  /// No description provided for @teamMemberProfileAddFriend.
  ///
  /// In en, this message translates to:
  /// **'Add Friend'**
  String get teamMemberProfileAddFriend;

  /// No description provided for @teamMemberProfileRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Request Sent'**
  String get teamMemberProfileRequestSent;

  /// No description provided for @teamMemberProfileFriendRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Friend request sent'**
  String get teamMemberProfileFriendRequestSent;

  /// No description provided for @teamMemberProfileRemark.
  ///
  /// In en, this message translates to:
  /// **'Remark'**
  String get teamMemberProfileRemark;

  /// No description provided for @teamMemberProfileAddFriendNoPermission.
  ///
  /// In en, this message translates to:
  /// **'No permission to add friend'**
  String get teamMemberProfileAddFriendNoPermission;

  /// No description provided for @teamMemberProfileRemarkLabel.
  ///
  /// In en, this message translates to:
  /// **'Remark: {name}'**
  String teamMemberProfileRemarkLabel(String name);

  /// No description provided for @teamMemberProfileNicknameLabel.
  ///
  /// In en, this message translates to:
  /// **'Nickname: {name}'**
  String teamMemberProfileNicknameLabel(String name);

  /// No description provided for @teamMemberProfileRequestAddFriend.
  ///
  /// In en, this message translates to:
  /// **'Request to add friend'**
  String get teamMemberProfileRequestAddFriend;

  /// No description provided for @teamMemberProfileDirectAddFriend.
  ///
  /// In en, this message translates to:
  /// **'Add friend directly'**
  String get teamMemberProfileDirectAddFriend;

  /// No description provided for @teamMemberSelectOnlyOne.
  ///
  /// In en, this message translates to:
  /// **'You can only select one member'**
  String get teamMemberSelectOnlyOne;

  /// No description provided for @teamMemberSelectMaxCount.
  ///
  /// In en, this message translates to:
  /// **'You can select up to {count} members'**
  String teamMemberSelectMaxCount(int count);

  /// No description provided for @teamAvatarUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Avatar upload failed'**
  String get teamAvatarUploadFailed;

  /// No description provided for @teamAvatarUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading avatar, please wait'**
  String get teamAvatarUploading;

  /// No description provided for @avatarEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit avatar'**
  String get avatarEditTitle;

  /// No description provided for @avatarEditDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get avatarEditDone;

  /// No description provided for @avatarEditFailed.
  ///
  /// In en, this message translates to:
  /// **'Image edit failed'**
  String get avatarEditFailed;

  /// No description provided for @avatarLowResolutionTip.
  ///
  /// In en, this message translates to:
  /// **'Image resolution is low; cropped result may be blurry. Please choose a higher-resolution image.'**
  String get avatarLowResolutionTip;

  /// No description provided for @teamUnmuteConfirmContent.
  ///
  /// In en, this message translates to:
  /// **'Do you want to lift the ban on {name}?'**
  String teamUnmuteConfirmContent(String name);

  /// No description provided for @teamRoleLabel.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get teamRoleLabel;

  /// No description provided for @teamJoinTeamTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Time of joining the group'**
  String get teamJoinTeamTimeLabel;
}

class _TeamKitClientLocalizationsDelegate
    extends LocalizationsDelegate<TeamKitClientLocalizations> {
  const _TeamKitClientLocalizationsDelegate();

  @override
  Future<TeamKitClientLocalizations> load(Locale locale) {
    return SynchronousFuture<TeamKitClientLocalizations>(
        lookupTeamKitClientLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'vi', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_TeamKitClientLocalizationsDelegate old) => false;
}

TeamKitClientLocalizations lookupTeamKitClientLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return TeamKitClientLocalizationsEn();
    case 'vi':
      return TeamKitClientLocalizationsVi();
    case 'zh':
      return TeamKitClientLocalizationsZh();
  }

  throw FlutterError(
      'TeamKitClientLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
