// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'chat_kit_client_localizations_en.dart';
import 'chat_kit_client_localizations_vi.dart';
import 'chat_kit_client_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of ChatKitClientLocalizations
/// returned by `ChatKitClientLocalizations.of(context)`.
///
/// Applications need to include `ChatKitClientLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'chat_localization/chat_kit_client_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: ChatKitClientLocalizations.localizationsDelegates,
///   supportedLocales: ChatKitClientLocalizations.supportedLocales,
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
/// be consistent with the languages listed in the ChatKitClientLocalizations.supportedLocales
/// property.
abstract class ChatKitClientLocalizations {
  ChatKitClientLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static ChatKitClientLocalizations? of(BuildContext context) {
    return Localizations.of<ChatKitClientLocalizations>(
        context, ChatKitClientLocalizations);
  }

  static const LocalizationsDelegate<ChatKitClientLocalizations> delegate =
      _ChatKitClientLocalizationsDelegate();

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

  /// No description provided for @chatMessageSendHint.
  ///
  /// In en, this message translates to:
  /// **'Send to {userName}'**
  String chatMessageSendHint(String userName);

  /// No description provided for @chatPressedToSpeak.
  ///
  /// In en, this message translates to:
  /// **'Pressed to speak'**
  String get chatPressedToSpeak;

  /// No description provided for @chatMessageVoiceIn.
  ///
  /// In en, this message translates to:
  /// **'Release to send, hold and swipe to an empty area to cancel'**
  String get chatMessageVoiceIn;

  /// No description provided for @chatMessagePickPhoto.
  ///
  /// In en, this message translates to:
  /// **'Pick photo'**
  String get chatMessagePickPhoto;

  /// No description provided for @chatMessagePickVideo.
  ///
  /// In en, this message translates to:
  /// **'Pick video'**
  String get chatMessagePickVideo;

  /// No description provided for @chatMessageMoreShoot.
  ///
  /// In en, this message translates to:
  /// **'Shooting'**
  String get chatMessageMoreShoot;

  /// No description provided for @chatMessageTakePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get chatMessageTakePhoto;

  /// No description provided for @chatMessageTakeVideo.
  ///
  /// In en, this message translates to:
  /// **'Take video'**
  String get chatMessageTakeVideo;

  /// No description provided for @chatMessageNonsupport.
  ///
  /// In en, this message translates to:
  /// **'Nonsupport message Type'**
  String get chatMessageNonsupport;

  /// No description provided for @chatMessageMoreFile.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get chatMessageMoreFile;

  /// No description provided for @chatMessageMoreTranslate.
  ///
  /// In en, this message translates to:
  /// **'Translate'**
  String get chatMessageMoreTranslate;

  /// No description provided for @chatTranslateTo.
  ///
  /// In en, this message translates to:
  /// **'Translate to'**
  String get chatTranslateTo;

  /// No description provided for @chatTranslateSure.
  ///
  /// In en, this message translates to:
  /// **'Translation'**
  String get chatTranslateSure;

  /// No description provided for @chatTranslating.
  ///
  /// In en, this message translates to:
  /// **'Translating...'**
  String get chatTranslating;

  /// No description provided for @chatTranslateUse.
  ///
  /// In en, this message translates to:
  /// **'Translate to'**
  String get chatTranslateUse;

  /// No description provided for @chatTranslateLanguageTitle.
  ///
  /// In en, this message translates to:
  /// **'Use↓'**
  String get chatTranslateLanguageTitle;

  /// No description provided for @chatTranslateChangeLanguage.
  ///
  /// In en, this message translates to:
  /// **'Change Translation Language'**
  String get chatTranslateChangeLanguage;

  /// No description provided for @chatMessageCancelTranslate.
  ///
  /// In en, this message translates to:
  /// **'Cancel Translation'**
  String get chatMessageCancelTranslate;

  /// No description provided for @chatMessageVoiceToText.
  ///
  /// In en, this message translates to:
  /// **'Voice To Text'**
  String get chatMessageVoiceToText;

  /// No description provided for @chatMessageCancelVoiceToText.
  ///
  /// In en, this message translates to:
  /// **'Cancel Voice To Text'**
  String get chatMessageCancelVoiceToText;

  /// No description provided for @chatMessageMoreLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get chatMessageMoreLocation;

  /// No description provided for @chatMessageAMapNotFound.
  ///
  /// In en, this message translates to:
  /// **'ALi Map not found'**
  String get chatMessageAMapNotFound;

  /// No description provided for @chatMessageTencentMapNotFound.
  ///
  /// In en, this message translates to:
  /// **'Tencent Map not found'**
  String get chatMessageTencentMapNotFound;

  /// No description provided for @chatMessageAMap.
  ///
  /// In en, this message translates to:
  /// **'ALi Map'**
  String get chatMessageAMap;

  /// No description provided for @chatMessageTencentMap.
  ///
  /// In en, this message translates to:
  /// **'Tencent Map'**
  String get chatMessageTencentMap;

  /// No description provided for @chatMessageUnknownType.
  ///
  /// In en, this message translates to:
  /// **'Unknown Type'**
  String get chatMessageUnknownType;

  /// No description provided for @chatMessageImageSave.
  ///
  /// In en, this message translates to:
  /// **'Image saved successfully'**
  String get chatMessageImageSave;

  /// No description provided for @chatMessageImageSaveFail.
  ///
  /// In en, this message translates to:
  /// **'Failed to save image'**
  String get chatMessageImageSaveFail;

  /// No description provided for @chatMessageVideoSave.
  ///
  /// In en, this message translates to:
  /// **'Video saved successfully'**
  String get chatMessageVideoSave;

  /// No description provided for @chatMessageVideoSaveFail.
  ///
  /// In en, this message translates to:
  /// **'Failed to save video'**
  String get chatMessageVideoSaveFail;

  /// No description provided for @chatMessageActionCopy.
  ///
  /// In en, this message translates to:
  /// **'copy'**
  String get chatMessageActionCopy;

  /// No description provided for @chatMessageActionCopyData.
  ///
  /// In en, this message translates to:
  /// **'Copy data'**
  String get chatMessageActionCopyData;

  /// No description provided for @chatMessageActionCopyText.
  ///
  /// In en, this message translates to:
  /// **'Copy text'**
  String get chatMessageActionCopyText;

  /// No description provided for @chatMessageActionCopyMoneyAnalysis.
  ///
  /// In en, this message translates to:
  /// **'Copy analysis data'**
  String get chatMessageActionCopyMoneyAnalysis;

  /// No description provided for @chatMessageCopyMoneyAnalysisSuccess.
  ///
  /// In en, this message translates to:
  /// **'Data copied'**
  String get chatMessageCopyMoneyAnalysisSuccess;

  /// No description provided for @chatMessageActionSave.
  ///
  /// In en, this message translates to:
  /// **'save'**
  String get chatMessageActionSave;

  /// No description provided for @chatMessageActionReply.
  ///
  /// In en, this message translates to:
  /// **'reply'**
  String get chatMessageActionReply;

  /// No description provided for @chatMessageActionEdit.
  ///
  /// In en, this message translates to:
  /// **'edit'**
  String get chatMessageActionEdit;

  /// No description provided for @chatMessageActionForward.
  ///
  /// In en, this message translates to:
  /// **'forward'**
  String get chatMessageActionForward;

  /// No description provided for @chatMessageActionPin.
  ///
  /// In en, this message translates to:
  /// **'pin'**
  String get chatMessageActionPin;

  /// No description provided for @chatMessageActionUnPin.
  ///
  /// In en, this message translates to:
  /// **'unPin'**
  String get chatMessageActionUnPin;

  /// No description provided for @chatMessageActionMultiSelect.
  ///
  /// In en, this message translates to:
  /// **'multiSelect'**
  String get chatMessageActionMultiSelect;

  /// No description provided for @chatMessageActionCollect.
  ///
  /// In en, this message translates to:
  /// **'collect'**
  String get chatMessageActionCollect;

  /// No description provided for @chatSearchLocateMessage.
  ///
  /// In en, this message translates to:
  /// **'Navigate to the chat'**
  String get chatSearchLocateMessage;

  /// No description provided for @chatMessageActionDelete.
  ///
  /// In en, this message translates to:
  /// **'delete'**
  String get chatMessageActionDelete;

  /// No description provided for @chatMessageActionRevoke.
  ///
  /// In en, this message translates to:
  /// **'revoke'**
  String get chatMessageActionRevoke;

  /// No description provided for @chatMessagePopSeen.
  ///
  /// In en, this message translates to:
  /// **'{count} Seen'**
  String chatMessagePopSeen(String count);

  /// No description provided for @chatMessagePopUnseen.
  ///
  /// In en, this message translates to:
  /// **'{count} Unseen'**
  String chatMessagePopUnseen(String count);

  /// No description provided for @chatMessageAckAllUnread.
  ///
  /// In en, this message translates to:
  /// **'All members unread'**
  String get chatMessageAckAllUnread;

  /// No description provided for @chatMessageAckAllRead.
  ///
  /// In en, this message translates to:
  /// **'All members read'**
  String get chatMessageAckAllRead;

  /// No description provided for @chatMessageAckReadCount.
  ///
  /// In en, this message translates to:
  /// **'{count} members read'**
  String chatMessageAckReadCount(int count);

  /// No description provided for @chatMessageCopySuccess.
  ///
  /// In en, this message translates to:
  /// **'Copy Success'**
  String get chatMessageCopySuccess;

  /// No description provided for @chatMessageCollectSuccess.
  ///
  /// In en, this message translates to:
  /// **'Collect Success'**
  String get chatMessageCollectSuccess;

  /// No description provided for @chatMessageDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this message?'**
  String get chatMessageDeleteConfirm;

  /// No description provided for @chatMessageRevokeConfirm.
  ///
  /// In en, this message translates to:
  /// **'Revoke this message?'**
  String get chatMessageRevokeConfirm;

  /// No description provided for @chatMessageHaveBeenRevokedOrDelete.
  ///
  /// In en, this message translates to:
  /// **'this message have been revoked or deleted'**
  String get chatMessageHaveBeenRevokedOrDelete;

  /// No description provided for @chatMessageRevokedOperatorTip.
  ///
  /// In en, this message translates to:
  /// **'{revoker} recalled {target}\'s {message}'**
  String chatMessageRevokedOperatorTip(
      String revoker, String target, String message);

  /// No description provided for @chatMessageRevokeSelfTip.
  ///
  /// In en, this message translates to:
  /// **'You recalled {message}'**
  String chatMessageRevokeSelfTip(String message);

  /// No description provided for @chatMessageRevokeUserTip.
  ///
  /// In en, this message translates to:
  /// **'{revoker} recalled {message}'**
  String chatMessageRevokeUserTip(String revoker, String message);

  /// No description provided for @chatMessageRevokedContentText.
  ///
  /// In en, this message translates to:
  /// **'a text message'**
  String get chatMessageRevokedContentText;

  /// No description provided for @chatMessageRevokedContentImage.
  ///
  /// In en, this message translates to:
  /// **'an image'**
  String get chatMessageRevokedContentImage;

  /// No description provided for @chatMessageRevokedContentAudio.
  ///
  /// In en, this message translates to:
  /// **'a voice message'**
  String get chatMessageRevokedContentAudio;

  /// No description provided for @chatMessageRevokedContentVideo.
  ///
  /// In en, this message translates to:
  /// **'a video'**
  String get chatMessageRevokedContentVideo;

  /// No description provided for @chatMessageRevokedContentFile.
  ///
  /// In en, this message translates to:
  /// **'a file'**
  String get chatMessageRevokedContentFile;

  /// No description provided for @chatMessageRevokedContentLocation.
  ///
  /// In en, this message translates to:
  /// **'a location'**
  String get chatMessageRevokedContentLocation;

  /// No description provided for @chatMessageRevokedContentCall.
  ///
  /// In en, this message translates to:
  /// **'a call'**
  String get chatMessageRevokedContentCall;

  /// No description provided for @chatMessageRevokedContentGeneric.
  ///
  /// In en, this message translates to:
  /// **'a message'**
  String get chatMessageRevokedContentGeneric;

  /// No description provided for @chatMessageRevokedContentSticker.
  ///
  /// In en, this message translates to:
  /// **'一个贴纸表情'**
  String get chatMessageRevokedContentSticker;

  /// No description provided for @chatMessagePinMessage.
  ///
  /// In en, this message translates to:
  /// **'Pined by {userName}，visible to both of you'**
  String chatMessagePinMessage(String userName);

  /// No description provided for @chatMessagePinMessageForTeam.
  ///
  /// In en, this message translates to:
  /// **'Pined by {userName}，visible to everyone'**
  String chatMessagePinMessageForTeam(String userName);

