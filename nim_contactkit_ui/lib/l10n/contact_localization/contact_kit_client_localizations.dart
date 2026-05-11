// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'contact_kit_client_localizations_en.dart';
import 'contact_kit_client_localizations_vi.dart';
import 'contact_kit_client_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of ContactKitClientLocalizations
/// returned by `ContactKitClientLocalizations.of(context)`.
///
/// Applications need to include `ContactKitClientLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'contact_localization/contact_kit_client_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: ContactKitClientLocalizations.localizationsDelegates,
///   supportedLocales: ContactKitClientLocalizations.supportedLocales,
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
/// be consistent with the languages listed in the ContactKitClientLocalizations.supportedLocales
/// property.
abstract class ContactKitClientLocalizations {
  ContactKitClientLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static ContactKitClientLocalizations? of(BuildContext context) {
    return Localizations.of<ContactKitClientLocalizations>(
        context, ContactKitClientLocalizations);
  }

  static const LocalizationsDelegate<ContactKitClientLocalizations> delegate =
      _ContactKitClientLocalizationsDelegate();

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

  /// No description provided for @contactTitle.
  ///
  /// In en, this message translates to:
  /// **'Contacts'**
  String get contactTitle;

  /// No description provided for @contactNick.
  ///
  /// In en, this message translates to:
  /// **'Nick:{userName}'**
  String contactNick(String userName);

  /// No description provided for @contactAccount.
  ///
  /// In en, this message translates to:
  /// **'Account:{userName}'**
  String contactAccount(String userName);

  /// No description provided for @contactVerifyMessage.
  ///
  /// In en, this message translates to:
  /// **'Verify Message'**
  String get contactVerifyMessage;

  /// No description provided for @contactBlackList.
  ///
  /// In en, this message translates to:
  /// **'Black List'**
  String get contactBlackList;

  /// No description provided for @contactTeam.
  ///
  /// In en, this message translates to:
  /// **'My Team'**
  String get contactTeam;

  /// No description provided for @contactAIUserList.
  ///
  /// In en, this message translates to:
  /// **'My AI User'**
  String get contactAIUserList;

  /// No description provided for @contactComment.
  ///
  /// In en, this message translates to:
  /// **'Comment'**
  String get contactComment;

  /// No description provided for @contactBirthday.
  ///
  /// In en, this message translates to:
  /// **'Birthday'**
  String get contactBirthday;

  /// No description provided for @contactPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get contactPhone;

  /// No description provided for @contactMail.
  ///
  /// In en, this message translates to:
  /// **'E-Mail'**
  String get contactMail;

  /// No description provided for @contactSignature.
  ///
  /// In en, this message translates to:
  /// **'Signature'**
  String get contactSignature;

  /// No description provided for @contactMessageNotice.
  ///
  /// In en, this message translates to:
  /// **'MessageNotice'**
  String get contactMessageNotice;

  /// No description provided for @contactAddToBlacklist.
  ///
  /// In en, this message translates to:
  /// **'Add Black List'**
  String get contactAddToBlacklist;

  /// No description provided for @contactChat.
  ///
  /// In en, this message translates to:
  /// **'Go Chat'**
  String get contactChat;

  /// No description provided for @contactDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete Friend'**
  String get contactDelete;

  /// No description provided for @contactDeleteSpecificFriend.
  ///
  /// In en, this message translates to:
  /// **'Delete\"{userName}\"'**
  String contactDeleteSpecificFriend(String userName);

  /// No description provided for @contactCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get contactCancel;

  /// No description provided for @contactAddFriend.
  ///
  /// In en, this message translates to:
  /// **'Add Friend'**
  String get contactAddFriend;

  /// No description provided for @contactYouWillNeverReceiveAnyMessageFromThosePerson.
  ///
  /// In en, this message translates to:
  /// **'You will never receive any message from those person'**
  String get contactYouWillNeverReceiveAnyMessageFromThosePerson;

  /// No description provided for @contactRelease.
  ///
  /// In en, this message translates to:
  /// **'Release'**
  String get contactRelease;

  /// No description provided for @contactUserSelector.
  ///
  /// In en, this message translates to:
  /// **'User Selector'**
  String get contactUserSelector;

  /// No description provided for @contactSureWithCount.
  ///
  /// In en, this message translates to:
  /// **'Done({count})'**
  String contactSureWithCount(String count);

  /// No description provided for @contactSelectAsMost.
  ///
  /// In en, this message translates to:
  /// **'Selected too many users'**
  String get contactSelectAsMost;

  /// No description provided for @contactClean.
  ///
  /// In en, this message translates to:
  /// **'Clean'**
  String get contactClean;

  /// No description provided for @contactAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get contactAccept;

  /// No description provided for @contactAccepted.
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get contactAccepted;

  /// No description provided for @contactRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get contactRejected;

  /// No description provided for @contactIgnored.
  ///
  /// In en, this message translates to:
  /// **'Ignored'**
  String get contactIgnored;

  /// No description provided for @contactExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get contactExpired;

