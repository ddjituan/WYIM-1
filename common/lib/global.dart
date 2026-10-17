import 'dart:io';

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:nim_conversationkit_ui/model/conversation_info.dart';
import 'package:nim_conversationkit_ui/view_model/conversation_view_model.dart';
import 'package:common/user_type.dart';
import 'package:nim_core_v2/nim_core.dart';

class Global {
  static String appName = "云迹岛";

<<<<<<< HEAD
<<<<<<< HEAD
  static String appVersion = "101102";
=======
  static String appVersion = "101501";
>>>>>>> bce074ae (更新版本号)
=======
  static String appVersion = "101701";
>>>>>>> 5458ba3b (gxbbh)

  static late String appBundleId;

  static Future<void> initAppInfo() async {
    final packageInfo = await PackageInfo.fromPlatform();
    appBundleId = packageInfo.packageName;
  }

  static ConversationViewModel? conversationViewModel;

  static bool isOut = false;

  static bool enableNormalRevoke = true;
  static bool enableVoiceToText = true;

  static bool enableMoneyFeatures = true;

  /// 为 false 时隐藏会员等级展示（昵称前缀、等级样式及「角色等级」入口）。
  static bool enableMemberLevelFuture = true;

  static NIMServerConfig? get serverConfig => isOut
      ? NIMServerConfig(
          defaultLink: "link-sg.netease.im:7000",
          lbs: "https://lbs.netease.im/lbs/conf.jsp",
          nosUploadLbs: "https://wannos.127.net/lbs",
          nosUploadDefaultLink: "https://nosup-hz1.127.net",
          nosDownloadUrlFormat: "{bucket}-nosdn.netease.im/{object}",
          nosUpload: "nosup-hz1.127.net",
          nosSupportHttps: true,
        )
      : null;

  static NIMPrivateServerOption? get privateServerOption => isOut
      ? NIMPrivateServerOption(
          ipProtocolVersion: NIMIPProtocolVersion.NIMIPProtocolVersionIPv4,
          lbsAddresses: ['https://lbs.netease.im/lbs/conf.jsp'],
          nosLbsAddress: 'https://wannos.127.net/lbs',
          defaultLinkAddress:
              'IPv6 default link address, e.g. link.netease.im:8080',
          defaultLinkAddressIpv6: 'IPv6 default link address',
          defaultNosUploadAddress: 'https://nosup-hz1.127.net',
          defaultNosUploadHost: 'nosup-hz1.127.net',
          nosDownloadAddress: '{bucket}-nosdn.netease.im/{object}',
          nosAccelerateHosts: ['nos.netease.com'],
          nosAccelerateAddress: '{bucket}-nosdn.netease.im/{object}',
          asymmetricEncryptionKeyA: '10001',
          asymmetricEncryptionKeyB: 'Public key',
          asymmetricEncryptionKeyVersion: 0,
        )
      : null;

  static String pushLanguage = 'zh';
  // static String pushLanguage = 'en';
  // static String pushLanguage = 'vi';
  static String dirName = "laicaiIM";
  static bool useInviteCode = false;

  /// 为 true 时所有账号在群设置展示成员人数；为 false 时仅内部号展示。
  static bool showTeamSettingsMembersCount = false;

  static bool shouldShowTeamSettingsMembersCount(int? userType) {
    if (showTeamSettingsMembersCount) {
      return true;
    }
    return (userType ?? CustomUserType.normal) == CustomUserType.admin;
  }

  static bool get useProxy => pushLanguage == 'zh';
  static String get pushContent {
    switch (pushLanguage) {
      case 'zh':
        return '你收到一条新消息';
      case 'vi':
        return 'Bạn có một tin nhắn mới';
      default:
        return 'You have a new message';
    }
  }

  /// 撤回消息推送文案（随 [pushLanguage]）。
  static String get revokePushContent {
    switch (pushLanguage) {
      case 'zh':
        return '撤回了一条消息';
      case 'vi':
        return 'Đã thu hồi một tin nhắn';
      default:
        return 'A message was recalled';
    }
  }

  static String? currentServerLocale;
  static String pushContentByLocale() {
    switch (currentServerLocale?.toLowerCase()) {
      case 'zh':
        return '你收到一条新消息';
      case 'vi':
        return 'Bạn có một tin nhắn mới';
      default:
        return 'You have a new message';
    }
  }

  static String revokePushContentByLocale() {
    switch (currentServerLocale?.toLowerCase()) {
      case 'zh':
        return '撤回了一条消息';
      case 'vi':
        return 'Đã thu hồi một tin nhắn';
      default:
        return 'A message was recalled';
    }
  }

  static String addFriendMessage() {
    final locale = Platform.isWindows || Platform.isMacOS
        ? currentServerLocale
        : pushLanguage;
    switch (locale) {
      case 'zh':
        return '我们已经是好友了,现在开始聊天吧~';
      case 'vi':
        return 'Chúng ta đã là bạn, bắt đầu trò chuyện nhé~';
      default:
        return 'Nice to meet you，let\'s chat!';
    }
  }

  static String agreeFriendMessage() {
    final locale = Platform.isWindows || Platform.isMacOS
        ? currentServerLocale
        : pushLanguage;
    switch (locale) {
      case 'zh':
        return '我通过了你的好友申请，现在可以开始聊天了';
      case 'vi':
        return 'Tôi đã đồng ý lời mời kết bạn, chúng ta có thể bắt đầu trò chuyện';
      default:
        return 'I accepted your friend request. Let\'s chat!';
    }
  }

  static String aitAllText() {
    final locale = Platform.isWindows || Platform.isMacOS
        ? currentServerLocale
        : pushLanguage;
    switch (locale) {
      case 'zh':
        return '所有人';
      default:
        return 'All';
    }
  }

  static bool startDataSync = false;
  static final ValueNotifier<String> conversationTitleNotifier =
      ValueNotifier<String>('');
  static NIMLoginStatus loginStatus = NIMLoginStatus.loginStatusLogined;

  static List<ConversationInfo>? conversationList = [];
}