  /// No description provided for @chatMessageHaveBeenRevoked.
  ///
  /// In en, this message translates to:
  /// **'Message revoked'**
  String get chatMessageHaveBeenRevoked;

  /// No description provided for @chatMessageReedit.
  ///
  /// In en, this message translates to:
  /// **' Reedit >'**
  String get chatMessageReedit;

  /// No description provided for @chatMessageYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get chatMessageYou;

  /// No description provided for @chatMessageEditedHint.
  ///
  /// In en, this message translates to:
  /// **'{displayName} edited at {time}'**
  String chatMessageEditedHint(String displayName, String time);

  /// No description provided for @chatMessageEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit message'**
  String get chatMessageEditTitle;

  /// No description provided for @chatMessageEditOriginalContent.
  ///
  /// In en, this message translates to:
  /// **'The original content is shown here before editing'**
  String get chatMessageEditOriginalContent;

  /// No description provided for @chatMessageEditOriginalContentInInput.
  ///
  /// In en, this message translates to:
  /// **'The original content is shown below'**
  String get chatMessageEditOriginalContentInInput;

  /// No description provided for @chatMessageRevokeOverTime.
  ///
  /// In en, this message translates to:
  /// **'Over Time,Revoke failed'**
  String get chatMessageRevokeOverTime;

  /// No description provided for @chatMessageRevokeFailed.
  ///
  /// In en, this message translates to:
  /// **'Revoke failed'**
  String get chatMessageRevokeFailed;

  /// No description provided for @chatMessageReplySomeone.
  ///
  /// In en, this message translates to:
  /// **'Reply {content}'**
  String chatMessageReplySomeone(String content);

  /// No description provided for @chatMessageBriefImage.
  ///
  /// In en, this message translates to:
  /// **'[Image]'**
  String get chatMessageBriefImage;

  /// No description provided for @chatSendImageTitle.
  ///
  /// In en, this message translates to:
  /// **'Send Image'**
  String get chatSendImageTitle;

  /// No description provided for @chatImageCaptionHint.
  ///
  /// In en, this message translates to:
  /// **'Add a caption'**
  String get chatImageCaptionHint;

  /// No description provided for @chatMessageBriefAudio.
  ///
  /// In en, this message translates to:
  /// **'[Audio]'**
  String get chatMessageBriefAudio;

  /// No description provided for @chatMessageBriefVideo.
  ///
  /// In en, this message translates to:
  /// **'[Video]'**
  String get chatMessageBriefVideo;

  /// No description provided for @chatMessageBriefLocation.
  ///
  /// In en, this message translates to:
  /// **'[Location]'**
  String get chatMessageBriefLocation;

  /// No description provided for @chatMessageBriefFile.
  ///
  /// In en, this message translates to:
  /// **'[File]'**
  String get chatMessageBriefFile;

  /// No description provided for @chatMessageBriefCustom.
  ///
  /// In en, this message translates to:
  /// **'[Custom Message]'**
  String get chatMessageBriefCustom;

  /// No description provided for @chatMessageBriefChatHistory.
  ///
  /// In en, this message translates to:
  /// **'[Chat History]'**
  String get chatMessageBriefChatHistory;

  /// No description provided for @chatSetting.
  ///
  /// In en, this message translates to:
  /// **'Chat setting'**
  String get chatSetting;

  /// No description provided for @chatMessageSignal.
  ///
  /// In en, this message translates to:
  /// **'Pinned message'**
  String get chatMessageSignal;

  /// No description provided for @chatMessageOpenMessageNotice.
  ///
  /// In en, this message translates to:
  /// **'Open message notice'**
  String get chatMessageOpenMessageNotice;

  /// No description provided for @chatMessageSetTop.
  ///
  /// In en, this message translates to:
  /// **'Set session top'**
  String get chatMessageSetTop;

  /// No description provided for @chatMessageSetPin.
  ///
  /// In en, this message translates to:
  /// **'PIN'**
  String get chatMessageSetPin;

  /// No description provided for @chatMessageSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get chatMessageSend;

  /// No description provided for @chatAdviceTeamNotifyInvite.
  ///
  /// In en, this message translates to:
  /// **'{user} had invited {members} to join the team'**
  String chatAdviceTeamNotifyInvite(String user, String members);

  /// No description provided for @chatDiscussTeamNotifyInvite.
  ///
  /// In en, this message translates to:
  /// **'{user} invited {members} join discuss team'**
  String chatDiscussTeamNotifyInvite(String user, String members);

  /// No description provided for @chatDiscussTeamNotifyRemove.
  ///
  /// In en, this message translates to:
  /// **'{users} have been removed from discuss team'**
  String chatDiscussTeamNotifyRemove(String users);

  /// No description provided for @chatAdvancedTeamNotifyRemove.
  ///
  /// In en, this message translates to:
  /// **'{users} have been removed from team by {admin}'**
  String chatAdvancedTeamNotifyRemove(String users, String admin);

  /// No description provided for @chatDiscussTeamNotifyLeave.
  ///
  /// In en, this message translates to:
  /// **'{users}have left discuss team'**
  String chatDiscussTeamNotifyLeave(String users);

  /// No description provided for @chatAdvancedTeamNotifyLeave.
  ///
  /// In en, this message translates to:
  /// **'{user} had exited team'**
  String chatAdvancedTeamNotifyLeave(String user);

  /// No description provided for @chatTeamNotifyDismiss.
  ///
  /// In en, this message translates to:
  /// **'{users}dismissed team'**
  String chatTeamNotifyDismiss(String users);

  /// No description provided for @chatTeamNotifyManagerPass.
  ///
  /// In en, this message translates to:
  /// **'Manager accepted {members} team apply'**
  String chatTeamNotifyManagerPass(String members);

  /// No description provided for @chatTeamNotifyTransOwner.
  ///
  /// In en, this message translates to:
  /// **'{user} transfer owner to {members}'**
  String chatTeamNotifyTransOwner(String members, String user);

  /// No description provided for @chatTeamNotifyAddManager.
  ///
  /// In en, this message translates to:
  /// **'{member} set as manager'**
  String chatTeamNotifyAddManager(String member);

  /// No description provided for @chatTeamNotifyRemoveManager.
  ///
  /// In en, this message translates to:
  /// **'{member}remove from managers'**
  String chatTeamNotifyRemoveManager(String member);

  /// No description provided for @chatTeamNotifyAcceptInvite.
  ///
  /// In en, this message translates to:
  /// **'{user} accept {members}\'s invite and join'**
  String chatTeamNotifyAcceptInvite(String members, String user);

  /// No description provided for @chatTeamNotifyMute.
  ///
  /// In en, this message translates to:
  /// **'{user} muted by {admin}'**
  String chatTeamNotifyMute(String user, String admin);

  /// No description provided for @chatTeamNotifyUnMute.
  ///
  /// In en, this message translates to:
  /// **'{user} unmuted by {admin}'**
  String chatTeamNotifyUnMute(String user, String admin);

  /// No description provided for @chatMessageUnknownNotification.
  ///
  /// In en, this message translates to:
  /// **'Unknown Notification'**
  String get chatMessageUnknownNotification;

  /// No description provided for @chatTeamNotifyUpdateName.
  ///
  /// In en, this message translates to:
  /// **'{user} had updated team name:\"{name}\"'**
  String chatTeamNotifyUpdateName(String user, String name);

  /// No description provided for @chatTeamNotifyUpdateIntroduction.
  ///
  /// In en, this message translates to:
  /// **'{user} had updated team introduction'**
  String chatTeamNotifyUpdateIntroduction(String user);

  /// No description provided for @chatTeamNoticeUpdate.
  ///
  /// In en, this message translates to:
  /// **'team announcement update as {notice}'**
  String chatTeamNoticeUpdate(String notice);

  /// No description provided for @chatTeamVerifyUpdateAsNeedVerify.
  ///
  /// In en, this message translates to:
  /// **'{name} enabled group join approval'**
  String chatTeamVerifyUpdateAsNeedVerify(String name);

  /// No description provided for @chatTeamVerifyUpdateAsNeedNoVerify.
  ///
  /// In en, this message translates to:
  /// **'{name} disabled group join approval'**
  String chatTeamVerifyUpdateAsNeedNoVerify(String name);

  /// No description provided for @chatTeamInviteUpdateAsNeedVerify.
  ///
  /// In en, this message translates to:
  /// **'{name} enabled invitation approval for joining the group'**
  String chatTeamInviteUpdateAsNeedVerify(String name);

  /// No description provided for @chatTeamInviteUpdateAsNeedNoVerify.
  ///
  /// In en, this message translates to:
  /// **'{name} disabled invitation approval for joining the group'**
  String chatTeamInviteUpdateAsNeedNoVerify(String name);

  /// No description provided for @chatTeamVerifyUpdateAsDisallowAnyoneJoin.
  ///
  /// In en, this message translates to:
  /// **'update as disallow anyone join'**
  String get chatTeamVerifyUpdateAsDisallowAnyoneJoin;

  /// No description provided for @chatTeamNotifyUpdateExtension.
  ///
  /// In en, this message translates to:
  /// **'team extension update as {name}'**
  String chatTeamNotifyUpdateExtension(String name);

  /// No description provided for @chatTeamNotifyUpdateExtensionServer.
  ///
  /// In en, this message translates to:
  /// **'team extension (server) update as{name}'**
  String chatTeamNotifyUpdateExtensionServer(String name);

  /// No description provided for @chatTeamNotifyUpdateTeamAvatar.
  ///
  /// In en, this message translates to:
  /// **'{user} had updated team avatar'**
  String chatTeamNotifyUpdateTeamAvatar(String user);

  /// No description provided for @chatTeamInvitationPermissionUpdate.
  ///
  /// In en, this message translates to:
  /// **'{user} had updated team invite permission:\"{permission}\"'**
  String chatTeamInvitationPermissionUpdate(String user, String permission);

  /// No description provided for @chatTeamModifyResourcePermissionUpdate.
  ///
  /// In en, this message translates to:
  /// **'{user} had updated team resource permission: \"{permission}\"'**
  String chatTeamModifyResourcePermissionUpdate(String user, String permission);

  /// No description provided for @chatTeamInvitedIdVerifyPermissionUpdate.
  ///
  /// In en, this message translates to:
  /// **'team invited verify update as {permission}'**
  String chatTeamInvitedIdVerifyPermissionUpdate(String permission);

  /// No description provided for @chatTeamModifyExtensionPermissionUpdate.
  ///
  /// In en, this message translates to:
  /// **'team extension update permission as {permission}'**
  String chatTeamModifyExtensionPermissionUpdate(String permission);

  /// No description provided for @chatTeamAllMute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get chatTeamAllMute;

  /// No description provided for @chatTeamCancelAllMute.
  ///
  /// In en, this message translates to:
  /// **'cancel all mute'**
  String chatTeamCancelAllMute(String name);

  /// No description provided for @chatTeamFullMute.
  ///
  /// In en, this message translates to:
  /// **'mute all'**
  String chatTeamFullMute(String name);

  /// No description provided for @chatMuteNicknameForbiddenUser.
  ///
  /// In en, this message translates to:
  /// **'Your nickname contains sensitive words. Please rename before sending messages.'**
  String get chatMuteNicknameForbiddenUser;

  /// No description provided for @chatMuteNicknameForbiddenTeam.
  ///
  /// In en, this message translates to:
  /// **'Group name contains sensitive words. Please ask the owner to rename before sending messages.'**
  String get chatMuteNicknameForbiddenTeam;

  /// No description provided for @chatSensitiveContentForbidden.
  ///
  /// In en, this message translates to:
  /// **'Message contains sensitive words and could not be sent.'**
  String get chatSensitiveContentForbidden;

  /// No description provided for @chatMuteAllEnabled.
  ///
  /// In en, this message translates to:
  /// **'Group-wide mute is enabled'**
  String get chatMuteAllEnabled;

  /// No description provided for @chatMuteYouAreMuted.
  ///
  /// In en, this message translates to:
  /// **'You are muted'**
  String get chatMuteYouAreMuted;

  /// No description provided for @chatTeamUpdate.
  ///
  /// In en, this message translates to:
  /// **'team {key} updated as {value}'**
  String chatTeamUpdate(String key, String value);

  /// No description provided for @chatAvatarMuteMember.
  ///
  /// In en, this message translates to:
  /// **'Mute member'**
  String get chatAvatarMuteMember;

  /// No description provided for @chatAvatarUnmuteMember.
  ///
  /// In en, this message translates to:
  /// **'Unmute member'**
  String get chatAvatarUnmuteMember;

  /// No description provided for @chatAvatarViewHistory.
  ///
  /// In en, this message translates to:
  /// **'View history'**
  String get chatAvatarViewHistory;