  /// No description provided for @contactReject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get contactReject;

  /// No description provided for @contactYouAreNowFriends.
  ///
  /// In en, this message translates to:
  /// **'I have added you as a friend'**
  String get contactYouAreNowFriends;

  /// No description provided for @contactHeIsNowFriends.
  ///
  /// In en, this message translates to:
  /// **'You have added the other person as a friend.'**
  String get contactHeIsNowFriends;

  /// No description provided for @contactApplyFrom.
  ///
  /// In en, this message translates to:
  /// **'Friend apply {user}'**
  String contactApplyFrom(String user);

  /// No description provided for @contactSomeoneInviteYourJoinTeam.
  ///
  /// In en, this message translates to:
  /// **'{user} had invited you to join {team}'**
  String contactSomeoneInviteYourJoinTeam(String user, String team);

  /// No description provided for @contactSomeAcceptYourApply.
  ///
  /// In en, this message translates to:
  /// **'{user} had accepted your apply'**
  String contactSomeAcceptYourApply(String user);

  /// No description provided for @contactSomeRejectYourApply.
  ///
  /// In en, this message translates to:
  /// **'{user} had rejected your apply'**
  String contactSomeRejectYourApply(String user);

  /// No description provided for @contactSomeAcceptYourInvitation.
  ///
  /// In en, this message translates to:
  /// **'{user} had accepted your invitation'**
  String contactSomeAcceptYourInvitation(String user);

  /// No description provided for @contactSomeRejectYourInvitation.
  ///
  /// In en, this message translates to:
  /// **'{user} had rejected your invitation'**
  String contactSomeRejectYourInvitation(String user);

  /// No description provided for @contactSomeAddYourAsFriend.
  ///
  /// In en, this message translates to:
  /// **'{user} have add you as friend'**
  String contactSomeAddYourAsFriend(String user);

  /// No description provided for @contactSomeoneApplyJoinTeam.
  ///
  /// In en, this message translates to:
  /// **'{user} apply join {team}'**
  String contactSomeoneApplyJoinTeam(String user, String team);

  /// No description provided for @contactSomeRejectYourTeamApply.
  ///
  /// In en, this message translates to:
  /// **'{user} rejected your team apply'**
  String contactSomeRejectYourTeamApply(String user);

  /// No description provided for @contactSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get contactSave;

  /// No description provided for @contactHaveSendApply.
  ///
  /// In en, this message translates to:
  /// **'Apply have been sent'**
  String get contactHaveSendApply;

  /// No description provided for @systemVerifyMessageEmpty.
  ///
  /// In en, this message translates to:
  /// **'Verify Message Empty'**
  String get systemVerifyMessageEmpty;

  /// No description provided for @verifyAgreeMessageText.
  ///
  /// In en, this message translates to:
  /// **'I accepted your friend request. Let\'s chat!'**
  String get verifyAgreeMessageText;

  /// No description provided for @verifyMessageHaveBeenHandled.
  ///
  /// In en, this message translates to:
  /// **'Already done on other devices'**
  String get verifyMessageHaveBeenHandled;

  /// No description provided for @operationFailed.
  ///
  /// In en, this message translates to:
  /// **'Handle Fail:{code}'**
  String operationFailed(String code);

  /// No description provided for @contactSelectEmptyTip.
  ///
  /// In en, this message translates to:
  /// **'No Member'**
  String get contactSelectEmptyTip;

  /// No description provided for @contactFriendEmpty.
  ///
  /// In en, this message translates to:
  /// **'No Friend'**
  String get contactFriendEmpty;

  /// No description provided for @contactUserOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get contactUserOnline;

  /// No description provided for @contactUserOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get contactUserOffline;

  /// No description provided for @myFriend.
  ///
  /// In en, this message translates to:
  /// **'MY FRIENDS'**
  String get myFriend;

  /// No description provided for @aiUsers.
  ///
  /// In en, this message translates to:
  /// **'AI USERS'**
  String get aiUsers;

  /// No description provided for @aiUsersEmpty.
  ///
  /// In en, this message translates to:
  /// **'No AIUser'**
  String get aiUsersEmpty;

  /// No description provided for @team.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get team;

  /// No description provided for @friend.
  ///
  /// In en, this message translates to:
  /// **'Friend'**
  String get friend;

  /// No description provided for @teamJoinApply.
  ///
  /// In en, this message translates to:
  /// **'Apply to join:{teamName}'**
  String teamJoinApply(String teamName);

  /// No description provided for @teamJoinApplyReject.
  ///
  /// In en, this message translates to:
  /// **'Reject your Apply join:{teamName}'**
  String teamJoinApplyReject(String teamName);

  /// No description provided for @teamJoinInvitation.
  ///
  /// In en, this message translates to:
  /// **'Invite you join:{teamName}'**
  String teamJoinInvitation(String teamName);

  /// No description provided for @teamJoinInvitationReject.
  ///
  /// In en, this message translates to:
  /// **'Reject your Invitation for :{teamName}'**
  String teamJoinInvitationReject(String teamName);

