// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:common/global.dart';
import 'package:laicai_chat/src/notifications/message_notification_helper.dart';
import 'package:nim_chatkit/repo/config_repo.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:path_provider/path_provider.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:netease_common_ui/base/default_language.dart';

class IMDemoConfig {
  //云信IM appKey
  static const AppKey = '019b15b801340582667e5ad74a08a449'; // 1

  //高德Android Key
  static const AMapAndroid = 'your amap android key';

  //高德IOS Key
  static const AMapIOS = 'your amap ios key';

  //高德Web服务端 Key，用于生成静态图
  static const AMapWeb = 'your amap web key';
}

class NIMSDKOptionsConfig {
  static String getCustomPushContentKey() {
    if (CommonUIDefaultLanguage.commonDefaultLanguage == languageZh) {
      return 'cn';
    }
    if (CommonUIDefaultLanguage.commonDefaultLanguage == languageEn) {
      return 'en';
    }
    if (CommonUIDefaultLanguage.commonDefaultLanguage == 'vi') {
      return 'vn';
    }

    return 'en';
  }

  static Future<NIMSDKOptions?> getSDKOptions(String appKey) async {
    NIMSDKOptions? options;
    final enableCloudConversation = await IMKitClient.enableCloudConversation;
    if (Platform.isAndroid) {
      final directory = await getExternalStorageDirectory();
      NIMStatusBarNotificationConfig config =
          await loadStatusBarNotificationConfig();
      options = NIMAndroidSDKOptions(
        appKey: appKey,
        shouldSyncStickTopSessionInfos: true,
        enableTeamMessageReadReceipt: true,
        enableFcs: false,
        sdkRootDir: directory != null ? '${directory.path}/NIMFlutter' : null,
        notificationConfig: config,
        preLoadServers: true,
        shouldConsiderRevokedMessageUnreadCount: true,
        shouldSyncUnreadCount: true,
        enablePreloadMessageAttachment: false,
        enableV2CloudConversation: enableCloudConversation,
        mixPushConfig: _buildMixPushConfig(),
        enableMessageNotifierCustomization: true,
        makeNotifyContentProvider: MessageNotificationHelper.buildNotifyContent,
        makeTickerProvider: MessageNotificationHelper.buildNotifyTicker,
        enableUserInfoProvider: true,
        avatarForMessageNotifierProvider:
            MessageNotificationHelper.buildAvatarForMessageNotifier,
        displayNameForMessageNotifierProvider:
            MessageNotificationHelper.buildDisplayNameForMessageNotifier,
        displayTitleForMessageNotifierProvider:
            MessageNotificationHelper.buildTitleForMessageNotifier,
        enableReportLogAutomatically: true,
        serverConfig: Global.serverConfig,
        // customPushContentType: getCustomPushContentKey(),
      );
      ConfigRepo.saveStatusBarNotificationConfig(config, saveToNative: false);
    } else if (Platform.isIOS) {
      final directory = await getApplicationDocumentsDirectory();
      options = NIMIOSSDKOptions(
        appKey: appKey,
        shouldSyncStickTopSessionInfos: true,
        enableTeamMessageReadReceipt: true,
        sdkRootDir: '${directory.path}/NIMFlutter',
        apnsCername: 'hxjios',
        pkCername: '',
        shouldConsiderRevokedMessageUnreadCount: true,
        shouldSyncUnreadCount: true,
        enableTeamReceipt: true,
        enablePreloadMessageAttachment: false,
        enableV2CloudConversation: enableCloudConversation,
        maximumLogDays: 3,
        enableReportLogAutomatically: true,
        serverConfig: Global.serverConfig,
      );
    } else {
      final basicOption = NIMBasicOption(
        logReserveDays: 3,
        sdkLogLevel: NIMSDKLogLevel.nimSdkLogLevelError,
      );
      final windowsLocalAppData = Platform.environment['LOCALAPPDATA'];
      final macHome = Platform.environment['HOME'];
      final sdkRootDir = Platform.isWindows
          ? (windowsLocalAppData != null && windowsLocalAppData.isNotEmpty
              ? '$windowsLocalAppData${Platform.pathSeparator}${Global.dirName}${Platform.pathSeparator}${Global.dirName}-$appKey'
              : null)
          : (macHome != null && macHome.isNotEmpty
              ? '$macHome/Library/Application Support/${Global.dirName}-$appKey'
              : null);
      options = NIMPCSDKOptions(
        appKey: appKey,
        basicOption: basicOption,
        sdkRootDir: sdkRootDir,
        privateServerOption: Global.privateServerOption,
      );
    }
    return options;
  }

  static Future<NIMStatusBarNotificationConfig>
      loadStatusBarNotificationConfig() async {
    final config = await ConfigRepo.getStatusBarNotificationConfig();
    if (config == null) {
      return NIMStatusBarNotificationConfig(
        notificationEntranceClassName: 'com.huixiangjia.chat.MainActivity',
        notificationExtraType: NIMNotificationExtraType.jsonArrStr,
        notificationFoldStyle: NIMNotificationFoldStyle.expand,
      );
    } else {
      if (config.notificationFoldStyle != NIMNotificationFoldStyle.expand) {
        return NIMStatusBarNotificationConfig(
          notificationEntranceClassName: 'com.huixiangjia.chat.MainActivity',
          notificationExtraType: NIMNotificationExtraType.jsonArrStr,
          notificationFoldStyle: NIMNotificationFoldStyle.expand,
        );
      }
      config.notificationEntranceClassName =
          'com.huixiangjia.chat.MainActivity';
      config.notificationExtraType = NIMNotificationExtraType.jsonArrStr;
      return config;
    }
  }

  static NIMMixPushConfig? _buildMixPushConfig() {
    //todo Android推送配置，请这是自己的信息
    return NIMMixPushConfig(
        // fcmCertificateName: 'vinigiftfcm',
        // // xiaomi
        // xmAppId: 'xmAppId',
        // xmAppKey: 'xmAppKey',
        // xmCertificateName: 'xmCertificateName',
        // // huawei
        // hwAppId: '116583155',
        // hwCertificateName: 'com.huixiangjia.chat.hw',
        // // meizu
        // mzAppId: 'mzAppId',
        // mzAppKey: 'mzAppKey',
        // mzCertificateName: 'mzCertificateName',
        // // vivo
        // vivoCertificateName: 'vivoCertificateName',
        // // oppo
        // oppoAppId: 'oppoAppId',
        // oppoAppKey: 'oppoAppKey',
        // oppoAppSecret: 'oppoAppSecret',
        // oppoCertificateName: 'oppoCertificateName',
        );
  }
}