  /// No description provided for @chatAvatarViewCloudHistory.
  ///
  /// In en, this message translates to:
  /// **'查看云端发言记录'**
  String get chatAvatarViewCloudHistory;

  /// No description provided for @chatAvatarRemoveMember.
  ///
  /// In en, this message translates to:
  /// **'Remove from group'**
  String get chatAvatarRemoveMember;

  /// No description provided for @chatAvatarRemoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove this member from the chat?'**
  String get chatAvatarRemoveConfirm;

  /// No description provided for @chatAvatarRemoveRecent50Messages.
  ///
  /// In en, this message translates to:
  /// **'Also delete this member\'s latest 50 messages'**
  String get chatAvatarRemoveRecent50Messages;

  /// No description provided for @chatAvatarDeleteAllMessages.
  ///
  /// In en, this message translates to:
  /// **'Delete all messages from this person'**
  String get chatAvatarDeleteAllMessages;

  /// No description provided for @chatAvatarRevokeAllMessages.
  ///
  /// In en, this message translates to:
  /// **'Recall this person's last 10 messages'**
  String get chatAvatarRevokeAllMessages;

  /// No description provided for @chatAvatarDeleteAllMessagesConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete all messages this person sent in this group?'**
  String get chatAvatarDeleteAllMessagesConfirm;

  /// No description provided for @chatAvatarRevokeAllMessagesConfirm.
  ///
  /// In en, this message translates to:
  /// **'Recall this person's last 10 messages in this group?'**
  String get chatAvatarRevokeAllMessagesConfirm;

  /// No description provided for @chatAvatarMemberMessagesProcessing.
  ///
  /// In en, this message translates to:
  /// **'Processing messages...'**
  String get chatAvatarMemberMessagesProcessing;

  /// No description provided for @chatAvatarMemberMessagesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No messages to process'**
  String get chatAvatarMemberMessagesEmpty;

  /// No description provided for @chatAvatarDeleteMessagesSuccess.
  ///
  /// In en, this message translates to:
  /// **'Deleted this person\'s messages'**
  String get chatAvatarDeleteMessagesSuccess;

  /// No description provided for @chatAvatarDeleteMessagesFallback.
  ///
  /// In en, this message translates to:
  /// **'Messages that failed to delete were recalled'**
  String get chatAvatarDeleteMessagesFallback;

  /// No description provided for @chatAvatarDeleteMessagesRevoked.
  ///
  /// In en, this message translates to:
  /// **'Delete failed, recalled instead'**
  String get chatAvatarDeleteMessagesRevoked;

  /// No description provided for @chatAvatarDeleteMessagesPartial.
  ///
  /// In en, this message translates to:
  /// **'Processed some of this person\'s messages'**
  String get chatAvatarDeleteMessagesPartial;

  /// No description provided for @chatAvatarDeleteMessagesFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete messages'**
  String get chatAvatarDeleteMessagesFailed;

  /// No description provided for @chatAvatarRevokeMessagesSuccess.
  ///
  /// In en, this message translates to:
  /// **'Recalled this person\'s messages'**
  String get chatAvatarRevokeMessagesSuccess;

  /// No description provided for @chatAvatarRevokeMessagesPartial.
  ///
  /// In en, this message translates to:
  /// **'Recalled some of this person\'s messages'**
  String get chatAvatarRevokeMessagesPartial;

  /// No description provided for @chatAvatarRevokeMessagesFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to recall messages'**
  String get chatAvatarRevokeMessagesFailed;

  /// No description provided for @messageSearchTitle.
  ///
  /// In en, this message translates to:
  /// **'Search History'**
  String get messageSearchTitle;

  /// No description provided for @messageSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search chat content'**
  String get messageSearchHint;

  /// No description provided for @searchTeamMember.
  ///
  /// In en, this message translates to:
  /// **'搜索群成员'**
  String get searchTeamMember;

  /// No description provided for @messageSearchEmpty.
  ///
  /// In en, this message translates to:
  /// **'No chat history'**
  String get messageSearchEmpty;

  /// Label for the quick entry that opens the team member selector
  ///
  /// In en, this message translates to:
  /// **'Group members'**
  String get messageSearchEntryMember;

  /// Quick entry for jumping to messages of a specific day
  ///
  /// In en, this message translates to:
  /// **'By date'**
  String get messageSearchEntryDate;

  /// Quick entry for browsing images and videos
  ///
  /// In en, this message translates to:
  /// **'Images & videos'**
  String get messageSearchEntryMedia;

  /// Quick entry for viewing shared user cards
  ///
  /// In en, this message translates to:
  /// **'Business cards'**
  String get messageSearchEntryUserCard;

  /// Quick entry for viewing sticker messages
  ///
  /// In en, this message translates to:
  /// **'Stickers'**
  String get messageSearchEntrySticker;

  /// Title for the message list when searching by group member
  ///
  /// In en, this message translates to:
  /// **'Find by member'**
  String get messageSearchResultMember;

  /// Title for the message list when filtering by a specific date
  ///
  /// In en, this message translates to:
  /// **'Find by date'**
  String get messageSearchResultDate;

  /// Title for the message list when browsing image and video messages
  ///
  /// In en, this message translates to:
  /// **'Find image/video messages'**
  String get messageSearchResultMedia;

  /// Title for the message list when browsing business card messages
  ///
  /// In en, this message translates to:
  /// **'Find business card messages'**
  String get messageSearchResultUserCard;

  /// Title for the message list when browsing sticker messages
  ///
  /// In en, this message translates to:
  /// **'Find sticker messages'**
  String get messageSearchResultSticker;

  /// No description provided for @historyImageTitle.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get historyImageTitle;

  /// No description provided for @historyNoRelatedMessages.
  ///
  /// In en, this message translates to:
  /// **'No related messages'**
  String get historyNoRelatedMessages;

  /// No description provided for @historyNoMoreMessages.
  ///
  /// In en, this message translates to:
  /// **'No more messages'**
  String get historyNoMoreMessages;

  /// No description provided for @historyCustomMessageFallback.
  ///
  /// In en, this message translates to:
  /// **'[Custom message]'**
  String get historyCustomMessageFallback;

  /// No description provided for @dateSearchPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Search by date'**
  String get dateSearchPickerTitle;

  /// No description provided for @dateSearchPickerDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get dateSearchPickerDone;

  /// No description provided for @dateSearchPickerToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get dateSearchPickerToday;

  /// No description provided for @dateSearchPickerLast7Days.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get dateSearchPickerLast7Days;

  /// No description provided for @dateSearchPickerLast30Days.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get dateSearchPickerLast30Days;

  /// No description provided for @messageForwardToP2p.
  ///
  /// In en, this message translates to:
  /// **'Forward to person'**
  String get messageForwardToP2p;

  /// No description provided for @messageForwardToTeam.
  ///
  /// In en, this message translates to:
  /// **'Forward to team'**
  String get messageForwardToTeam;

  /// No description provided for @messageForwardTo.
  ///
  /// In en, this message translates to:
  /// **'Send to'**
  String get messageForwardTo;

  /// No description provided for @messageCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get messageCancel;

  /// No description provided for @messageForwardMessageTips.
  ///
  /// In en, this message translates to:
  /// **'[Forward]{user} message'**
  String messageForwardMessageTips(String user);

  /// No description provided for @messageReadStatus.
  ///
  /// In en, this message translates to:
  /// **'Message read status'**
  String get messageReadStatus;

  /// No description provided for @messageReadLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get messageReadLoading;

  /// No description provided for @messageReadLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load'**
  String get messageReadLoadFailed;

  /// No description provided for @messageReadDetailBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get messageReadDetailBack;

  /// No description provided for @messageReadWithNumber.
  ///
  /// In en, this message translates to:
  /// **'Read ({num})'**
  String messageReadWithNumber(String num);

  /// No description provided for @messageUnreadWithNumber.
  ///
  /// In en, this message translates to:
  /// **'Unread ({num})'**
  String messageUnreadWithNumber(String num);

  /// No description provided for @messageAllRead.
  ///
  /// In en, this message translates to:
  /// **'All member have read'**
  String get messageAllRead;

  /// No description provided for @messageAllUnread.
  ///
  /// In en, this message translates to:
  /// **'All member unread'**
  String get messageAllUnread;

  /// No description provided for @chatIsTyping.
  ///
  /// In en, this message translates to:
  /// **'Is Typing'**
  String get chatIsTyping;

  /// No description provided for @chatMessageAitContactTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a reminder'**
  String get chatMessageAitContactTitle;

  /// No description provided for @chatAitMemberEmpty.
  ///
  /// In en, this message translates to:
  /// **'No matching members'**
  String get chatAitMemberEmpty;

  /// No description provided for @chatTeamAitAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get chatTeamAitAll;

  /// No description provided for @chatMessageFileSizeOverLimit.
  ///
  /// In en, this message translates to:
  /// **'Oops! File size limit {size}M.'**
  String chatMessageFileSizeOverLimit(String size);

  /// No description provided for @chatTeamPermissionInviteAll.
  ///
  /// In en, this message translates to:
  /// **'all'**
  String get chatTeamPermissionInviteAll;

  /// No description provided for @chatTeamPermissionInviteOnlyOwner.
  ///
  /// In en, this message translates to:
  /// **'owner'**
  String get chatTeamPermissionInviteOnlyOwner;

  /// No description provided for @chatTeamPermissionUpdateAll.
  ///
  /// In en, this message translates to:
  /// **'all'**
  String get chatTeamPermissionUpdateAll;

  /// No description provided for @chatTeamPermissionUpdateOnlyOwner.
  ///
  /// In en, this message translates to:
  /// **'owner'**
  String get chatTeamPermissionUpdateOnlyOwner;

  /// No description provided for @microphoneDeniedTips.
  ///
  /// In en, this message translates to:
  /// **'Please give your phone micro permission'**
  String get microphoneDeniedTips;

  /// No description provided for @locationDeniedTips.
  ///
  /// In en, this message translates to:
  /// **'Please give your location permission'**
  String get locationDeniedTips;

  /// No description provided for @chatSpeakTooShort.
  ///
  /// In en, this message translates to:
  /// **'Talk too short'**
  String get chatSpeakTooShort;

  /// No description provided for @chatTeamBeRemovedTitle.
  ///
  /// In en, this message translates to:
  /// **'Tip'**
  String get chatTeamBeRemovedTitle;

  /// No description provided for @chatTeamBeRemovedContent.
  ///
  /// In en, this message translates to:
  /// **'This group is disbanded'**
  String get chatTeamBeRemovedContent;

  /// No description provided for @chatMessageSendFailedByBlackList.
  ///
  /// In en, this message translates to:
  /// **'Send failed, you are in the blacklist'**
  String get chatMessageSendFailedByBlackList;

  /// No description provided for @chatHaveNoPinMessage.
  ///
  /// In en, this message translates to:
  /// **'No pinned message'**
  String get chatHaveNoPinMessage;

  /// No description provided for @chatPinnedMessageTitle.
  ///
  /// In en, this message translates to:
  /// **'Pinned messages'**
  String get chatPinnedMessageTitle;

  /// No description provided for @chatMessageMergeForward.
  ///
  /// In en, this message translates to:
  /// **'Merge Forward'**
  String get chatMessageMergeForward;

  /// No description provided for @chatMessageItemsForward.
  ///
  /// In en, this message translates to:
  /// **'Items Forward'**
  String get chatMessageItemsForward;

  /// No description provided for @chatMessageMergedTitle.
  ///
  /// In en, this message translates to:
  /// **'{user}History Message'**
  String chatMessageMergedTitle(String user);

  /// No description provided for @chatMessageChatHistory.
  ///
  /// In en, this message translates to:
  /// **'Chat History'**
  String get chatMessageChatHistory;

  /// No description provided for @chatMessagePostScript.
  ///
  /// In en, this message translates to:
  /// **'Post Script'**
  String get chatMessagePostScript;

  /// No description provided for @chatMessageMergeMessageError.
  ///
  /// In en, this message translates to:
  /// **'System Error，Forward Error'**
  String get chatMessageMergeMessageError;

  /// No description provided for @chatMessageInputTitle.
  ///
  /// In en, this message translates to:
  /// **'Input Title'**
  String get chatMessageInputTitle;

  /// No description provided for @chatMessageNotSupportEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Not support empty message'**
  String get chatMessageNotSupportEmptyMessage;

  /// No description provided for @chatSpeakIntervalCountdown.
  ///
  /// In en, this message translates to:
  /// **'You can send again in {seconds}s'**
  String chatSpeakIntervalCountdown(int seconds);

  /// No description provided for @chatMessageMergedForwardLimitOut.
  ///
  /// In en, this message translates to:
  /// **'Merge message limit{number}'**
  String chatMessageMergedForwardLimitOut(String number);