  /// No description provided for @teamJoinedTip.
  ///
  /// In en, this message translates to:
  /// **'You have joined the group'**
  String get teamJoinedTip;

  /// No description provided for @teamMemberLimited.
  ///
  /// In en, this message translates to:
  /// **'Team member limited.'**
  String get teamMemberLimited;

  /// No description provided for @teamMemberAlreadyExist.
  ///
  /// In en, this message translates to:
  /// **'Team member already exist'**
  String get teamMemberAlreadyExist;

  /// No description provided for @teamNotExist.
  ///
  /// In en, this message translates to:
  /// **'Team have Dismissed'**
  String get teamNotExist;

  /// No description provided for @teamVerifyNoPermission.
  ///
  /// In en, this message translates to:
  /// **'Have No Permission'**
  String get teamVerifyNoPermission;

  /// No description provided for @contactNoConversation.
  ///
  /// In en, this message translates to:
  /// **'No conversations'**
  String get contactNoConversation;

  /// No description provided for @contactFriendRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Friend request sent'**
  String get contactFriendRequestSent;

  /// No description provided for @contactAddFriendSuccess.
  ///
  /// In en, this message translates to:
  /// **'Added successfully!'**
  String get contactAddFriendSuccess;

  /// No description provided for @contactNoPermissionAddFriend.
  ///
  /// In en, this message translates to:
  /// **'No permission to add friend'**
  String get contactNoPermissionAddFriend;

  /// No description provided for @contactServiceException.
  ///
  /// In en, this message translates to:
  /// **'Service exception'**
  String get contactServiceException;

  /// No description provided for @contactNoChatHistory.
  ///
  /// In en, this message translates to:
  /// **'No chat history'**
  String get contactNoChatHistory;

  /// No description provided for @contactClearHistorySuccess.
  ///
  /// In en, this message translates to:
  /// **'Chat history cleared'**
  String get contactClearHistorySuccess;

  /// No description provided for @contactClearHistoryFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to clear chat history'**
  String get contactClearHistoryFailed;

  /// No description provided for @contactClearHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear chat history'**
  String get contactClearHistoryTitle;

  /// No description provided for @contactClearHistoryContent.
  ///
  /// In en, this message translates to:
  /// **'Clear chat history for this conversation?'**
  String get contactClearHistoryContent;

  /// No description provided for @contactConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get contactConfirm;

  /// No description provided for @contactFindChatContent.
  ///
  /// In en, this message translates to:
  /// **'Find chat content'**
  String get contactFindChatContent;

  /// No description provided for @contactDoNotDisturb.
  ///
  /// In en, this message translates to:
  /// **'Do not disturb'**
  String get contactDoNotDisturb;

  /// No description provided for @contactStickConversation.
  ///
  /// In en, this message translates to:
  /// **'Pin conversation'**
  String get contactStickConversation;

  /// No description provided for @contactBlockUser.
  ///
  /// In en, this message translates to:
  /// **'Block user'**
  String get contactBlockUser;

  /// No description provided for @contactClearChatHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear chat history'**
  String get contactClearChatHistory;

  /// No description provided for @contactDeleteFriendAction.
  ///
  /// In en, this message translates to:
  /// **'Delete friend'**
  String get contactDeleteFriendAction;

  /// No description provided for @contactBlacklistNotice.
  ///
  /// In en, this message translates to:
  /// **'Added to blacklist, you will no longer receive messages'**
  String get contactBlacklistNotice;

  /// No description provided for @contactNickname.
  ///
  /// In en, this message translates to:
  /// **'Nickname'**
  String get contactNickname;

  /// No description provided for @contactSendMessage.
  ///
  /// In en, this message translates to:
  /// **'Send message'**
  String get contactSendMessage;

  /// No description provided for @contactProfileEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get contactProfileEdit;

  /// No description provided for @contactSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search contacts'**
  String get contactSearchHint;

  /// No description provided for @contactLastOnline.
  ///
  /// In en, this message translates to:
  /// **'Last online: {time}'**
  String contactLastOnline(String time);

  /// No description provided for @contactSearchTeamHint.
  ///
  /// In en, this message translates to:
  /// **'Search groups'**
  String get contactSearchTeamHint;
}

class _ContactKitClientLocalizationsDelegate
    extends LocalizationsDelegate<ContactKitClientLocalizations> {
  const _ContactKitClientLocalizationsDelegate();

  @override
  Future<ContactKitClientLocalizations> load(Locale locale) {
    return SynchronousFuture<ContactKitClientLocalizations>(
        lookupContactKitClientLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'vi', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_ContactKitClientLocalizationsDelegate old) => false;
}

ContactKitClientLocalizations lookupContactKitClientLocalizations(
    Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return ContactKitClientLocalizationsEn();
    case 'vi':
      return ContactKitClientLocalizationsVi();
    case 'zh':
      return ContactKitClientLocalizationsZh();
  }

  throw FlutterError(
      'ContactKitClientLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
