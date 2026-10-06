// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:io';
import 'dart:async';

import 'package:common/common.dart';
import 'package:common/error_code.dart';
import 'package:netease_common_ui/ui/background.dart';
import 'package:netease_common_ui/ui/dialog.dart';
import 'package:netease_common_ui/ui/photo.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:netease_common_ui/utils/connectivity_checker.dart';
import 'package:netease_common_ui/widgets/transparent_scaffold.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:nim_chatkit/services/user_info/user_info_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:laicai_chat/l10n/S.dart';
import 'package:laicai_chat/src/mine/enterprise_auth_page.dart';
import 'package:laicai_chat/src/mine/role_level_page.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:flutter_svg/svg.dart';
import 'package:file_picker/file_picker.dart';
import 'package:nim_teamkit_ui/helper/navigation_helper.dart';
import 'package:nim_teamkit_ui/view/pages/avatar_crop_page.dart';
import 'package:netease_common_ui/base/default_language.dart';

enum EditType { none, avatar, nick, gender, birthday, phone, email, sign }

const int male = 1;

const int female = 2;

const int genderUnknown = 0;

class UserInfoPage extends StatefulWidget {
  const UserInfoPage({Key? key}) : super(key: key);

  @override
  State<StatefulWidget> createState() => _UserInfoPageState();
}

class _UserInfoPageState extends State<UserInfoPage> {
  IMLoginService loginService = getIt<IMLoginService>();
  UserInfoProvider userInfoProvider = getIt<UserInfoProvider>();
  String title = '';
  EditType editType = EditType.none;
  late NIMUserInfo userInfo;
  late final TextEditingController _controller;

  Future<bool> _updateInfo(NIMUserUpdateParam params) async {
    if (!await haveConnectivity()) {
      return false;
    }
    final value = await userInfoProvider.updateUserInfo(params);
    if (!mounted) {
      return value.isSuccess;
    }
    if (value.isSuccess) {
      final result = await loginService.getUserInfo();
      if (result != null) {
        userInfo = result;
      }
      _backToPage();
      return true;
    }
    final s = S.of(context);
    String msg = ErrorCode.message(
      value.code,
      locale: CommonUIDefaultLanguage.commonDefaultLanguage,
    );
    switch (value.code) {
      case 20099:
        msg = s.commonServiceExceptionShort;
        break;
    }
    ChatToast.toast(msg);
    return false;
  }

  String? _localAvatarPath;
  bool _avatarUploading = false;
  bool _desktopAvatarPickerLocked = false;
  OverlayEntry? _avatarSuccessToastEntry;

  Future<void> _waitAvatarImageReady(String? avatarUrl) async {
    if (!mounted || avatarUrl == null || avatarUrl.isEmpty) {
      return;
    }
    try {
      await precacheImage(NetworkImage(avatarUrl), context);
    } catch (_) {
      // Keep the loading flow resilient even if precache fails.
    }
  }