  /// No description provided for @chatMessageForwardOneByOneLimitOut.
  ///
  /// In en, this message translates to:
  /// **'Forward message one by one limit{number}'**
  String chatMessageForwardOneByOneLimitOut(String number);

  /// No description provided for @messageForwardMessageOneByOneTips.
  ///
  /// In en, this message translates to:
  /// **'[Forward One by One]{user}Chat History'**
  String messageForwardMessageOneByOneTips(String user);

  /// No description provided for @messageForwardMessageMergedTips.
  ///
  /// In en, this message translates to:
  /// **'[Merged Forward]{user}Chat History'**
  String messageForwardMessageMergedTips(String user);

  /// No description provided for @chatMessageHaveMessageCantForward.
  ///
  /// In en, this message translates to:
  /// **'There are messages that cannot be forwarded'**
  String get chatMessageHaveMessageCantForward;

  /// No description provided for @chatMessageInfoError.
  ///
  /// In en, this message translates to:
  /// **'Message info error'**
  String get chatMessageInfoError;

  /// No description provided for @chatMessageMergeDepthOut.
  ///
  /// In en, this message translates to:
  /// **'The message exceeds the merging limit and cannot be forwarded as is. Should it be sent without merging?'**
  String get chatMessageMergeDepthOut;

  /// No description provided for @chatMessageExitMessageCannotForward.
  ///
  /// In en, this message translates to:
  /// **'Exit message cannot be forwarded'**
  String get chatMessageExitMessageCannotForward;

  /// No description provided for @chatTeamPermissionInviteOnlyOwnerAndManagers.
  ///
  /// In en, this message translates to:
  /// **'Owner and managers'**
  String get chatTeamPermissionInviteOnlyOwnerAndManagers;

  /// No description provided for @chatTeamPermissionUpdateOnlyOwnerAndManagers.
  ///
  /// In en, this message translates to:
  /// **'Owner and managers'**
  String get chatTeamPermissionUpdateOnlyOwnerAndManagers;

  /// No description provided for @chatTeamHaveBeenKick.
  ///
  /// In en, this message translates to:
  /// **'You have been kicked'**
  String get chatTeamHaveBeenKick;

  /// No description provided for @chatMessageHaveCannotForwardMessages.
  ///
  /// In en, this message translates to:
  /// **'There are messages that cannot be forwarded'**
  String get chatMessageHaveCannotForwardMessages;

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

  /// No description provided for @chatMessagePinLimitTips.
  ///
  /// In en, this message translates to:
  /// **'Number of pin reaches the limit.'**
  String get chatMessagePinLimitTips;

  /// No description provided for @chatMessageRemovedTip.
  ///
  /// In en, this message translates to:
  /// **'The message was removed.'**
  String get chatMessageRemovedTip;

  /// No description provided for @chatAiSearchError.
  ///
  /// In en, this message translates to:
  /// **'AI error'**
  String get chatAiSearchError;

  /// No description provided for @chatAiMessageTypeUnsupport.
  ///
  /// In en, this message translates to:
  /// **'Unsupported format'**
  String get chatAiMessageTypeUnsupport;

  /// No description provided for @chatAiErrorUserNotExist.
  ///
  /// In en, this message translates to:
  /// **'User does not exist'**
  String get chatAiErrorUserNotExist;

  /// No description provided for @chatAiErrorFailedRequestToTheLlm.
  ///
  /// In en, this message translates to:
  /// **'Failed request to the language model'**
  String get chatAiErrorFailedRequestToTheLlm;

  /// No description provided for @chatAiErrorAiMessagesFunctionDisabled.
  ///
  /// In en, this message translates to:
  /// **'AI messaging function not enabled'**
  String get chatAiErrorAiMessagesFunctionDisabled;

  /// No description provided for @chatAiErrorUserBanned.
  ///
  /// In en, this message translates to:
  /// **'User banned'**
  String get chatAiErrorUserBanned;

  /// No description provided for @chatAiErrorUserChatBanned.
  ///
  /// In en, this message translates to:
  /// **'User chat banned'**
  String get chatAiErrorUserChatBanned;

  /// No description provided for @chatAiErrorMessageHitAntispam.
  ///
  /// In en, this message translates to:
  /// **'Message hit anti-spam'**
  String get chatAiErrorMessageHitAntispam;

  /// No description provided for @chatAiErrorNotAnAiAccount.
  ///
  /// In en, this message translates to:
  /// **'Not an AI account'**
  String get chatAiErrorNotAnAiAccount;

  /// No description provided for @chatAiErrorTeamMemberNotExist.
  ///
  /// In en, this message translates to:
  /// **'Team member does not exist'**
  String get chatAiErrorTeamMemberNotExist;

  /// No description provided for @chatAiErrorTeamNormalMemberChatBanned.
  ///
  /// In en, this message translates to:
  /// **'Team normal member chat banned'**
  String get chatAiErrorTeamNormalMemberChatBanned;

  /// No description provided for @chatAiErrorTeamMemberChatBanned.
  ///
  /// In en, this message translates to:
  /// **'Team member chat banned'**
  String get chatAiErrorTeamMemberChatBanned;

  /// No description provided for @chatAiErrorCannotBlocklistAnAiAccount.
  ///
  /// In en, this message translates to:
  /// **'Cannot blocklist an AI account'**
  String get chatAiErrorCannotBlocklistAnAiAccount;

  /// No description provided for @chatAiErrorRateLimitExceeded.
  ///
  /// In en, this message translates to:
  /// **'Rate limit exceeded'**
  String get chatAiErrorRateLimitExceeded;

  /// No description provided for @chatAiErrorParameter.
  ///
  /// In en, this message translates to:
  /// **'Parameter error'**
  String get chatAiErrorParameter;

  /// No description provided for @chatUserOnline.
  ///
  /// In en, this message translates to:
  /// **'[Online]'**
  String get chatUserOnline;

  /// No description provided for @chatUserOffline.
  ///
  /// In en, this message translates to:
  /// **'[Offline]'**
  String get chatUserOffline;

  /// No description provided for @chatUserLastOnline.
  ///
  /// In en, this message translates to:
  /// **'Last online: {time}'**
  String chatUserLastOnline(String time);

  /// No description provided for @chatAnnouncementTitle.
  ///
  /// In en, this message translates to:
  /// **'Group announcement'**
  String get chatAnnouncementTitle;

  /// No description provided for @chatAnnouncementIKnow.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get chatAnnouncementIKnow;

  /// No description provided for @chatSystemSecuritySettings.
  ///
  /// In en, this message translates to:
  /// **'Security settings'**
  String get chatSystemSecuritySettings;

  /// No description provided for @chatSystemOnlineDevices.
  ///
  /// In en, this message translates to:
  /// **'Online devices'**
  String get chatSystemOnlineDevices;

  /// No description provided for @forwardSelect.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get forwardSelect;

  /// No description provided for @multiSelect.
  ///
  /// In en, this message translates to:
  /// **'Multi-Select'**
  String get multiSelect;

  /// No description provided for @forwardSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get forwardSearch;

  /// No description provided for @forwardRecentForward.
  ///
  /// In en, this message translates to:
  /// **'Recent Forward'**
  String get forwardRecentForward;

  /// No description provided for @forwardRecentConversation.
  ///
  /// In en, this message translates to:
  /// **'Recent Chat'**
  String get forwardRecentConversation;

  /// No description provided for @forwardMyFriends.
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get forwardMyFriends;

  /// No description provided for @forwardTeam.
  ///
  /// In en, this message translates to:
  /// **'Teams'**
  String get forwardTeam;

  /// No description provided for @forwardConversationEmpty.
  ///
  /// In en, this message translates to:
  /// **'No Conversation'**
  String get forwardConversationEmpty;

  /// No description provided for @forwardContactEmpty.
  ///
  /// In en, this message translates to:
  /// **'No Friend'**
  String get forwardContactEmpty;

  /// No description provided for @forwardTeamEmpty.
  ///
  /// In en, this message translates to:
  /// **'No Team'**
  String get forwardTeamEmpty;

  /// No description provided for @forwardSelectedTitle.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get forwardSelectedTitle;

  /// No description provided for @messageSure.
  ///
  /// In en, this message translates to:
  /// **'Sure'**
  String get messageSure;

  /// No description provided for @chatNewMessagesBelow.
  ///
  /// In en, this message translates to:
  /// **'New messages below'**
  String get chatNewMessagesBelow;

  /// No description provided for @chatMessageCallError.
  ///
  /// In en, this message translates to:
  /// **'Call Error'**
  String get chatMessageCallError;

  /// No description provided for @chatMessageCopyNumber.
  ///
  /// In en, this message translates to:
  /// **'Copy Number'**
  String get chatMessageCopyNumber;

  /// No description provided for @chatMessageCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get chatMessageCall;

  /// No description provided for @messagePhoneCallTips.
  ///
  /// In en, this message translates to:
  /// **'{number} Maybe a phone number,you can'**
  String messagePhoneCallTips(String number);

  /// No description provided for @searchResultEmpty.
  ///
  /// In en, this message translates to:
  /// **'Have no result for {keyword}'**
  String searchResultEmpty(String keyword);

  /// No description provided for @chatSearchNoMembers.
  ///
  /// In en, this message translates to:
  /// **'No members'**
  String get chatSearchNoMembers;

  /// No description provided for @chatSearchRoleOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get chatSearchRoleOwner;

  /// No description provided for @chatSearchRoleManager.
  ///
  /// In en, this message translates to:
  /// **'Manager'**
  String get chatSearchRoleManager;

  /// No description provided for @chatLastLoginInfo.
  ///
  /// In en, this message translates to:
  /// **'Last login IP: {location}'**
  String chatLastLoginInfo(String location);

  /// No description provided for @chatAvatarAt.
  ///
  /// In en, this message translates to:
  /// **'@them'**
  String get chatAvatarAt;

  /// No description provided for @chatMessageNameCard.
  ///
  /// In en, this message translates to:
  /// **'Name card'**
  String get chatMessageNameCard;

  /// No description provided for @maxSelectConversationLimit.
  ///
  /// In en, this message translates to:
  /// **'Can not select more than {number} chats'**
  String maxSelectConversationLimit(String number);

  /// No description provided for @webConnectError.
  ///
  /// In en, this message translates to:
  /// **'Web view loading error'**
  String get webConnectError;

  /// No description provided for @chatMessageCallFile.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get chatMessageCallFile;

  /// No description provided for @chatMessageVideoCallAction.
  ///
  /// In en, this message translates to:
  /// **'Video Call'**
  String get chatMessageVideoCallAction;

  /// No description provided for @chatMessageAudioCallAction.
  ///
  /// In en, this message translates to:
  /// **'Voice Call'**
  String get chatMessageAudioCallAction;

  /// No description provided for @chatMessageBriefVideoCall.
  ///
  /// In en, this message translates to:
  /// **'[Video Call]'**
  String get chatMessageBriefVideoCall;

  /// No description provided for @chatMessageBriefAudioCall.
  ///
  /// In en, this message translates to:
  /// **'[Voice Call]'**
  String get chatMessageBriefAudioCall;

  /// No description provided for @chatMessageAudioCallText.
  ///
  /// In en, this message translates to:
  /// **'[Voice Call]'**
  String get chatMessageAudioCallText;

  /// No description provided for @chatMessageVideoCallText.
  ///
  /// In en, this message translates to:
  /// **'[Video Call]'**
  String get chatMessageVideoCallText;

  /// No description provided for @chatMessageCallCancel.
  ///
  /// In en, this message translates to:
  /// **'Canceled'**
  String get chatMessageCallCancel;

  /// No description provided for @chatMessageCallRefused.
  ///
  /// In en, this message translates to:
  /// **'Refused'**
  String get chatMessageCallRefused;

  /// No description provided for @chatMessageCallTimeout.
  ///
  /// In en, this message translates to:
  /// **'Time Out'**
  String get chatMessageCallTimeout;

  /// No description provided for @chatMessageCallBusy.
  ///
  /// In en, this message translates to:
  /// **'Busy'**
  String get chatMessageCallBusy;

  /// No description provided for @chatMessageCallCompleted.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get chatMessageCallCompleted;

  /// No description provided for @chatVoiceFromSpeaker.
  ///
  /// In en, this message translates to:
  /// **'turn on speaker'**
  String get chatVoiceFromSpeaker;

  /// No description provided for @chatVoiceFromEarSpeaker.
  ///
  /// In en, this message translates to:
  /// **'turn off speaker'**
  String get chatVoiceFromEarSpeaker;

  /// No description provided for @chatVoiceFromSpeakerTips.
  ///
  /// In en, this message translates to:
  /// **'turn on speaker'**
  String get chatVoiceFromSpeakerTips;

