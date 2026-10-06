// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:async';
import 'dart:io';

import 'package:common/common.dart';
import 'package:flutter/services.dart';
import 'package:laicai_chat/src/auth/auto_login_storage.dart';
import 'package:laicai_chat/src/mine/mobile_about.dart';
import 'package:laicai_chat/src/mine/setting/language_setting.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:netease_common_ui/ui/background.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:flutter/material.dart';
import 'package:laicai_chat/l10n/S.dart';
import 'package:laicai_chat/src/mine/about.dart';
import 'package:laicai_chat/src/mine/notification_and_sound_page.dart';
import 'package:laicai_chat/src/mine/data_and_storage_page.dart';
import 'package:laicai_chat/src/mine/other_settings_page.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:laicai_chat/src/home/splash_page.dart';
import 'package:netease_common_ui/ui/dialog.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:laicai_chat/src/mine/security/security_settings_page.dart';
import 'package:laicai_chat/src/mine/user_info_page.dart';
import 'package:laicai_chat/src/mine/wallet_page.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';

class MinePage extends StatefulWidget {
  const MinePage({Key? key}) : super(key: key);

  @override
  State<StatefulWidget> createState() => _MinePageState();
}

class _MinePageState extends State<MinePage> {
  NIMUserInfo? _userInfo;

  IMLoginService _loginService = getIt<IMLoginService>();

  List<StreamSubscription> _subs = [];

  @override
  void initState() {
    super.initState();

    //数据同步完成之后再请求更新信息

    _refreshUserInfo();
    _subs.addAll([
      NimCore.instance.loginService.onDataSync.listen((event) {
        if (event.type == NIMDataSyncType.nimDataSyncMain &&
            event.state == NIMDataSyncState.nimDataSyncStateCompleted) {
          _refreshUserInfo();
        }
      }),
      NimCore.instance.userService.onUserProfileChanged.listen((event) {
        for (var user in event) {
          if (user.accountId == _userInfo?.accountId) {
            _userInfo = user;
            setState(() {});
          }
        }
      })
    ]);
  }

  void _refreshUserInfo() {
    _loginService.getUserInfo().then((value) {
      setState(() {
        _userInfo = value;
      });
    });
  }

  @override
  void dispose() {
    _subs.length > 0 ? _subs.forEach((element) => element.cancel()) : null;
    _subs.clear();
    super.dispose();
  }

  Widget _divider() {
    return const Divider(
      height: 6,
      thickness: 6,
      color: Color(0xffeff1f4),
    );
  }

