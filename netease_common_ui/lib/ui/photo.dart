// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:common/utils/toast.dart';
import 'package:netease_common_ui/widgets/permission_request.dart';
import 'package:flutter/cupertino.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../l10n/S.dart';
import '../utils/color_utils.dart';
import '../widgets/imagePicker/wechat_assets_picker.dart';
import '../widgets/platform_utils.dart';
import 'dialog.dart';

Future<String?> showPhotoSelector(BuildContext context) async {
  var style = const TextStyle(fontSize: 16, color: CommonColors.color_333333);
  var select = await showBottomChoose<int>(
      context: context,
      actions: [
        CupertinoActionSheetAction(
          onPressed: () {
            Navigator.pop(context, 1);
          },
          child: Text(
            S.of(context).takePhoto,
            style: style,
          ),
        ),
        CupertinoActionSheetAction(
          onPressed: () {
            Navigator.pop(context, 2);
          },
          child: Text(
            S.of(context).choosePhoto,
            style: style,
          ),
        ),
      ],
      showCancel: true);
  if (select == 1) {
    return pickPhoto(context, true);
  } else if (select == 2) {
    return showImagePicker(context);
  }
  return null;
}

Future<String?> showImagePicker(BuildContext context) async {
  // 权限检查
  final PermissionState ps = await AssetPicker.permissionCheck(
      requestOption: PermissionRequestOption(
        androidPermission: AndroidPermission(
          type: RequestType.image,
          mediaLocation: false,
        ),
      ),
      returnResultDenied: true);

  if (ps != PermissionState.authorized && ps != PermissionState.limited) {
    ChatToast.toast(S.of(context).permissionSystemCheck);
    return null;
  }
  final List<AssetEntity>? result = await AssetPicker.pickAssets(context,
      pickerConfig: AssetPickerConfig(
        requestType: RequestType.image,
        shouldRevertGrid: false,
        maxAssets: 1,
        limitedPermissionOverlayPredicate: (state) => false,
      ));
  if (result != null) {
    for (var entity in result) {
      final File? file = await entity.originFile;
      return file?.path;
    }
  }
  return null;
}

Future<String?> pickPhoto(BuildContext context, bool isCam) async {
  ImagePicker _picker = ImagePicker();
  final permissionList;
  if (Platform.isIOS) {
    permissionList = [Permission.photos];
  } else if (Platform.isAndroid) {
    if (await PlatformUtils.isAboveAndroidT()) {
      permissionList = [Permission.photos, Permission.videos];
    } else {
      permissionList = [Permission.storage];
    }
  } else {
    permissionList = [];
  }
  if (!isCam) {
    final granted = await PermissionsHelper.requestPermission(permissionList);
    if (!granted) {
      ChatToast.toast(S.of(context).permissionSystemCheck);
      return null;
    }
  } else {
    final granted =
        await PermissionsHelper.requestPermission([Permission.camera]);
    if (!granted) {
      ChatToast.toast(S.of(context).permissionSystemCheck);
      return null;
    }
  }
  final XFile? photo = await _picker.pickImage(
      source: isCam ? ImageSource.camera : ImageSource.gallery,
      imageQuality: 80);
  if (photo != null) {
    return photo.path;
  }
  return null;
}