  /// No description provided for @chatVoiceFromEarSpeakerTips.
  ///
  /// In en, this message translates to:
  /// **'Switched to ear speaker，Move phone to ear to hear audio'**
  String get chatVoiceFromEarSpeakerTips;

  /// No description provided for @chatBeenBlockByOthers.
  ///
  /// In en, this message translates to:
  /// **'You have been blocked.'**
  String get chatBeenBlockByOthers;

  /// No description provided for @chatPermissionDeniedTitle.
  ///
  /// In en, this message translates to:
  /// **'Permission Denied'**
  String get chatPermissionDeniedTitle;

  /// No description provided for @chatPermissionGoSetting.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get chatPermissionGoSetting;

  /// No description provided for @chatPermissionSystemCheck.
  ///
  /// In en, this message translates to:
  /// **'Failed to get permission. Please go to system settings to grant it.'**
  String get chatPermissionSystemCheck;

  /// No description provided for @permissionCameraTitle.
  ///
  /// In en, this message translates to:
  /// **'The camera is used for'**
  String get permissionCameraTitle;

  /// No description provided for @permissionCameraContent.
  ///
  /// In en, this message translates to:
  /// **'Photo-taking, video records, video calls, ...'**
  String get permissionCameraContent;

  /// No description provided for @permissionStorageTitle.
  ///
  /// In en, this message translates to:
  /// **'The storage is used for'**
  String get permissionStorageTitle;

  /// No description provided for @permissionStorageContent.
  ///
  /// In en, this message translates to:
  /// **'Files, photos, videos, ...'**
  String get permissionStorageContent;

  /// No description provided for @permissionAudioTitle.
  ///
  /// In en, this message translates to:
  /// **'The micro is used for'**
  String get permissionAudioTitle;

  /// No description provided for @permissionAudioContent.
  ///
  /// In en, this message translates to:
  /// **'Voice records, voice calls, ...'**
  String get permissionAudioContent;

  /// No description provided for @chatMessageDesktopHint.
  ///
  /// In en, this message translates to:
  /// **'Press \"Enter\" to send, and \"Shift + Enter\" to create a newline.'**
  String get chatMessageDesktopHint;

  /// No description provided for @chatMessageSendAction.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get chatMessageSendAction;

  /// No description provided for @groupQuickSearch.
  ///
  /// In en, this message translates to:
  /// **'Quickly search chat content'**
  String get groupQuickSearch;

  /// No description provided for @stickerMessageType.
  ///
  /// In en, this message translates to:
  /// **'[Sticker emoji]'**
  String get stickerMessageType;

  /// No description provided for @nameCardMessageType.
  ///
  /// In en, this message translates to:
  /// **'[business card]'**
  String get nameCardMessageType;

  /// No description provided for @bottomInputTooltipSticker.
  ///
  /// In en, this message translates to:
  /// **'Emoji'**
  String get bottomInputTooltipSticker;

  /// No description provided for @bottomInputTooltipImage.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get bottomInputTooltipImage;

  /// No description provided for @bottomInputTooltipAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get bottomInputTooltipAudio;

  /// No description provided for @bottomInputTooltipVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get bottomInputTooltipVideo;

  /// No description provided for @bottomInputTooltipNamecard.
  ///
  /// In en, this message translates to:
  /// **'Namecard'**
  String get bottomInputTooltipNamecard;

  /// No description provided for @bottomInputAttachmentAlbum.
  ///
  /// In en, this message translates to:
  /// **'Album'**
  String get bottomInputAttachmentAlbum;

  /// No description provided for @chatTextOnlyModeToast.
  ///
  /// In en, this message translates to:
  /// **'Only text messages can be sent now'**
  String get chatTextOnlyModeToast;

  /// No description provided for @chatQuickReplyMultiSendTip.
  ///
  /// In en, this message translates to:
  /// **'Double-tap to send multiple quick replies'**
  String get chatQuickReplyMultiSendTip;

  /// No description provided for @chatQuickReplyImageAutofillUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Image quick replies do not support auto-fill'**
  String get chatQuickReplyImageAutofillUnsupported;

  /// No description provided for @chatQuickReplyImageInvalidPath.
  ///
  /// In en, this message translates to:
  /// **'Invalid image path, failed to send'**
  String get chatQuickReplyImageInvalidPath;

  /// No description provided for @chatQuickReplyImageMissing.
  ///
  /// In en, this message translates to:
  /// **'Image does not exist or was deleted, failed to send'**
  String get chatQuickReplyImageMissing;

  /// No description provided for @chatQuickReplyImageSendFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to send image, please try again later'**
  String get chatQuickReplyImageSendFailed;

  /// No description provided for @chatAitSectionOwnerAndManagers.
  ///
  /// In en, this message translates to:
  /// **'Owners & managers'**
  String get chatAitSectionOwnerAndManagers;

  /// No description provided for @chatAitSectionMembers.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get chatAitSectionMembers;

  /// No description provided for @chatUserCardId.
  ///
  /// In en, this message translates to:
  /// **'ID: {id}'**
  String chatUserCardId(String id);

  /// No description provided for @chatRoleOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get chatRoleOwner;

  /// No description provided for @chatRoleManager.
  ///
  /// In en, this message translates to:
  /// **'Manager'**
  String get chatRoleManager;

  /// No description provided for @chatPronounSelf.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get chatPronounSelf;

  /// No description provided for @chatUnknownUserDisplayName.
  ///
  /// In en, this message translates to:
  /// **'Unknown user'**
  String get chatUnknownUserDisplayName;

  /// No description provided for @quickReplyImageNotFound.
  ///
  /// In en, this message translates to:
  /// **'Image not found'**
  String get quickReplyImageNotFound;

  /// No description provided for @quickReplyImageLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get quickReplyImageLoading;

  /// No description provided for @quickReplyImageLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Image failed to load'**
  String get quickReplyImageLoadFailed;

  /// No description provided for @quickReplyImageInvalid.
  ///
  /// In en, this message translates to:
  /// **'[Invalid image]'**
  String get quickReplyImageInvalid;

  /// No description provided for @quickReplyImagePathInvalid.
  ///
  /// In en, this message translates to:
  /// **'Invalid image path'**
  String get quickReplyImagePathInvalid;

  /// No description provided for @quickReplyTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a title'**
  String get quickReplyTitleRequired;

  /// No description provided for @quickReplyContentRequired.
  ///
  /// In en, this message translates to:
  /// **'Please add at least one item'**
  String get quickReplyContentRequired;

  /// No description provided for @quickReplyAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add quick reply'**
  String get quickReplyAddTitle;

  /// No description provided for @quickReplyEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit quick reply'**
  String get quickReplyEditTitle;

  /// No description provided for @quickReplyDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete quick reply'**
  String get quickReplyDeleteTitle;

  /// No description provided for @quickReplyDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{title}\"?'**
  String quickReplyDeleteConfirm(String title);

  /// No description provided for @quickReplyClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get quickReplyClose;

  /// No description provided for @quickReplyTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get quickReplyTitleLabel;

  /// No description provided for @quickReplyTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Enter quick reply title'**
  String get quickReplyTitleHint;

  /// No description provided for @quickReplyContentLabel.
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get quickReplyContentLabel;

  /// No description provided for @quickReplyAddText.
  ///
  /// In en, this message translates to:
  /// **'Add text'**
  String get quickReplyAddText;

  /// No description provided for @quickReplyAddImage.
  ///
  /// In en, this message translates to:
  /// **'Add image'**
  String get quickReplyAddImage;

  /// No description provided for @quickReplyItemCount.
  ///
  /// In en, this message translates to:
  /// **'Total {count}'**
  String quickReplyItemCount(int count);

  /// No description provided for @quickReplyContentHint.
  ///
  /// In en, this message translates to:
  /// **'Enter quick reply content'**
  String get quickReplyContentHint;

  /// No description provided for @quickReplyCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get quickReplyCancel;

  /// No description provided for @quickReplySave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get quickReplySave;

  /// No description provided for @quickReplyReplaceImage.
  ///
  /// In en, this message translates to:
  /// **'Replace image'**
  String get quickReplyReplaceImage;

  /// No description provided for @quickReplyNoData.
  ///
  /// In en, this message translates to:
  /// **'No quick replies'**
  String get quickReplyNoData;

  /// No description provided for @quickReplyClearTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get quickReplyClearTitle;

  /// No description provided for @quickReplyClearConfirm.
  ///
  /// In en, this message translates to:
  /// **'Clear all quick replies?'**
  String get quickReplyClearConfirm;

  /// No description provided for @quickReplyClearSuccess.
  ///
  /// In en, this message translates to:
  /// **'Cleared'**
  String get quickReplyClearSuccess;

  /// No description provided for @quickReplyImportFailedEmpty.
  ///
  /// In en, this message translates to:
  /// **'Import failed: file is empty'**
  String get quickReplyImportFailedEmpty;

  /// No description provided for @quickReplyImportFinishedEmpty.
  ///
  /// In en, this message translates to:
  /// **'Import completed: no valid data'**
  String get quickReplyImportFinishedEmpty;

  /// No description provided for @quickReplyImportFinishedCount.
  ///
  /// In en, this message translates to:
  /// **'Import completed: {count} items'**
  String quickReplyImportFinishedCount(int count);

  /// No description provided for @quickReplyImportFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'Import failed: {error}'**
  String quickReplyImportFailedMessage(String error);

  /// No description provided for @quickReplyExportNoData.
  ///
  /// In en, this message translates to:
  /// **'No data to export'**
  String get quickReplyExportNoData;

  /// No description provided for @quickReplyExportDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose save location'**
  String get quickReplyExportDialogTitle;

  /// No description provided for @quickReplyExportFileName.
  ///
  /// In en, this message translates to:
  /// **'quick_reply.txt'**
  String get quickReplyExportFileName;

  /// No description provided for @quickReplyExportSuccess.
  ///
  /// In en, this message translates to:
  /// **'Exported successfully'**
  String get quickReplyExportSuccess;

  /// No description provided for @quickReplyExportFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'Export failed: {error}'**
  String quickReplyExportFailedMessage(String error);

  /// No description provided for @quickReplyTemplateFileName.
  ///
  /// In en, this message translates to:
  /// **'quick_reply_template.txt'**
  String get quickReplyTemplateFileName;

  /// No description provided for @quickReplyTemplateExported.
  ///
  /// In en, this message translates to:
  /// **'Template exported'**
  String get quickReplyTemplateExported;

  /// No description provided for @quickReplyManageTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick replies'**
  String get quickReplyManageTitle;

  /// No description provided for @quickReplyManageIntro.
  ///
  /// In en, this message translates to:
  /// **'Preconfigure common replies to boost service efficiency.\nDouble-tap in the chat window to send; single-tap to edit before sending.\nBatch import: use | to split title and content (title|content), separate entries with ----; within an entry, split multiple contents with (++).'**
  String get quickReplyManageIntro;

  /// No description provided for @quickReplyManageSaveTemplate.
  ///
  /// In en, this message translates to:
  /// **'Save template'**
  String get quickReplyManageSaveTemplate;

  /// No description provided for @quickReplyManageAdd.
  ///
  /// In en, this message translates to:
  /// **'+ Add quick reply'**
  String get quickReplyManageAdd;

  /// No description provided for @quickReplyManageImport.
  ///
  /// In en, this message translates to:
  /// **'↑ Import quick replies'**
  String get quickReplyManageImport;

  /// No description provided for @quickReplyManageExport.
  ///
  /// In en, this message translates to:
  /// **'↓ Export quick replies'**
  String get quickReplyManageExport;

  /// No description provided for @quickReplyManageClear.
  ///
  /// In en, this message translates to:
  /// **'- Clear all'**
  String get quickReplyManageClear;

  /// No description provided for @quickReplyPreviewNoContent.
  ///
  /// In en, this message translates to:
  /// **'No content'**
  String get quickReplyPreviewNoContent;

  /// No description provided for @quickReplyTemplateSampleTitle.
  ///
  /// In en, this message translates to:
  /// **'Title {index}'**
  String quickReplyTemplateSampleTitle(int index);

  /// No description provided for @quickReplyTemplateSampleContent.
  ///
  /// In en, this message translates to:
  /// **'Content {index}'**
  String quickReplyTemplateSampleContent(int index);

  /// No description provided for @quickReplyTemplateSampleContentLine2.
  ///
  /// In en, this message translates to:
  /// **'Content {index} line 2'**
  String quickReplyTemplateSampleContentLine2(int index);

  /// No description provided for @newMessagePush.
  ///
  /// In en, this message translates to:
  /// **'You have a new message.'**
  String get newMessagePush;

  /// No description provided for @chatUserNotInTeam.
  ///
  /// In en, this message translates to:
  /// **'This member is no longer in the group!'**
  String get chatUserNotInTeam;

