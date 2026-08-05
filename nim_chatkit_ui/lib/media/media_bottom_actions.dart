// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:image_gallery_saver_plus/image_gallery_saver_plus.dart';
import 'package:nim_chatkit_ui/helper/media_attachment_actions.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:yunxin_alog/yunxin_alog.dart';
import 'package:netease_common_ui/widgets/platform_utils.dart';
import 'package:nim_chatkit/extension.dart';
import 'package:netease_common_ui/widgets/permission_request.dart';
import 'package:common/common.dart';

import '../chat_kit_client.dart';
import '../helper/permission_dialog_helper.dart';
import '../l10n/S.dart';

class MediaBottomActionOverlay extends StatelessWidget {
  final NIMMessage message;

  const MediaBottomActionOverlay(this.message, {Key? key}) : super(key: key);

  void _saveToast(BuildContext context, bool success) {
    String? content;
    if (message.messageType == NIMMessageType.video) {
      content = success
          ? S.of(context).chatMessageVideoSave
          : S.of(context).chatMessageVideoSaveFail;
    } else if (message.messageType == NIMMessageType.image) {
      content = success
          ? S.of(context).chatMessageImageSave
          : S.of(context).chatMessageImageSaveFail;
    }
    if (content != null) {
      ChatToast.toast(content);
    }
  }

  void _saveFailToast(BuildContext context) {
    _saveToast(context, false);
  }

  Future<String> _copyFile(String path, String ext) async {
    String target = path + '.' + ext;
    if (File(target).existsSync()) {
      return target;
    }
    var file = await File(path).copy(target);
    Alog.d(
        tag: 'ChatKit',
        moduleName: 'media save',
        content: 'copy from $path to $target');
    return file.path;
  }

  _saveFinish(BuildContext context, dynamic result) {
    Alog.d(
        tag: 'ChatKit',
        moduleName: 'media save',
        content: 'save media result:$result');
    _saveToast(context, result != null && result['isSuccess']);
  }

  void _saveFile(BuildContext context) async {
    final attachment = message.attachment;
    if (attachment == null) {
      _saveFailToast(context);
      return;
    }
    if (Platform.isWindows || Platform.isMacOS) {
      final type = message.messageType;
      if (type == NIMMessageType.image) {
        unawaited(MediaAttachmentActions.saveImage(message));
      } else if (type == NIMMessageType.video) {
        unawaited(MediaAttachmentActions.saveVideo(message));
      }
      return;
    }
    if (Platform.isIOS) {
      var result;
      if (attachment is NIMMessageImageAttachment) {
        final url = attachment.url;
        if (url == null) {
          _saveFailToast(context);
          return;
        }
        var response = await Dio()
            .get(url, options: Options(responseType: ResponseType.bytes));
        result = await ImageGallerySaverPlus.saveImage(response.data,
            name: attachment.name);
      } else if (attachment is NIMMessageVideoAttachment) {
        final path = attachment.path;
        if (path == null) {
          _saveFailToast(context);
          return;
        }
        result = await ImageGallerySaverPlus.saveFile(path);
      }
      _saveFinish(context, result);
      return;
    }
    if (message.isFileDownload()) {
      final fileAttachment = attachment as NIMMessageFileAttachment;
      Alog.d(
          tag: 'ChatKit',
          moduleName: 'media save',
          content: 'media:${fileAttachment.path}, ext:${fileAttachment.ext}');
      final ext = fileAttachment.ext;
      var path = fileAttachment.path;
      if (path == null || ext == null) {
        _saveFailToast(context);
        return;
      }
      if (!path.endsWith(ext)) {
        path = await _copyFile(path, ext);
      }
      var result = await ImageGallerySaverPlus.saveFile(path);
      _saveFinish(context, result);
    } else {
      NIMDownloadMessageAttachmentParams params =
          NIMDownloadMessageAttachmentParams(
        attachment: attachment,
        type: NIMDownloadAttachmentType.nimDownloadAttachmentTypeSource,
        thumbSize: NIMSize(),
        messageClientId: message.messageClientId,
      );

      NimCore.instance.storageService
          .downloadAttachment(params)
          .then((value) async {
        if (value.data != null) {
          var fileAttachment = attachment as NIMMessageFileAttachment;
          String? path = value.data;
          final ext = fileAttachment.ext;
          if (path != null && ext != null && !path.endsWith(ext)) {
            path = await _copyFile(path, ext);
          }
          if (path != null) {
            var result = await ImageGallerySaverPlus.saveFile(path);
            _saveFinish(context, result);
          } else {
            _saveFailToast(context);
          }
        } else {
          _saveFailToast(context);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
            left: 12,
            bottom: 20,
            child: IconButton(
              onPressed: () {
                Navigator.pop(context);
              },
              iconSize: 28,
              icon: CommonSvgPicture.asset(
                'images/ic_close_round.svg',
                package: kPackage,
              ),
            )),
        Positioned(
          right: 12,
          bottom: 20,
          child: Row(
            children: [
              IconButton(
                onPressed: () async {
                  if (Platform.isMacOS || Platform.isWindows) {
                    _saveFile(context);
                    return;
                  }

                  final permissionList;
                  if (Platform.isAndroid &&
                      await PlatformUtils.isAboveAndroidT()) {
                    permissionList = [Permission.photos];
                  } else {
                    permissionList = [Permission.storage];
                  }
                  final granted =
                      await PermissionsHelper.requestPermission(permissionList);
                  if (granted) {
                    _saveFile(context);
                  } else {
                    await PermissionDialogHelper.showPermissionDeniedDialog(
                      context,
                      message: S.of(context).chatPermissionSystemCheck,
                    );
                  }
                },
                iconSize: 28,
                icon: CommonSvgPicture.asset(
                  'images/ic_download.svg',
                  package: kPackage,
                ),
              ),
            ],
          ),
        )
      ],
    );
  }
}