  Widget _buildContent(BuildContext context) {
    Widget arrow = CommonSvgPicture.asset(
      'assets/ic_right_arrow.svg',
      height: 16,
      width: 16,
    );

    var nick = _loginService.userInfo?.name?.trim().isNotEmpty == true
        ? _loginService.userInfo?.name?.trim()
        : null;
    return Container(
      color: Colors.white,
      child: SingleChildScrollView(
        child: Column(
          children: [
            if (Platform.isAndroid || Platform.isIOS)
              const SizedBox(
                height: 56,
              ),
            InkWell(
              onTap: () async {
                await NavigationHelper.pushPage(
                  context,
                  (context) => const UserInfoPage(),
                );
                if (!mounted) {
                  return;
                }
                setState(() {});
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 36),
                child: Row(
                  children: [
                    const SizedBox(
                      width: 20,
                    ),
                    CustomAvatar(
                      height: 60,
                      width: 60,
                      name: _loginService.userInfo?.name
                          .or(_loginService.userInfo?.accountId),
                      fontSize: 22,
                      avatar:
                          _loginService.userInfo?.avatar ?? _userInfo?.avatar,
                      bgCode: CustomAvatarColor.avatarColor(
                          content: _loginService.userInfo?.accountId ?? "A"),
                    ),
                    const SizedBox(
                      width: 16,
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          MemberLevelName(
                            name:
                                nick ?? _loginService.userInfo?.accountId ?? '',
                            accountId: _loginService.userInfo?.accountId,
                            level: _loginService.userInfo?.mobile ??
                                _userInfo?.mobile,
                            style: const TextStyle(
                                fontSize: 18,
                                color: CommonColors.color_333333,
                                fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(
                            height: 2,
                          ),
                          GestureDetector(
                            onTap: () {
                              Clipboard.setData(ClipboardData(
                                  text:
                                      _loginService.userInfo?.accountId ?? ''));
                              ChatToast.toast(S.of(context).actionCopySuccess);
                            },
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Text(
                                  S.of(context).tabMineAccount(
                                      _loginService.userInfo?.accountId ?? ''),
                                  style: const TextStyle(
                                      fontSize: 16,
                                      color: CommonColors.color_333333),
                                ),
                                const SizedBox(
                                  width: 6,
                                ),
                                CommonImage.asset(
                                  'assets/ic_copy.png',
                                  height: 16,
                                  width: 16,
                                )
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(right: 36.0),
                      child: arrow,
                    )
                  ],
                ),
              ),
            ),
            // _divider(),
            // CardBackground(
            //   child: Column(
            //     children: ListTile.divideTiles(
            //       context: context,
            //       tiles: [
            //         ListTile(
            //           contentPadding:
            //               const EdgeInsets.symmetric(horizontal: 20),
            //           leading: CommonSvgPicture.asset(
            //             'assets/ic_collect.svg',
            //             width: 24,
            //           ),
            //           title: Text(
            //             S.of(context).mineCollect,
            //             style: const TextStyle(
            //               fontSize: 16,
            //               color: CommonColors.color_333333,
            //             ),
            //           ),
            //           trailing: arrow,
            //           onTap: () {
            //             NavigationHelper.pushNamed(
            //               context,
            //               RouterConstants.PATH_CHAT_COLLECTION_LIST_PAGE,
            //             );
            //           },
            //         ),
            //       ],
            //     ).toList(),
            //   ),
            // ),
            if (Global.enableMoneyFeatures) ...[
              _divider(),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                leading: SizedBox(
                  width: 24,
                  height: 24,
                  child: Icon(
                    Icons.account_balance_wallet_outlined,
                    size: 24,
                    color: Colors.orange.shade700,
                  ),
                ),
                title: Text(
                  S.of(context).mineWallet,
                  style: const TextStyle(
                    fontSize: 16,
                    color: CommonColors.color_333333,
                  ),
                ),
                trailing: arrow,
                onTap: () {
                  NavigationHelper.pushPage(
                    context,
                    (context) => const WalletPage(),
                  );
                },
              ),
            ],
            _divider(),
            ...ListTile.divideTiles(context: context, tiles: [
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                leading: CommonSvgPicture.asset(
                  'assets/ic_alert_and_sound.svg',
                  width: 24,
                ),
                title: Text(S.of(context).notificationSoundTitle),
                trailing: arrow,
                onTap: () {
                  NavigationHelper.pushPage(
                    context,
                    (context) => const NotificationAndSoundPage(),
                  );
                },
              ),
              // ListTile(
              //   contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              //   leading: CommonSvgPicture.asset(
              //     'assets/ic_privacy.svg',
              //     width: 24,
              //     colorFilter: ColorFilter.mode(
              //       Colors.amber,
              //       BlendMode.srcIn,
              //     ),
              //   ),
              //   title: Text("隐私设置"),
              //   trailing: arrow,
              //   onTap: () {},
              // ),
              // _divider(),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                leading: CommonSvgPicture.asset(
                  'assets/ic_security.svg',
                  width: 24,
                  colorFilter: ColorFilter.mode(
                    Colors.cyan,
                    BlendMode.srcIn,
                  ),
                ),
                title: Text(S.of(context).securitySettingsTitle),
                trailing: arrow,
                onTap: () {
                  NavigationHelper.pushPage(
                    context,
                    (context) => SecuritySettingsPage(
                      userInfo: _userInfo,
                    ),
                  );
                },
              ),
              // ListTile(
              //   contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              //   leading: CommonSvgPicture.asset(
              //     'assets/ic_collect.svg',
              //     width: 24,
              //   ),
              //   title: Text("登录设备管理"),
              //   trailing: arrow,
              //   onTap: () {
              //     Navigator.push(
              //         context,
              //         MaterialPageRoute(
              //             builder: (context) => const DeviceManagementPage()));
              //   },
              // ),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                leading: CommonSvgPicture.asset(
                  'assets/ic_data_and_storage.svg',
                  width: 24,
                  colorFilter: ColorFilter.mode(
                    Colors.teal,
                    BlendMode.srcIn,
                  ),
                ),
                title: Text(S.of(context).dataStorageTitle),
                trailing: arrow,
                onTap: () {
                  NavigationHelper.pushPage(
                    context,
                    (context) => const DataAndStoragePage(),
                  );
                },
              ),
              if (Platform.isMacOS || Platform.isWindows || Platform.isLinux)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                  leading: CommonSvgPicture.asset(
                    'assets/ic_user_setting.svg',
                    width: 24,
                    colorFilter: ColorFilter.mode(
                      Colors.blueGrey,
                      BlendMode.srcIn,
                    ),
                  ),
                  title: Text(S.of(context).otherSettingsTitle),
                  trailing: arrow,
                  onTap: () {
                    NavigationHelper.pushPage(
                      context,
                      (context) => const OtherSettingsPage(),
                    );
                  },
                ),
              _divider(),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                leading: CommonSvgPicture.asset(
                  'assets/ic_language.svg',
                  width: 24,
                  colorFilter: ColorFilter.mode(
                    Colors.indigoAccent,
                    BlendMode.srcIn,
                  ),
                ),
                title: Text(S.of(context).language),
                trailing: arrow,
                onTap: () {
                  NavigationHelper.pushPage(
                    context,
                    (context) => const LanguageSettingPage(),
                  );
                },
              ),
              _divider(),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                leading: CommonSvgPicture.asset('assets/ic_about.svg'),
                title: Text(S.of(context).mineAbout),
                trailing: arrow,
                onTap: () {
                  NavigationHelper.pushPage(
                    context,
                    (context) => NavigationHelper.isDesktop
                        ? const AboutPage()
                        : const MobileAboutPage(),
                  );
                },
              ),
              // _divider(),
              // ListTile(
              //   contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              //   leading: CommonSvgPicture.asset(
              //     'assets/ic_user_setting.svg',
              //     width: 24,
              //   ),
              //   title: const Text('切换账号'),
              //   trailing: arrow,
              //   onTap: () {
              //     NavigationHelper.pushPage(
              //       context,
              //       (context) => const SwitchAccountPage(),
              //     );
              //   },
              // ),
              _divider(),
              ListTile(
                onTap: () async {
                  final confirm = await showCommonDialog(
                    context: context,
                    title: S.of(context).mineLogout,
                    content: S.of(context).logoutDialogContent,
                    positiveContent: S.of(context).logoutDialogAgree,
                  );
                  if (confirm != true) {
                    return;
                  }

                  await IMKitClient.logoutIM();
                  if (!mounted) {
                    return;
                  }
                  await AutoLoginStorage.disableAutoLogin();
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const SplashPage()),
                    (route) => false,
                  );
                },
                title: Center(
                  child: Text(
                    S.of(context).mineLogout,
                    style:
                        const TextStyle(fontSize: 16, color: Color(0xffe6605c)),
                  ),
                ),
              ),
              // ListTile(
              //   contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              //   leading: CommonSvgPicture.asset('assets/ic_user_setting.svg'),
              //   title: Text(S.of(context).mineSetting),
              //   trailing: arrow,
              //   onTap: () {
              //     Navigator.push(
              //         context,
              //         MaterialPageRoute(
              //             builder: (context) => const MineSettingPage()));
              //   },
              // ),
            ]).toList(),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final content = _buildContent(context);
    if (!NavigationHelper.isDesktop) {
      return content;
    }
    return Scaffold(
      backgroundColor: const Color(0xFFEFF1F4),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            width: 320,
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                right: BorderSide(color: Color(0xFFE4E6EB), width: 1),
              ),
            ),
            child: content,
          ),
          Expanded(
            child: Container(color: Colors.white),
          ),
        ],
      ),
    );
  }
}