  /// No description provided for @teamGetMemberInfoError.
  ///
  /// In en, this message translates to:
  /// **'Failed to retrieve group member information. Please try again later.'**
  String get teamGetMemberInfoError;

  /// No description provided for @chatTeamMemberCount.
  ///
  /// In en, this message translates to:
  /// **'{count} members'**
  String chatTeamMemberCount(int count);

  /// No description provided for @pendingNewMessageCountTips.
  ///
  /// In en, this message translates to:
  /// **'{count}unread messages'**
  String pendingNewMessageCountTips(int count);

  /// No description provided for @notFriendLocalTips.
  ///
  /// In en, this message translates to:
  /// **'You are not yet friends with this person. Please send a new friend request. You can only chat after they accept your request.'**
  String get notFriendLocalTips;

  /// No description provided for @translateFailed.
  ///
  /// In en, this message translates to:
  /// **'Translation failed'**
  String get translateFailed;

  /// No description provided for @selectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get selectAll;

  /// No description provided for @teamMessageHistory.
  ///
  /// In en, this message translates to:
  /// **'Chat history'**
  String get teamMessageHistory;

  /// No description provided for @chatMessageRevokeOtherTip.
  ///
  /// In en, this message translates to:
  /// **'You recalled the other party\'s {message}'**
  String chatMessageRevokeOtherTip(String message);

  /// No description provided for @chatMessageDeleteOtherTip.
  ///
  /// In en, this message translates to:
  /// **'You deleted the other party\'s {message}'**
  String chatMessageDeleteOtherTip(String message);

  /// No description provided for @chatMessageDeleteSelfTip.
  ///
  /// In en, this message translates to:
  /// **'You deleted your {message}'**
  String chatMessageDeleteSelfTip(String message);

  /// No description provided for @bottomInputTooltipMessageTime.
  ///
  /// In en, this message translates to:
  /// **'Message time'**
  String get bottomInputTooltipMessageTime;

  /// No description provided for @bottomInputTooltipRedPacket.
  ///
  /// In en, this message translates to:
  /// **'Red Packet'**
  String get bottomInputTooltipRedPacket;

  /// No description provided for @bottomInputTooltipTransfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get bottomInputTooltipTransfer;

  /// No description provided for @bottomInputToggleAccountType.
  ///
  /// In en, this message translates to:
  /// **'Account type'**
  String get bottomInputToggleAccountType;

  /// No description provided for @bottomInputToggleDeviceInfo.
  ///
  /// In en, this message translates to:
  /// **'Device info'**
  String get bottomInputToggleDeviceInfo;

  /// No description provided for @chatDeviceInfoCopied.
  ///
  /// In en, this message translates to:
  /// **'Device info copied'**
  String get chatDeviceInfoCopied;

  /// No description provided for @chatAccountTypeInternal.
  ///
  /// In en, this message translates to:
  /// **'Internal'**
  String get chatAccountTypeInternal;

  /// No description provided for @chatAccountTypeNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get chatAccountTypeNormal;

  /// No description provided for @chatUserLevelNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal star'**
  String get chatUserLevelNormal;

  /// No description provided for @chatUserLevelAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced star'**
  String get chatUserLevelAdvanced;

  /// No description provided for @chatUserLevelCore.
  ///
  /// In en, this message translates to:
  /// **'Core star'**
  String get chatUserLevelCore;

  /// No description provided for @moneyActionSendRedPacket.
  ///
  /// In en, this message translates to:
  /// **'Red Packet'**
  String get moneyActionSendRedPacket;

  /// No description provided for @moneyActionTransfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get moneyActionTransfer;

  /// No description provided for @moneyTeamOwnerOnly.
  ///
  /// In en, this message translates to:
  /// **'Only the group owner can send red packets and transfers'**
  String get moneyTeamOwnerOnly;

  /// No description provided for @luckyBagAction.
  ///
  /// In en, this message translates to:
  /// **'Lucky Bag'**
  String get luckyBagAction;

  /// No description provided for @luckyBagSendTitle.
  ///
  /// In en, this message translates to:
  /// **'Send Lucky Bag'**
  String get luckyBagSendTitle;

  /// No description provided for @luckyBagSendAction.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get luckyBagSendAction;

  /// No description provided for @luckyBagPrizeName.
  ///
  /// In en, this message translates to:
  /// **'Prize name'**
  String get luckyBagPrizeName;

  /// No description provided for @luckyBagPrizeNameHint.
  ///
  /// In en, this message translates to:
  /// **'Enter prize name'**
  String get luckyBagPrizeNameHint;

  /// No description provided for @luckyBagPrizeLabel.
  ///
  /// In en, this message translates to:
  /// **'Prize'**
  String get luckyBagPrizeLabel;

  /// No description provided for @luckyBagWinnerSlotsLabel.
  ///
  /// In en, this message translates to:
  /// **'Winner slots'**
  String get luckyBagWinnerSlotsLabel;

  /// No description provided for @luckyBagEnterPrizeName.
  ///
  /// In en, this message translates to:
  /// **'Please enter prize name'**
  String get luckyBagEnterPrizeName;

  /// No description provided for @luckyBagWinnerCount.
  ///
  /// In en, this message translates to:
  /// **'Winners'**
  String get luckyBagWinnerCount;

  /// No description provided for @luckyBagNumRangeHint.
  ///
  /// In en, this message translates to:
  /// **'Range 1-200'**
  String get luckyBagNumRangeHint;

  /// No description provided for @luckyBagJoinCondition.
  ///
  /// In en, this message translates to:
  /// **'Join condition'**
  String get luckyBagJoinCondition;

  /// No description provided for @luckyBagJoinMethod.
  ///
  /// In en, this message translates to:
  /// **'Join method'**
  String get luckyBagJoinMethod;

  /// No description provided for @luckyBagNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Lucky bag No.: {id}'**
  String luckyBagNumberLabel(String id);

  /// No description provided for @luckyBagCountdownLabel.
  ///
  /// In en, this message translates to:
  /// **'Countdown'**
  String get luckyBagCountdownLabel;

  /// No description provided for @luckyBagDetailCountdown.
  ///
  /// In en, this message translates to:
  /// **'Countdown {mm}:{ss}'**
  String luckyBagDetailCountdown(String mm, String ss);

  /// No description provided for @luckyBagJoinCodeDisplay.
  ///
  /// In en, this message translates to:
  /// **'Join code {code}'**
  String luckyBagJoinCodeDisplay(String code);

  /// No description provided for @luckyBagDurationMinutes.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get luckyBagDurationMinutes;

  /// No description provided for @luckyBagDurationRangeHint.
  ///
  /// In en, this message translates to:
  /// **'Range 1-99 minutes'**
  String get luckyBagDurationRangeHint;

  /// No description provided for @luckyBagMinuteUnit.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get luckyBagMinuteUnit;

  /// No description provided for @luckyBagConditionNone.
  ///
  /// In en, this message translates to:
  /// **'No requirement'**
  String get luckyBagConditionNone;

  /// No description provided for @luckyBagConditionFollow.
  ///
  /// In en, this message translates to:
  /// **'Follow owner'**
  String get luckyBagConditionFollow;

  /// No description provided for @luckyBagConditionComment.
  ///
  /// In en, this message translates to:
  /// **'Post a comment'**
  String get luckyBagConditionComment;

  /// No description provided for @luckyBagMethodTap.
  ///
  /// In en, this message translates to:
  /// **'Tap to join'**
  String get luckyBagMethodTap;

  /// No description provided for @luckyBagMethodComment.
  ///
  /// In en, this message translates to:
  /// **'Comment keyword'**
  String get luckyBagMethodComment;

  /// No description provided for @luckyBagSelectOption.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get luckyBagSelectOption;

  /// No description provided for @luckyBagOwnerOnly.
  ///
  /// In en, this message translates to:
  /// **'Only the group owner can send a lucky bag'**
  String get luckyBagOwnerOnly;

  /// No description provided for @luckyBagJoinAction.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get luckyBagJoinAction;

  /// No description provided for @luckyBagGoJoin.
  ///
  /// In en, this message translates to:
  /// **'Join now'**
  String get luckyBagGoJoin;

  /// No description provided for @luckyBagResultTitle.
  ///
  /// In en, this message translates to:
  /// **'Lucky Bag Result'**
  String get luckyBagResultTitle;

  /// No description provided for @luckyBagResultWinners.
  ///
  /// In en, this message translates to:
  /// **'Winners'**
  String get luckyBagResultWinners;

  /// No description provided for @luckyBagResultEmpty.
  ///
  /// In en, this message translates to:
  /// **'No winners this time'**
  String get luckyBagResultEmpty;

  /// No description provided for @luckyBagKnow.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get luckyBagKnow;

  /// No description provided for @luckyBagJoined.
  ///
  /// In en, this message translates to:
  /// **'Joined'**
  String get luckyBagJoined;

  /// No description provided for @luckyBagWinTitle.
  ///
  /// In en, this message translates to:
  /// **'Congratulations!'**
  String get luckyBagWinTitle;

  /// No description provided for @luckyBagWinSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your prize will be delivered soon'**
  String get luckyBagWinSubtitle;

  /// No description provided for @luckyBagViewWinnersList.
  ///
  /// In en, this message translates to:
  /// **'View winners >'**
  String get luckyBagViewWinnersList;

  /// No description provided for @luckyBagContactClaimPrize.
  ///
  /// In en, this message translates to:
  /// **'Please contact support to claim your prize!'**
  String get luckyBagContactClaimPrize;

  /// No description provided for @luckyBagLoseTitle.
  ///
  /// In en, this message translates to:
  /// **'No lucky bag this time'**
  String get luckyBagLoseTitle;

  /// No description provided for @luckyBagLoseSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Better luck next time~'**
  String get luckyBagLoseSubtitle;

  /// No description provided for @luckyBagWinnersListTitle.
  ///
  /// In en, this message translates to:
  /// **'Winners list'**
  String get luckyBagWinnersListTitle;

  /// No description provided for @luckyBagWinnersCount.
  ///
  /// In en, this message translates to:
  /// **'{count} total'**
  String luckyBagWinnersCount(int count);

  /// No description provided for @luckyBagWinnerObtained.
  ///
  /// In en, this message translates to:
  /// **'Won'**
  String get luckyBagWinnerObtained;

  /// No description provided for @luckyBagDrawing.
  ///
  /// In en, this message translates to:
  /// **'Drawing'**
  String get luckyBagDrawing;

  /// No description provided for @luckyBagInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get luckyBagInProgress;

  /// No description provided for @luckyBagDrawn.
  ///
  /// In en, this message translates to:
  /// **'Drawn'**
  String get luckyBagDrawn;

  /// No description provided for @luckyBagCountdown.
  ///
  /// In en, this message translates to:
  /// **'Draw in {mm}:{ss}'**
  String luckyBagCountdown(String mm, String ss);

  /// No description provided for @luckyBagWinnerCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{count} winner slots'**
  String luckyBagWinnerCountLabel(int count);

  /// No description provided for @luckyBagBagCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{count} lucky bags'**
  String luckyBagBagCountLabel(int count);

  /// No description provided for @luckyBagSendMessageJoinCode.
  ///
  /// In en, this message translates to:
  /// **'Send message: {code}'**
  String luckyBagSendMessageJoinCode(String code);

  /// No description provided for @luckyBagConditionMet.
  ///
  /// In en, this message translates to:
  /// **'Met'**
  String get luckyBagConditionMet;

  /// No description provided for @luckyBagConditionNotMet.
  ///
  /// In en, this message translates to:
  /// **'Not met'**
  String get luckyBagConditionNotMet;

  /// No description provided for @luckyBagConditionUnlimited.
  ///
  /// In en, this message translates to:
  /// **'No limit'**
  String get luckyBagConditionUnlimited;

  /// No description provided for @luckyBagJoinFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to join'**
  String get luckyBagJoinFailed;

  /// No description provided for @luckyBagJoinCode.
  ///
  /// In en, this message translates to:
  /// **'Join code'**
  String get luckyBagJoinCode;

  /// No description provided for @luckyBagJoinCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Enter join code'**
  String get luckyBagJoinCodeHint;

  /// No description provided for @luckyBagEnterJoinCode.
  ///
  /// In en, this message translates to:
  /// **'Please enter join code'**
  String get luckyBagEnterJoinCode;

  /// No description provided for @luckyBagFixedWinners.
  ///
  /// In en, this message translates to:
  /// **'Fixed winners'**
  String get luckyBagFixedWinners;

  /// No description provided for @luckyBagFixedWinnersHint.
  ///
  /// In en, this message translates to:
  /// **'Up to {count}, optional'**
  String luckyBagFixedWinnersHint(int count);