  void _showAvatarUpdatedToast() {
    if (!mounted) {
      return;
    }
    _avatarSuccessToastEntry?.remove();
    _avatarSuccessToastEntry = null;

    final overlay = Overlay.of(context, rootOverlay: true);

    final text = S.of(context).userInfoAvatarUpdateSuccess;
    final entry = OverlayEntry(
      builder: (context) {
        return Material(
          color: Colors.transparent,
          child: IgnorePointer(
            ignoring: true,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Center(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 40),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.check_rounded,
                            size: 18,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            text,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    _avatarSuccessToastEntry = entry;
    overlay.insert(entry);
    Future<void>.delayed(const Duration(seconds: 1), () {
      if (!mounted || _avatarSuccessToastEntry != entry) {
        return;
      }
      entry.remove();
      _avatarSuccessToastEntry = null;
    });
  }

  Future<void> _uploadCustomAvatar(String path) async {
    if (!mounted) {
      return;
    }
    final s = S.of(context);
    setState(() {
      _localAvatarPath = path;
      _avatarUploading = true;
    });

    bool updateSuccess = false;
    try {
      final fileParams = NIMUploadFileParams(filePath: path);
      final task = await NimCore.instance.storageService
          .createUploadFileTask(fileParams);
      if (!task.isSuccess || task.data == null) {
        ChatToast.toast(
          ErrorCode.message(
            task.code,
            fallback: s.userInfoAvatarUploadFailed,
            locale: CommonUIDefaultLanguage.commonDefaultLanguage,
          ),
        );
        return;
      }

      final uploadUrl =
          await NimCore.instance.storageService.uploadFile(task.data!);
      if (!uploadUrl.isSuccess || uploadUrl.data?.isEmpty != false) {
        ChatToast.toast(
          ErrorCode.message(
            uploadUrl.code,
            fallback: s.userInfoAvatarUploadFailed,
            locale: CommonUIDefaultLanguage.commonDefaultLanguage,
          ),
        );
        return;
      }

      updateSuccess = await _updateInfo(
        NIMUserUpdateParam(avatar: uploadUrl.data),
      );
      if (updateSuccess) {
        await _waitAvatarImageReady(userInfo.avatar ?? uploadUrl.data);
      }
    } catch (e) {
      ChatToast.toast(s.userInfoAvatarUploadFailed);
    } finally {
      if (!mounted) {
        return;
      }
      setState(() {
        _avatarUploading = false;
        _localAvatarPath = null;
      });
      if (updateSuccess) {
        _showAvatarUpdatedToast();
      }
    }
  }

  Future<String?> _pickAvatarPath() async {
    if (Platform.isWindows || Platform.isMacOS) {
      if (_desktopAvatarPickerLocked) {
        return null;
      }
      _desktopAvatarPickerLocked = true;
      try {
        final result = await FilePicker.platform.pickFiles(
          allowMultiple: false,
          type: FileType.image,
        );
        if (result == null || result.files.isEmpty) {
          return null;
        }
        final path = result.files.single.path;
        if (path == null || path.isEmpty) {
          return null;
        }
        return path;
      } catch (_) {
        if (mounted) {
          ChatToast.toast(S.of(context).userInfoAvatarUploadFailed);
        }
        return null;
      } finally {
        _desktopAvatarPickerLocked = false;
      }
    }
    try {
      if (!mounted) {
        return null;
      }
      return await showPhotoSelector(context);
    } catch (e) {
      if (mounted) {
        ChatToast.toast(S.of(context).userInfoAvatarUploadFailed);
      }
      return null;
    }
  }

  Future<void> _onSelectCustomAvatar() async {
    if (!mounted) {
      return;
    }
    // final option = await _showAvatarSourceSheet();
    // if (option == null) {
    //   return;
    // }
    // String? path;
    // if (option == _AvatarMediaOption.photo) {
    //   path = await showPhotoSelector(context);
    // } else {
    //   final XFile? video =
    //       await _imagePicker.pickVideo(source: ImageSource.gallery);
    //   path = video?.path;
    // }
    final path = await _pickAvatarPath();
    if (!mounted) {
      return;
    }
    if (path == null || path.isEmpty) {
      return;
    }
    final editedPath = await NavigationHelper.pushPage<String?>(
      context,
      (ctx) => AvatarCropPage(imagePath: path),
    );
    if (!mounted) {
      return;
    }
    if (editedPath == null || editedPath.isEmpty) {
      return;
    }
    await _uploadCustomAvatar(editedPath);
  }

  _onEditClick(EditType type) async {
    if (!mounted) {
      return;
    }
    if (!await haveConnectivity()) {
      return;
    }
    if (type == EditType.avatar) {
      await _onSelectCustomAvatar();
      return;
    }
    if (type == EditType.birthday) {
      showDateTimePicker(context, userInfo.birthday, (time) {
        final updateParams = NIMUserUpdateParam(birthday: time);
        _updateInfo(updateParams);
      });
      return;
    }
    switch (type) {
      case EditType.nick:
        title = S.of(context).userInfoNickname;
        _controller.text = userInfo.name ?? '';
        break;
      case EditType.phone:
        title = S.of(context).userInfoPhone;
        _controller.text = userInfo.mobile ?? '';
        break;
      case EditType.email:
        title = S.of(context).userInfoEmail;
        _controller.text = userInfo.email ?? '';
        break;
      case EditType.sign:
        title = S.of(context).userInfoSign;
        _controller.text = userInfo.sign ?? '';
        break;
      case EditType.gender:
        title = S.of(context).userInfoSexual;
        break;
      default:
        break;
    }
    setState(() {
      editType = type;
    });
  }

  _onEditSave() {
    final updateParams = NIMUserUpdateParam();
    switch (editType) {
      case EditType.nick:
        updateParams.name = _controller.text.trim();
        break;
      case EditType.phone:
        updateParams.mobile = _controller.text;
        break;
      case EditType.email:
        updateParams.email = _controller.text;
        break;
      case EditType.sign:
        updateParams.sign = _controller.text;
        break;
      default:
        break;
    }
    _updateInfo(updateParams);
  }

  _backToPage() {
    setState(() {
      _controller.text = '';
      title = S.of(context).userInfoTitle;
      editType = EditType.none;
    });
  }

  int? _maxLength() {
    switch (editType) {
      case EditType.nick:
        return 64;
      case EditType.sign:
        return 50;
      case EditType.email:
        return 30;
      case EditType.phone:
        return 11;
      default:
        return null;
    }
  }

  TextInputType? _inputType() {
    if (editType == EditType.phone) {
      return TextInputType.phone;
    } else if (editType == EditType.email) {
      return TextInputType.emailAddress;
    }
    return null;
  }

  Widget _editTextInfo() {
    final maxLength = _maxLength();
    return CardBackground(
      child: TextField(
        style: const TextStyle(fontSize: 16, color: CommonColors.color_333333),
        decoration: InputDecoration(
          border: InputBorder.none,
          contentPadding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
          suffixIcon: IconButton(
            iconSize: 16,
            onPressed: () {
              _controller.clear();
            },
            icon: CommonSvgPicture.asset(
              'images/ic_clear.svg',
              package: 'nim_teamkit_ui',
            ),
          ),
        ),
        controller: _controller,
        keyboardType: _inputType(),
        inputFormatters: [
          if (maxLength != null) ComposingSafeLengthFormatter(maxLength),
        ],
      ),
    );
  }

  Widget _editGender() {
    TextStyle textStyle =
        const TextStyle(fontSize: 16, color: CommonColors.color_333333);
    _onGenderSelect(int genderEnum) {
      if (userInfo.gender == genderEnum) {
        return;
      }
      final updateParams = NIMUserUpdateParam(gender: genderEnum);
      _updateInfo(updateParams);
    }

    return CardBackground(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: ListTile.divideTiles(context: context, tiles: [
          ListTile(
            title: Text(
              S.of(context).sexualMale,
              style: textStyle,
            ),
            trailing: userInfo.gender == male
                ? const Icon(
                    Icons.check_rounded,
                    color: CommonColors.color_337eff,
                  )
                : null,
            onTap: () => _onGenderSelect(male),
          ),
          ListTile(
            title: Text(
              S.of(context).sexualFemale,
              style: textStyle,
            ),
            trailing: userInfo.gender == female
                ? const Icon(
                    Icons.check_rounded,
                    color: CommonColors.color_337eff,
                  )
                : null,
            onTap: () => _onGenderSelect(female),
          ),
        ]).toList(),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    if (loginService.userInfo != null) {
      userInfo = loginService.userInfo!;
    } else {
      userInfo = NIMUserInfo();
    }
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _avatarSuccessToastEntry?.remove();
    _avatarSuccessToastEntry = null;
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    bool isEditText = editType == EditType.nick ||
        editType == EditType.phone ||
        editType == EditType.email ||
        editType == EditType.sign;
    if (isEditText) {
      body = _editTextInfo();
    } else if (editType == EditType.gender) {
      body = _editGender();
    } else {
      body = _PersonalInfoPage(
        userInfo,
        _onEditClick,
        localAvatarPath: _localAvatarPath,
        isAvatarUploading: _avatarUploading,
      );
    }
    return TransparentScaffold(
      title: title.isEmpty ? S.of(context).userInfoTitle : title,
      leading: IconButton(
        icon: const Icon(
          Icons.arrow_back_ios_rounded,
          size: 26,
        ),
        onPressed: () {
          if (editType != EditType.none) {
            _backToPage();
          } else {
            Navigator.pop(context);
          }
        },
      ),
      actions: isEditText
          ? [
              Padding(
                padding: const EdgeInsets.only(right: 20),
                child: TextButton(
                    onPressed: _onEditSave,
                    child: Text(
                      S.of(context).userInfoComplete,
                      style: const TextStyle(
                          fontSize: 16, color: CommonColors.color_666666),
                    )),
              )
            ]
          : null,
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: body,
      ),
    );
  }
}

class _PersonalInfoPage extends StatelessWidget {
  const _PersonalInfoPage(
    this.userInfo,
    this.onEditClick, {
    this.localAvatarPath,
    required this.isAvatarUploading,
  });

  final NIMUserInfo userInfo;
  final Function(EditType type) onEditClick;
  final String? localAvatarPath;
  final bool isAvatarUploading;
  static const double _avatarSize = 36;
  static const double _avatarRadius = 3;

  Widget _buildAvatarPreview() {
    Widget avatar;
    if (localAvatarPath != null && localAvatarPath!.isNotEmpty) {
      avatar = ClipRRect(
        borderRadius: BorderRadius.circular(_avatarRadius),
        child: Image.file(
          File(localAvatarPath!),
          width: _avatarSize,
          height: _avatarSize,
          fit: BoxFit.cover,
        ),
      );
    } else {
      avatar = CustomAvatar(
        avatar: userInfo.avatar,
        name: userInfo.name ?? userInfo.accountId,
        bgCode: CustomAvatarColor.avatarColor(content: userInfo.accountId),
        height: _avatarSize,
        width: _avatarSize,
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(_avatarRadius),
      child: SizedBox(
        width: _avatarSize,
        height: _avatarSize,
        child: Stack(
          alignment: Alignment.center,
          children: [
            avatar,
            if (isAvatarUploading)
              Container(
                width: _avatarSize,
                height: _avatarSize,
                color: Colors.black45,
                child: const Center(
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget arrow = CommonSvgPicture.asset(
      'assets/ic_right_arrow.svg',
      height: 16,
      width: 16,
    );
    TextStyle styleLeft = const TextStyle(color: CommonColors.color_333333);
    TextStyle style = const TextStyle(fontSize: 12, color: Color(0xffa6adb6));
    List<Widget> userInfoTiles = [
      ListTile(
        title: Text(
          S.of(context).userInfoAvatar,
          style: styleLeft,
        ),
        trailing: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildAvatarPreview(),
            const SizedBox(
              width: 12,
            ),
            arrow
          ],
        ),
        onTap: () => onEditClick(EditType.avatar),
      ),
      ListTile(
        title: Text(S.of(context).userInfoNickname),
        trailing: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 200),
              child: Text(
                userInfo.name ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: style,
              ),
            ),
            const SizedBox(
              width: 12,
            ),
            arrow
          ],
        ),
        onTap: () => onEditClick(EditType.nick),
      ),
      ListTile(
        title: Text(S.of(context).userInfoAccount),
        trailing: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              userInfo.accountId ?? '',
              style: style,
            ),
            const SizedBox(
              width: 12,
            ),
            InkWell(
              onTap: () {
                Clipboard.setData(
                    ClipboardData(text: userInfo.accountId ?? ''));
                ChatToast.toast(S.of(context).actionCopySuccess);
              },
              child: CommonImage.asset(
                'assets/ic_copy.png',
                height: 16,
                width: 16,
              ),
            )
          ],
        ),
      ),
      // ListTile(
      //   title: Text(S.of(context).userInfoSexual),
      //   trailing: Row(
      //     mainAxisAlignment: MainAxisAlignment.end,
      //     mainAxisSize: MainAxisSize.min,
      //     children: [
      //       Text(
      //         sex,
      //         style: style,
      //       ),
      //       const SizedBox(
      //         width: 12,
      //       ),
      //       arrow
      //     ],
      //   ),
      //   onTap: () => onEditClick(EditType.gender),
      // ),
      // ListTile(
      //   title: Text(S.of(context).userInfoBirthday),
      //   trailing: Row(
      //     mainAxisAlignment: MainAxisAlignment.end,
      //     mainAxisSize: MainAxisSize.min,
      //     children: [
      //       Text(
      //         userInfo.birthday ?? '',
      //         style: style,
      //       ),
      //       const SizedBox(
      //         width: 12,
      //       ),
      //       arrow
      //     ],
      //   ),
      //   onTap: () => onEditClick(EditType.birthday),
      // ),
      // ListTile(
      //   title: Text(S.of(context).userInfoPhone),
      //   trailing: Row(
      //     mainAxisAlignment: MainAxisAlignment.end,
      //     mainAxisSize: MainAxisSize.min,
      //     children: [
      //       Text(
      //         userInfo.mobile ?? '',
      //         style: style,
      //       ),
      //       const SizedBox(
      //         width: 12,
      //       ),
      //       arrow
      //     ],
      //   ),
      //   onTap: () => onEditClick(EditType.phone),
      // ),
      // ListTile(
      //   title: Text(S.of(context).userInfoEmail),
      //   trailing: Row(
      //     mainAxisAlignment: MainAxisAlignment.end,
      //     mainAxisSize: MainAxisSize.min,
      //     children: [
      //       ConstrainedBox(
      //         constraints: const BoxConstraints(maxWidth: 200),
      //         child: Text(
      //           userInfo.email ?? '',
      //           maxLines: 1,
      //           overflow: TextOverflow.ellipsis,
      //           style: style,
      //         ),
      //       ),
      //       const SizedBox(
      //         width: 12,
      //       ),
      //       arrow
      //     ],
      //   ),
      //   onTap: () => onEditClick(EditType.email),
      // ),
    ];
    return SingleChildScrollView(
      child: Column(
        children: [
          CardBackground(
            child: Column(
              children:
                  ListTile.divideTiles(context: context, tiles: userInfoTiles)
                      .toList(),
            ),
          ),
          if (userInfo.gender == CustomUserType.admin &&
              CommonUIDefaultLanguage.commonDefaultLanguage == languageZh) ...[
            CardBackground(
              child: ListTile(
                title: Text(S.of(context).enterpriseAuthTitle),
                trailing: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [arrow],
                ),
                onTap: () {
                  NavigationHelper.pushPage(
                    context,
                    (_) => const EnterpriseAuthPage(),
                  );
                },
              ),
            ),
            if (Global.enableMemberLevelFuture)
              CardBackground(
                child: ListTile(
                  title: const Text('角色等级'),
                  trailing: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [arrow],
                  ),
                  onTap: () {
                    NavigationHelper.pushPage(
                      context,
                      (_) => const RoleLevelPage(),
                    );
                  },
                ),
              ),
          ]
          // const SizedBox(
          //   height: 8,
          // ),
          // CardBackground(
          //   child: ListTile(
          //     title: Text(S.of(context).userInfoSign),
          //     trailing: LayoutBuilder(
          //       builder: (context, constraints) {
          //         final w = constraints.maxWidth - 96 - 36;
          //         return Row(
          //           mainAxisAlignment: MainAxisAlignment.end,
          //           mainAxisSize: MainAxisSize.min,
          //           children: [
          //             ConstrainedBox(
          //               constraints: BoxConstraints(maxWidth: w),
          //               child: Text(
          //                 userInfo.sign ?? '',
          //                 maxLines: 1,
          //                 overflow: TextOverflow.ellipsis,
          //                 style: style,
          //               ),
          //             ),
          //             const SizedBox(
          //               width: 12,
          //             ),
          //             arrow
          //           ],
          //         );
          //       },
          //     ),
          //     onTap: () => onEditClick(EditType.sign),
          //   ),
          // ),
        ],
      ),
    );
  }
}
