// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:im_demo/src/notifications/message_notification_helper.dart';
import 'package:nim_chatkit/repo/config_repo.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:path_provider/path_provider.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:netease_common_ui/base/default_language.dart';

class IMDemoConfig {
  //云信IM appKey
  static const AppKey = '283771062d958a957bd3d229c56a584c'; // 1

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
        enableUserInfoProvider: true,
        avatarForMessageNotifierProvider:
            MessageNotificationHelper.buildAvatarForMessageNotifier,
        displayNameForMessageNotifierProvider:
            MessageNotificationHelper.buildDisplayNameForMessageNotifier,
        displayTitleForMessageNotifierProvider:
            MessageNotificationHelper.buildTitleForMessageNotifier,
        customPushContentType: getCustomPushContentKey(),
      );
      print("ddd==${getCustomPushContentKey()}");
      ConfigRepo.saveStatusBarNotificationConfig(config, saveToNative: false);
    } else if (Platform.isIOS) {
      final directory = await getApplicationDocumentsDirectory();
      options = NIMIOSSDKOptions(
        appKey: appKey,
        shouldSyncStickTopSessionInfos: true,
        enableTeamMessageReadReceipt: true,
        sdkRootDir: '${directory.path}/NIMFlutter',
        apnsCername: 'product',
        pkCername: '',
        shouldConsiderRevokedMessageUnreadCount: true,
        shouldSyncUnreadCount: true,
        enableTeamReceipt: true,
        enablePreloadMessageAttachment: false,
        enableV2CloudConversation: enableCloudConversation,
      );
    } else {
      final basicOption = NIMBasicOption();
      options = NIMPCSDKOptions(appKey: appKey, basicOption: basicOption);
    }
    return options;
  }

  static Future<NIMStatusBarNotificationConfig>
      //todo 设置Android通知栏点击跳转类
      loadStatusBarNotificationConfig() async {
    final config = await ConfigRepo.getStatusBarNotificationConfig();
    if (config == null) {
      return NIMStatusBarNotificationConfig(
          notificationEntranceClassName: 'com.laicai.im.MainActivity',
          notificationExtraType: NIMNotificationExtraType.jsonArrStr);
    } else {
      config.notificationEntranceClassName = 'com.laicai.im.MainActivity';
      config.notificationExtraType = NIMNotificationExtraType.jsonArrStr;
      return config;
    }
  }

  static NIMMixPushConfig? _buildMixPushConfig() {
    //todo Android推送配置，请这是自己的信息
    return NIMMixPushConfig(
      // // xiaomi
      // xmAppId: 'xmAppId',
      // xmAppKey: 'xmAppKey',
      // xmCertificateName: 'xmCertificateName',
      // // huawei
      // hwAppId: 'hwAppId',
      // hwCertificateName: 'hwCertificateName',
      // // meizu
      // mzAppId: 'mzAppId',
      // mzAppKey: 'mzAppKey',
      // mzCertificateName: 'mzCertificateName',
      // // fcm
      fcmCertificateName: 'com.laicai.im.gg',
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