  /// No description provided for @luckyBagFixedWinnersSelect.
  ///
  /// In en, this message translates to:
  /// **'Select members'**
  String get luckyBagFixedWinnersSelect;

  /// No description provided for @luckyBagFixedWinnersOverLimit.
  ///
  /// In en, this message translates to:
  /// **'Fixed winners cannot exceed winner count'**
  String get luckyBagFixedWinnersOverLimit;

  /// No description provided for @moneySendRedPacketTitle.
  ///
  /// In en, this message translates to:
  /// **'Send Red Packet'**
  String get moneySendRedPacketTitle;

  /// No description provided for @moneySendTransferTitle.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get moneySendTransferTitle;

  /// No description provided for @moneyGreetingDefault.
  ///
  /// In en, this message translates to:
  /// **'Best wishes'**
  String get moneyGreetingDefault;

  /// No description provided for @moneyModeLuck.
  ///
  /// In en, this message translates to:
  /// **'Lucky Draw'**
  String get moneyModeLuck;

  /// No description provided for @moneyModeNormal.
  ///
  /// In en, this message translates to:
  /// **'Identical Amount'**
  String get moneyModeNormal;

  /// No description provided for @moneyModeExclusive.
  ///
  /// In en, this message translates to:
  /// **'Exclusive'**
  String get moneyModeExclusive;

  /// No description provided for @moneyExclusiveTo.
  ///
  /// In en, this message translates to:
  /// **'Send to'**
  String get moneyExclusiveTo;

  /// No description provided for @moneyRedPacketCount.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get moneyRedPacketCount;

  /// No description provided for @moneySingleAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount each'**
  String get moneySingleAmount;

  /// No description provided for @moneyTotalAmount.
  ///
  /// In en, this message translates to:
  /// **'Total amount'**
  String get moneyTotalAmount;

  /// No description provided for @moneyAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get moneyAmount;

  /// No description provided for @moneyGreeting.
  ///
  /// In en, this message translates to:
  /// **'Greeting'**
  String get moneyGreeting;

  /// No description provided for @moneyFillCount.
  ///
  /// In en, this message translates to:
  /// **'Enter quantity'**
  String get moneyFillCount;

  /// No description provided for @moneyCountUnit.
  ///
  /// In en, this message translates to:
  /// **''**
  String get moneyCountUnit;

  /// No description provided for @moneyGroupMemberCount.
  ///
  /// In en, this message translates to:
  /// **'{count} members in this group'**
  String moneyGroupMemberCount(int count);

  /// No description provided for @moneyRedPacketClaimVisibleHint.
  ///
  /// In en, this message translates to:
  /// **'Claimed amounts are visible to group members'**
  String get moneyRedPacketClaimVisibleHint;

  /// No description provided for @moneyRedPacketPayHint.
  ///
  /// In en, this message translates to:
  /// **'Can send red packets directly with balance'**
  String get moneyRedPacketPayHint;

  /// No description provided for @moneyLoadingMembers.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get moneyLoadingMembers;

  /// No description provided for @moneySelectMember.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get moneySelectMember;

  /// No description provided for @moneySelectExclusive.
  ///
  /// In en, this message translates to:
  /// **'Please select recipient'**
  String get moneySelectExclusive;

  /// No description provided for @moneyEnterAmount.
  ///
  /// In en, this message translates to:
  /// **'Please enter amount'**
  String get moneyEnterAmount;

  /// No description provided for @moneyEnterCount.
  ///
  /// In en, this message translates to:
  /// **'Please enter quantity'**
  String get moneyEnterCount;

  /// No description provided for @moneyNoMembers.
  ///
  /// In en, this message translates to:
  /// **'No members available'**
  String get moneyNoMembers;

  /// No description provided for @moneyRedPacketNormalHint.
  ///
  /// In en, this message translates to:
  /// **'{count} packets, total ¥{amount}'**
  String moneyRedPacketNormalHint(int count, String amount);

  /// No description provided for @moneyRedPacketLuckHint.
  ///
  /// In en, this message translates to:
  /// **'Total amount will be split randomly'**
  String get moneyRedPacketLuckHint;

  /// No description provided for @moneyRedPacketExclusiveHint.
  ///
  /// In en, this message translates to:
  /// **'Only selected member can claim'**
  String get moneyRedPacketExclusiveHint;

  /// No description provided for @moneyRedPacketSubmit.
  ///
  /// In en, this message translates to:
  /// **'Send Packet'**
  String get moneyRedPacketSubmit;

  /// No description provided for @moneyRedPacketSingleAmountMax.
  ///
  /// In en, this message translates to:
  /// **'Single red packet amount cannot exceed 200 CNY'**
  String get moneyRedPacketSingleAmountMax;

  /// No description provided for @moneyRedPacketCountExceedsGroup.
  ///
  /// In en, this message translates to:
  /// **'Red packet count cannot exceed group members'**
  String get moneyRedPacketCountExceedsGroup;

  /// No description provided for @moneyRedPacketCountExceedsMax.
  ///
  /// In en, this message translates to:
  /// **'Red packet count cannot exceed 200'**
  String get moneyRedPacketCountExceedsMax;

  /// No description provided for @moneyRedPacketRefundHint.
  ///
  /// In en, this message translates to:
  /// **'Unclaimed packets refund in 24 hours'**
  String get moneyRedPacketRefundHint;

  /// No description provided for @moneyRedPacketExpiredRefundHint.
  ///
  /// In en, this message translates to:
  /// **'Unclaimed packets will be refunded after expiration'**
  String get moneyRedPacketExpiredRefundHint;

  /// No description provided for @moneyRedPacketExpiredSummary.
  ///
  /// In en, this message translates to:
  /// **'This red packet has expired, claimed {claimed}/{total}, ¥{claimedAmount}/{totalAmount} total'**
  String moneyRedPacketExpiredSummary(
      int claimed, int total, String claimedAmount, String totalAmount);

  /// No description provided for @moneyRedPacketExpiredSummaryCountOnly.
  ///
  /// In en, this message translates to:
  /// **'This red packet has expired, claimed {claimed}/{total}'**
  String moneyRedPacketExpiredSummaryCountOnly(int claimed, int total);

  /// No description provided for @moneyTransferTo.
  ///
  /// In en, this message translates to:
  /// **'Transfer to {name}'**
  String moneyTransferTo(String name);

  /// No description provided for @moneyTransferAddRemark.
  ///
  /// In en, this message translates to:
  /// **'Add a note'**
  String get moneyTransferAddRemark;

  /// No description provided for @moneyRemarkHint.
  ///
  /// In en, this message translates to:
  /// **'Visible to both parties, up to 60 characters.'**
  String get moneyRemarkHint;

  /// No description provided for @moneyTransferRemarkTitle.
  ///
  /// In en, this message translates to:
  /// **'Transfer note'**
  String get moneyTransferRemarkTitle;

  /// No description provided for @moneyTransferAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get moneyTransferAmountLabel;

  /// No description provided for @moneyTransferIdLabel.
  ///
  /// In en, this message translates to:
  /// **'ID: {id}'**
  String moneyTransferIdLabel(String id);

  /// No description provided for @moneyTransferPayTo.
  ///
  /// In en, this message translates to:
  /// **'Transfer to {name}'**
  String moneyTransferPayTo(String name);

  /// No description provided for @moneyPay.
  ///
  /// In en, this message translates to:
  /// **'Pay'**
  String get moneyPay;

  /// No description provided for @moneyPaymentSuccess.
  ///
  /// In en, this message translates to:
  /// **'Payment successful'**
  String get moneyPaymentSuccess;

  /// No description provided for @moneyTransferWaitNameConfirm.
  ///
  /// In en, this message translates to:
  /// **'Waiting for {name} to confirm'**
  String moneyTransferWaitNameConfirm(String name);

  /// No description provided for @moneyEnterTransferAmount.
  ///
  /// In en, this message translates to:
  /// **'Please enter transfer amount'**
  String get moneyEnterTransferAmount;

  /// No description provided for @moneyPaying.
  ///
  /// In en, this message translates to:
  /// **'Processing payment...'**
  String get moneyPaying;

  /// No description provided for @moneyBrandRedPacket.
  ///
  /// In en, this message translates to:
  /// **'Red Packet'**
  String get moneyBrandRedPacket;

  /// No description provided for @moneyBrandTransfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get moneyBrandTransfer;

  /// No description provided for @moneyBubbleTransfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get moneyBubbleTransfer;

  /// No description provided for @moneyBubbleExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get moneyBubbleExpired;

  /// No description provided for @moneyBubbleAllClaimed.
  ///
  /// In en, this message translates to:
  /// **'All claimed'**
  String get moneyBubbleAllClaimed;

  /// No description provided for @moneyBubbleClaimed.
  ///
  /// In en, this message translates to:
  /// **'Claimed'**
  String get moneyBubbleClaimed;

  /// No description provided for @moneyBubbleWasClaimed.
  ///
  /// In en, this message translates to:
  /// **'Was claimed'**
  String get moneyBubbleWasClaimed;

  /// No description provided for @moneyBubbleRefunded.
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get moneyBubbleRefunded;

  /// No description provided for @moneyBubbleWasRefunded.
  ///
  /// In en, this message translates to:
  /// **'Was refunded'**
  String get moneyBubbleWasRefunded;

  /// No description provided for @moneyBubbleReceived.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get moneyBubbleReceived;

  /// No description provided for @moneyBubblePeerReceived.
  ///
  /// In en, this message translates to:
  /// **'Been received'**
  String get moneyBubblePeerReceived;

  /// No description provided for @moneyBubbleWaitPeer.
  ///
  /// In en, this message translates to:
  /// **'You initiated a transfer'**
  String get moneyBubbleWaitPeer;

  /// No description provided for @moneyBubbleWaitYou.
  ///
  /// In en, this message translates to:
  /// **'Please receive'**
  String get moneyBubbleWaitYou;

  /// No description provided for @moneyBubbleNoNeedReceive.
  ///
  /// In en, this message translates to:
  /// **'No need to receive'**
  String get moneyBubbleNoNeedReceive;

  /// No description provided for @moneyBubbleNoNeedClaim.
  ///
  /// In en, this message translates to:
  /// **'No need to claim'**
  String get moneyBubbleNoNeedClaim;

  /// No description provided for @moneyTipsYouClaimed.
  ///
  /// In en, this message translates to:
  /// **'🧧 You claimed {name}\'s red packet'**
  String moneyTipsYouClaimed(String name);

  /// No description provided for @moneyTipsYouClaimedOwn.
  ///
  /// In en, this message translates to:
  /// **'🧧 You claimed your own red packet'**
  String get moneyTipsYouClaimedOwn;

  /// No description provided for @moneyTipsClaimedYours.
  ///
  /// In en, this message translates to:
  /// **'🧧 {name} claimed your red packet'**
  String moneyTipsClaimedYours(String name);

  /// No description provided for @moneyBubbleExclusiveFor.
  ///
  /// In en, this message translates to:
  /// **'Red packet for {name}'**
  String moneyBubbleExclusiveFor(String name);

  /// No description provided for @moneyBubbleGroupTransferTo.
  ///
  /// In en, this message translates to:
  /// **'Transfer to {name}'**
  String moneyBubbleGroupTransferTo(String name);

  /// No description provided for @moneyBubbleGroupTransferToAmount.
  ///
  /// In en, this message translates to:
  /// **'Transfer to {name} ¥{amount}'**
  String moneyBubbleGroupTransferToAmount(String name, String amount);

  /// No description provided for @moneyBubbleGroupTransferFrom.
  ///
  /// In en, this message translates to:
  /// **'Transfer from {name}'**
  String moneyBubbleGroupTransferFrom(String name);

  /// No description provided for @moneyBubbleGroupTransferFromAmount.
  ///
  /// In en, this message translates to:
  /// **'¥{amount} from {name}'**
  String moneyBubbleGroupTransferFromAmount(String name, String amount);

  /// No description provided for @moneyToastExpired.
  ///
  /// In en, this message translates to:
  /// **'This red packet has expired'**
  String get moneyToastExpired;

  /// No description provided for @moneyToastEmpty.
  ///
  /// In en, this message translates to:
  /// **'Too slow, all claimed'**
  String get moneyToastEmpty;

  /// No description provided for @moneyRedPacketDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Red Packet Details'**
  String get moneyRedPacketDetailTitle;

  /// No description provided for @moneyRedPacketFrom.
  ///
  /// In en, this message translates to:
  /// **'Red packet from {name}'**
  String moneyRedPacketFrom(String name);

  /// No description provided for @moneySavedToBalance.
  ///
  /// In en, this message translates to:
  /// **'Deposited to balance, tap to send red packets >'**
  String get moneySavedToBalance;

  /// No description provided for @moneyClaimProgress.
  ///
  /// In en, this message translates to:
  /// **'Claimed {claimed}/{total}, ¥{claimedAmount}/{totalAmount}'**
  String moneyClaimProgress(
      int claimed, int total, String claimedAmount, String totalAmount);

  /// No description provided for @moneyClaimProgressCountOnly.
  ///
  /// In en, this message translates to:
  /// **'Claimed {claimed}/{total}'**
  String moneyClaimProgressCountOnly(int claimed, int total);

  /// No description provided for @moneyNoClaimYet.
  ///
  /// In en, this message translates to:
  /// **'No one has claimed yet'**
  String get moneyNoClaimYet;

  /// No description provided for @moneyBestLuck.
  ///
  /// In en, this message translates to:
  /// **'Best luck'**
  String get moneyBestLuck;

  /// No description provided for @moneyOpenDetail.
  ///
  /// In en, this message translates to:
  /// **'View details >'**
  String get moneyOpenDetail;

  /// No description provided for @moneyViewClaimDetail.
  ///
  /// In en, this message translates to:
  /// **'View claim details'**
  String get moneyViewClaimDetail;

  /// No description provided for @moneyRedPacketExpiredOnDate.
  ///
  /// In en, this message translates to:
  /// **'This red packet expired on {date}'**
  String moneyRedPacketExpiredOnDate(String date);

  /// No description provided for @moneyRedPacketExpiredOver24Hours.
  ///
  /// In en, this message translates to:
  /// **'This red packet has exceeded 24 hours.'**
  String get moneyRedPacketExpiredOver24Hours;

  /// No description provided for @moneyClaimedLabel.
  ///
  /// In en, this message translates to:
  /// **'Claimed'**
  String get moneyClaimedLabel;

  /// No description provided for @moneyTransferRejectTitle.
  ///
  /// In en, this message translates to:
  /// **'Refund transfer'**
  String get moneyTransferRejectTitle;

  /// No description provided for @moneyTransferRejectConfirm.
  ///
  /// In en, this message translates to:
  /// **'Refund this transfer?'**
  String get moneyTransferRejectConfirm;

  /// No description provided for @moneyTransferSelfInit.
  ///
  /// In en, this message translates to:
  /// **'You initiated a transfer'**
  String get moneyTransferSelfInit;

  /// No description provided for @moneyTransferReceived.
  ///
  /// In en, this message translates to:
  /// **'Received. Funds credited to your balance'**
  String get moneyTransferReceived;

  /// No description provided for @moneyTransferRejected.
  ///
  /// In en, this message translates to:
  /// **'Refunded to sender'**
  String get moneyTransferRejected;

  /// No description provided for @moneyTransferWaitPeer.
  ///
  /// In en, this message translates to:
  /// **'Waiting for recipient'**
  String get moneyTransferWaitPeer;

  /// No description provided for @moneyTransferGroupObserverInit.
  ///
  /// In en, this message translates to:
  /// **'Transfer from {sender} to {receiver}'**
  String moneyTransferGroupObserverInit(String sender, String receiver);

  /// No description provided for @moneyTransferWaitYou.
  ///
  /// In en, this message translates to:
  /// **'Waiting for you to receive'**
  String get moneyTransferWaitYou;

  /// No description provided for @moneyTransferPeerReceived.
  ///
  /// In en, this message translates to:
  /// **'Received by recipient'**
  String get moneyTransferPeerReceived;

  /// No description provided for @moneyTransferPeerRefunded.
  ///
  /// In en, this message translates to:
  /// **'Refunded by recipient'**
  String get moneyTransferPeerRefunded;

  /// No description provided for @moneyTransferNameReceived.
  ///
  /// In en, this message translates to:
  /// **'{name} has received'**
  String moneyTransferNameReceived(String name);

  /// No description provided for @moneyTransferNameRefunded.
  ///
  /// In en, this message translates to:
  /// **'{name} has refunded'**
  String moneyTransferNameRefunded(String name);

  /// No description provided for @moneyConfirmReceive.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get moneyConfirmReceive;

  /// No description provided for @moneyReceive.
  ///
  /// In en, this message translates to:
  /// **'Receive'**
  String get moneyReceive;

  /// No description provided for @moneyRefund.
  ///
  /// In en, this message translates to:
  /// **'Refund'**
  String get moneyRefund;

  /// No description provided for @moneyDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get moneyDone;

  /// No description provided for @moneyTransferExpireHint.
  ///
  /// In en, this message translates to:
  /// **'Refunded if not confirmed within 1 day'**
  String get moneyTransferExpireHint;

  /// No description provided for @moneyTransferExpireHintSender.
  ///
  /// In en, this message translates to:
  /// **'If not received within 1 day, it will be returned to you. '**
  String get moneyTransferExpireHintSender;

  /// No description provided for @moneyTransferExpireHintReceiver.
  ///
  /// In en, this message translates to:
  /// **'If not confirmed within 1 day, it will be returned. '**
  String get moneyTransferExpireHintReceiver;

  /// No description provided for @moneyRemindPeerReceive.
  ///
  /// In en, this message translates to:
  /// **'Remind to receive'**
  String get moneyRemindPeerReceive;

  /// No description provided for @moneyRemindDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Remind to receive'**
  String get moneyRemindDialogTitle;

  /// No description provided for @moneyTransferRemindMessage.
  ///
  /// In en, this message translates to:
  /// **'You have a pending transfer'**
  String get moneyTransferRemindMessage;

  /// No description provided for @moneyRemindDialogDesc.
  ///
  /// In en, this message translates to:
  /// **'A chat message will be sent. The recipient will get a payment reminder (cannot be recalled).'**
  String get moneyRemindDialogDesc;

  /// No description provided for @moneyRemindSend.
  ///
  /// In en, this message translates to:
  /// **'Send reminder'**
  String get moneyRemindSend;

  /// No description provided for @moneyTransferTime.
  ///
  /// In en, this message translates to:
  /// **'Transfer time'**
  String get moneyTransferTime;

  /// No description provided for @moneyTransferStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'Transfer status'**
  String get moneyTransferStatusLabel;

  /// No description provided for @moneyTransferStatusWaitPeer.
  ///
  /// In en, this message translates to:
  /// **'Waiting for recipient'**
  String get moneyTransferStatusWaitPeer;

  /// No description provided for @moneyTransferStatusPeerReceived.
  ///
  /// In en, this message translates to:
  /// **'Recipient has received'**
  String get moneyTransferStatusPeerReceived;

  /// No description provided for @moneyTransferStatusPeerExpiredRefunded.
  ///
  /// In en, this message translates to:
  /// **'Recipient expired without receiving, refunded'**
  String get moneyTransferStatusPeerExpiredRefunded;

  /// No description provided for @moneyTransferStatusPeerRefunded.
  ///
  /// In en, this message translates to:
  /// **'Recipient has refunded'**
  String get moneyTransferStatusPeerRefunded;

  /// No description provided for @moneyReceiveTime.
  ///
  /// In en, this message translates to:
  /// **'Received time'**
  String get moneyReceiveTime;

  /// No description provided for @moneyRefundTime.
  ///
  /// In en, this message translates to:
  /// **'Refund time'**
  String get moneyRefundTime;

  /// No description provided for @moneyTransferExpiredRefunded.
  ///
  /// In en, this message translates to:
  /// **'{name} did not receive in time, refunded'**
  String moneyTransferExpiredRefunded(String name);

  /// No description provided for @moneyTransferSelfExpiredRefunded.
  ///
  /// In en, this message translates to:
  /// **'You did not receive in time, refunded'**
  String get moneyTransferSelfExpiredRefunded;

  /// No description provided for @moneyRefundedToBalance.
  ///
  /// In en, this message translates to:
  /// **'Refunded to balance'**
  String get moneyRefundedToBalance;

  /// No description provided for @moneyBillDetail.
  ///
  /// In en, this message translates to:
  /// **'Bill details'**
  String get moneyBillDetail;

  /// No description provided for @moneyBalanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get moneyBalanceLabel;

  /// No description provided for @moneyTransferSavedToBalanceBefore.
  ///
  /// In en, this message translates to:
  /// **'Funds deposited to '**
  String get moneyTransferSavedToBalanceBefore;

  /// No description provided for @moneyPaymentMethod.
  ///
  /// In en, this message translates to:
  /// **'Payment method'**
  String get moneyPaymentMethod;

  /// No description provided for @moneyPaymentMethodChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get moneyPaymentMethodChange;

  /// No description provided for @moneyOnlyExclusive.
  ///
  /// In en, this message translates to:
  /// **'Only {name} can claim'**
  String moneyOnlyExclusive(String name);

  /// No description provided for @moneyExclusivePacket.
  ///
  /// In en, this message translates to:
  /// **'Exclusive packet'**
  String get moneyExclusivePacket;

  /// No description provided for @moneyBriefRedPacket.
  ///
  /// In en, this message translates to:
  /// **'[Red Packet] {greeting}'**
  String moneyBriefRedPacket(String greeting);

  /// No description provided for @moneyBriefTransfer.
  ///
  /// In en, this message translates to:
  /// **'[Transfer] {title}'**
  String moneyBriefTransfer(String title);

  /// No description provided for @moneyBriefTransferDone.
  ///
  /// In en, this message translates to:
  /// **'[Transfer] Completed'**
  String get moneyBriefTransferDone;

  /// No description provided for @moneyConversationRedPacket.
  ///
  /// In en, this message translates to:
  /// **'[Red Packet]'**
  String get moneyConversationRedPacket;

  /// No description provided for @moneyConversationTransfer.
  ///
  /// In en, this message translates to:
  /// **'[Transfer]'**
  String get moneyConversationTransfer;

  /// No description provided for @moneyConversationPendingTransfer.
  ///
  /// In en, this message translates to:
  /// **'Please receive'**
  String get moneyConversationPendingTransfer;

  /// No description provided for @moneyRedPacketOf.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s red packet'**
  String moneyRedPacketOf(String name);

  /// No description provided for @moneyClaimFinished.
  ///
  /// In en, this message translates to:
  /// **'{count} packets, ¥{amount} total'**
  String moneyClaimFinished(int count, String amount);

  /// No description provided for @moneyClaimFinishedCountOnly.
  ///
  /// In en, this message translates to:
  /// **'{count} packets'**
  String moneyClaimFinishedCountOnly(int count);

  /// No description provided for @moneyClaimFinishedWithDuration.
  ///
  /// In en, this message translates to:
  /// **'{count} packets, ¥{amount} total, gone in {duration}'**
  String moneyClaimFinishedWithDuration(
      int count, String amount, String duration);

  /// No description provided for @moneyClaimFinishedWithDurationCountOnly.
  ///
  /// In en, this message translates to:
  /// **'{count} packets, gone in {duration}'**
  String moneyClaimFinishedWithDurationCountOnly(int count, String duration);

  /// No description provided for @moneyGrabDurationSeconds.
  ///
  /// In en, this message translates to:
  /// **'{seconds}s'**
  String moneyGrabDurationSeconds(int seconds);

  /// No description provided for @moneyGrabDurationMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String moneyGrabDurationMinutes(int minutes);

  /// No description provided for @moneyGrabDurationMinutesSeconds.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m {seconds}s'**
  String moneyGrabDurationMinutesSeconds(int minutes, int seconds);

  /// No description provided for @moneyGrabDurationHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours}h {minutes}m'**
  String moneyGrabDurationHoursMinutes(int hours, int minutes);

  /// No description provided for @moneyCurrencyYuan.
  ///
  /// In en, this message translates to:
  /// **'CNY'**
  String get moneyCurrencyYuan;

  /// No description provided for @moneyAmountWithUnit.
  ///
  /// In en, this message translates to:
  /// **'{amount} CNY'**
  String moneyAmountWithUnit(String amount);

  /// No description provided for @chatImageConvertFailed.
  ///
  /// In en, this message translates to:
  /// **'Image conversion failed'**
  String get chatImageConvertFailed;

  /// No description provided for @chatImageSendFailed.
  ///
  /// In en, this message translates to:
  /// **'Image send failed'**
  String get chatImageSendFailed;
}

class _ChatKitClientLocalizationsDelegate
    extends LocalizationsDelegate<ChatKitClientLocalizations> {
  const _ChatKitClientLocalizationsDelegate();

  @override
  Future<ChatKitClientLocalizations> load(Locale locale) {
    return SynchronousFuture<ChatKitClientLocalizations>(
        lookupChatKitClientLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'vi', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_ChatKitClientLocalizationsDelegate old) => false;
}

ChatKitClientLocalizations lookupChatKitClientLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return ChatKitClientLocalizationsEn();
    case 'vi':
      return ChatKitClientLocalizationsVi();
    case 'zh':
      return ChatKitClientLocalizationsZh();
  }

  throw FlutterError(
      'ChatKitClientLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
