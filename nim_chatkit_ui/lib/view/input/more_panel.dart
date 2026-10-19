// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:common/common.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image/image.dart' as img;
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

import 'package:image_picker/image_picker.dart';
import 'package:netease_common_ui/ui/dialog.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:netease_common_ui/widgets/permission_request.dart';
import 'package:netease_common_ui/widgets/platform_utils.dart';
import 'package:netease_plugin_core_kit/netease_plugin_core_kit.dart';
import 'package:nim_chatkit/chatkit_utils.dart';
import 'package:nim_chatkit/manager/ai_user_manager.dart';
import 'package:nim_chatkit/services/message/nim_chat_cache.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import 'package:wechat_assets_picker/wechat_assets_picker.dart';
import 'package:yunxin_alog/yunxin_alog.dart';
import 'package:netease_common_ui/base/base_state.dart';
import 'package:nim_chatkit/repo/chat_message_repo.dart';
import 'package:nim_chatkit/model/contact_info.dart';
import 'package:nim_chatkit_ui/model/user_card_attachment.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';

import '../../chat_kit_client.dart';
import '../../helper/permission_dialog_helper.dart';
import '../../l10n/S.dart';
import '../../view_model/chat_view_model.dart';
import 'actions.dart';
import 'package:nim_chatkit_ui/view/money/money_chat_actions.dart';
import 'package:nim_chatkit_ui/view/money/money_chat_flow.dart';

class MorePanel extends StatefulWidget {
  const MorePanel(
      {Key? key,
      required this.conversationId,
      required this.conversationType,
      required this.onTranslateClick,
      this.moreActions,
      this.keepDefault = true})
      : super(key: key);

  final bool keepDefault;
  final List<ActionItem>? moreActions;

  final String conversationId;

  final NIMConversationType conversationType;

  final Function(BuildContext context, String conversationId,
      NIMConversationType conversationType,
      {NIMMessageSender? messageSender})? onTranslateClick;

  @override
  State<StatefulWidget> createState() => _MorePanelState();
}

class _MorePanelState extends BaseState<MorePanel> {
  static const String _kTeamExtensionTextOnlyKey = 'yxTextOnlyMode';

  static const int pageSize = 8;
  final ImagePicker _picker = ImagePicker();

  bool _isTextOnlyRestricted() {
    if (widget.conversationType != NIMConversationType.team) {
      return false;
    }
    final current = NIMChatCache.instance.currentChatSession;
    if (current?.conversationId != widget.conversationId ||
        current?.conversationType != widget.conversationType) {
      return false;
    }
    final role = NIMChatCache.instance.myTeamRole();
    if (role == NIMTeamMemberRole.memberRoleOwner ||
        role == NIMTeamMemberRole.memberRoleManager) {
      return false;
    }
    final extension = NIMChatCache.instance.teamInfo?.serverExtension;
    return _readTextOnlyFlag(extension);
  }

  bool _readTextOnlyFlag(String? extension) {
    if (extension == null || extension.isEmpty) {
      return false;
    }
    try {
      final decoded = json.decode(extension);
      if (decoded is Map) {
        final value = decoded[_kTeamExtensionTextOnlyKey];
        if (value is bool) {
          return value;
        }
        if (value is num) {
          return value != 0;
        }
        if (value is String) {
          final normalized = value.toLowerCase();
          return normalized == 'true' || normalized == '1';
        }
      }
    } catch (_) {
      // ignore malformed extension content
    }
    return false;
  }

  void _showTextOnlyToast() {
    ChatToast.toast(S.of().chatTextOnlyModeToast);
  }

  List<ActionItem> getActions(NIMConversationType conversationType) {
    final actions = <ActionItem>[
      if (widget.keepDefault) ..._defaultMoreActions(conversationType),
    ];
    if (Global.enableMoneyFeatures &&
        ChatKitClient.instance.chatUIConfig.enableMoneyChatActions &&
        MoneyChatFlow.canShowMoneyChatActions(
          conversationType,
          widget.conversationId,
        )) {
      final isTeam = MoneyChatFlow.isTeamConversation(conversationType);
      actions.addAll(
        MoneyChatActions.buildMoreActions(
          context: context,
          onSendRedPacket: MoneyChatFlow.onSendRedPacket,
          onSendTransfer: MoneyChatFlow.onSendTransfer,
          onSendLuckyBag: MoneyChatFlow.onSendLuckyBag,
          showLuckyBag: isTeam,
        ),
      );
    }
    if (widget.moreActions != null) {
      actions.addAll(widget.moreActions!);
    }
    return actions;
  }

  _onUserCardActionTap(
      BuildContext context, String sessionId, NIMConversationType sessionType,
      {NIMMessageSender? messageSender}) async {
    final result = await NavigationHelper.pushNamed(
        context, '/contact/selectorPage',
        arguments: {
          'mostCount': 1,
          'returnContact': true,
        });

    if (result is List && result.isNotEmpty) {
      final contact = result.first;
      if (contact is ContactInfo) {
        final attachment = UserCardAttachment.buildAttachment(
            contact.user.avatar ?? '',
            contact.user.name ?? '',
            contact.user.accountId ?? '');
        final messageResult = await MessageCreator.createCustomMessage(
          kCustomMessageNamecardKey,
          jsonEncode(attachment),
        );
        if (messageResult.isSuccess && messageResult.data != null) {
          if (messageSender != null) {
            messageSender(messageResult.data!);
          } else {
            context.read<ChatViewModel>().sendMessage(messageResult.data!);
          }
        }
      }
    }
  }

  List<ActionItem> _defaultMoreActions(NIMConversationType conversationType) {
    final List<ActionItem> defaultActions = [
      ActionItem(
          type: ActionConstants.image,
          icon: CommonSvgPicture.asset(
            'images/ic_image.svg',
            package: kPackage,
          ),
          title: S.of(context).chatMessagePickPhoto,
          onTap: _onImageActionTap),
      ActionItem(
          type: 'user_card',
          icon: const Icon(Icons.person,
              size: 26, color: CommonColors.color_333333),
          title: S.of(context).chatMessageNameCard,
          onTap: _onUserCardActionTap),
      ActionItem(
          type: ActionConstants.shoot,
          icon: CommonSvgPicture.asset(
            'images/ic_shoot.svg',
            package: kPackage,
          ),
          title: S.of(context).chatMessageMoreShoot,
          permissions: [Permission.camera],
          deniedTip: S.of(context).chatPermissionSystemCheck,
          onTap: _onShootActionTap),
      // ActionItem(
      //     type: ActionConstants.file,
      //     icon: CommonSvgPicture.asset(
      //       'images/ic_file.svg',
      //       package: kPackage,
      //     ),
      //     title: S.of(context).chatMessageMoreFile,
      //     onTap: _onFileActionTap),
    ];

    // 未开启翻译能力或未配置翻译数字人则不展示【翻译】入口
    if (Global.enableTranslate &&
        AIUserManager.instance.getAITranslateUser() != null) {
      defaultActions.add(ActionItem(
          type: ActionConstants.translate,
          icon: CommonSvgPicture.asset(
            'images/ic_translate.svg',
            package: kPackage,
          ),
          title: S.of(context).chatMessageMoreTranslate,
          onTap: widget.onTranslateClick));
    }

    var pluginActions = NimPluginCoreKit()
        .itemPool
        .getMoreActions()
        .where(
            (action) => action.enable?.call(widget.conversationType) != false)
        .map((e) => ActionItem(
            type: e.type,
            icon: e.icon,
            title: e.title,
            permissions: e.permissions,
            deniedTip: e.deniedTip,
            onTap: e.onTap));
    defaultActions.addAll(pluginActions);
    return defaultActions;
  }

  //语音通话
  // ignore: unused_element
  _onCallActionTap(BuildContext context, String conversationId,
      NIMConversationType sessionType,
      {NIMMessageSender? messageSender}) async {
    if (messageSender != null) {
      // message sender is intentionally unused in default implementation
    }
    //判断网络
    if (!checkNetwork()) {
      return;
    }
    _showCallActionSelectDialog((value) {});
  }

  //音视频呼叫方式选择弹框
  void _showCallActionSelectDialog(ValueChanged<int?> onChoose) {
    var style = const TextStyle(fontSize: 16, color: CommonColors.color_333333);
    showBottomChoose(
            context: context,
            actions: [
              CupertinoActionSheetAction(
                onPressed: () {
                  Navigator.pop(context, 1);
                },
                child: Text(
                  S.of(context).chatMessageVideoCallAction,
                  style: style,
                ),
              ),
              CupertinoActionSheetAction(
                onPressed: () {
                  Navigator.pop(context, 2);
                },
                child: Text(
                  S.of(context).chatMessageAudioCallAction,
                  style: style,
                ),
              ),
            ],
            showCancel: true)
        .then((value) => onChoose(value));
  }

  _onImageActionTap(
      BuildContext context, String sessionId, NIMConversationType sessionType,
      {NIMMessageSender? messageSender}) {
    if (_isTextOnlyRestricted()) {
      _showTextOnlyToast();
      return;
    }
    // 权限检查
    AssetPicker.permissionCheck(
        requestOption: PermissionRequestOption(
      androidPermission: AndroidPermission(
        type: RequestType.common,
        mediaLocation: false,
      ),
    )).then((ps) async {
      // 关闭说明弹框
      Navigator.of(context).pop();

      if (ps == PermissionState.authorized || ps == PermissionState.limited) {
        showImagePicker(context, RequestType.common, 9);
      } else {
        await PermissionDialogHelper.showPermissionDeniedDialog(
          context,
          message: S.of(context).chatPermissionSystemCheck,
        );
      }
    });
  }

  void showImagePicker(
      BuildContext context, RequestType requestType, int maxAssets) async {
    final List<AssetEntity>? result = await AssetPicker.pickAssets(context,
        pickerConfig: AssetPickerConfig(
          requestType: requestType,
          shouldRevertGrid: false,
          maxAssets: maxAssets,
          limitedPermissionOverlayPredicate: (state) => false,
        ));
    if (result != null) {
      for (var entity in result) {
        final File? file = await entity.originFile;
        if (file != null) {
          final assetType = entity.type;
          if (requestType == RequestType.image ||
              assetType == AssetType.image) {
            String? imageType;
            if (file.path.lastIndexOf('.') + 1 < file.path.length) {
              imageType = file.path.substring(file.path.lastIndexOf('.') + 1);
            }
            context.read<ChatViewModel>().sendImageMessage(
                file.path, entity.title, entity.width, entity.height,
                imageType: imageType);
          } else if (requestType == RequestType.video ||
              assetType == AssetType.video) {
            var size = await file.length();
            int overSize =
                ChatKitClient.instance.chatUIConfig.maxVideoSize ?? 200;
            if (size > overSize * 1024 * 1024) {
              ChatToast.toast(
                  S.of(context).chatMessageFileSizeOverLimit("$overSize"));
              return;
            }
            VideoPlayerController controller;
            if (Platform.isAndroid) {
              controller = VideoPlayerController.file(file,
                  viewType: VideoViewType.platformView);
            } else {
              controller = VideoPlayerController.file(file);
            }
            try {
              await controller.initialize();
              final videoSize = controller.value.size;
              context.read<ChatViewModel>().sendVideoMessage(
                  file.path,
                  entity.title,
                  entity.duration * 1000,
                  videoSize.width.isFinite
                      ? videoSize.width.toInt()
                      : entity.width,
                  videoSize.height.isFinite
                      ? videoSize.height.toInt()
                      : entity.height);
            } finally {
              await controller.dispose();
            }
          }
        }
      }
    }
  }

  // ignore: unused_element
  _onFileActionTap(
      BuildContext context, String sessionId, NIMConversationType sessionType,
      {NIMMessageSender? messageSender}) async {
    // touch optional parameter to satisfy analyzer
    if (messageSender != null) {
      // message sender is intentionally unused in default implementation
    }
    final permissionList;
    if (Platform.isAndroid && await PlatformUtils.isAboveAndroidT()) {
      permissionList = [Permission.photos, Permission.videos, Permission.audio];
    } else {
      permissionList = [Permission.storage];
    }
    if (!(await PermissionsHelper.requestPermission(permissionList))) {
      Navigator.of(context).pop();
      await PermissionDialogHelper.showPermissionDeniedDialog(
        context,
        message: S.of(context).chatPermissionSystemCheck,
      );
      return;
    }
    Navigator.of(context).pop();
    FilePickerResult? result = await FilePicker.platform.pickFiles();
    final platformFile = result?.files.single;
    if (platformFile?.path != null) {
      final overSize = ChatKitClient.instance.chatUIConfig.maxFileSize ?? 200;
      if (platformFile!.size > overSize * 1024 * 1024) {
        ChatToast.toast(
            S.of(context).chatMessageFileSizeOverLimit("$overSize"));
        return;
      }
      context
          .read<ChatViewModel>()
          .sendFileMessage(platformFile.path!, platformFile.name);
    } else {
      Alog.w(tag: 'MorePanel', content: 'file path is null.');
    }
  }

  _onShootActionTap(
      BuildContext context, String sessionId, NIMConversationType sessionType,
      {NIMMessageSender? messageSender}) {
    if (_isTextOnlyRestricted()) {
      _showTextOnlyToast();
      return;
    }
    var style = const TextStyle(fontSize: 16, color: CommonColors.color_333333);
    showBottomChoose<int>(
            context: context,
            actions: [
              CupertinoActionSheetAction(
                onPressed: () {
                  Navigator.pop(context, 1);
                },
                child: Text(
                  S.of(context).chatMessageTakePhoto,
                  style: style,
                ),
              ),
              CupertinoActionSheetAction(
                onPressed: () {
                  Navigator.pop(context, 2);
                },
                child: Text(
                  S.of(context).chatMessageTakeVideo,
                  style: style,
                ),
              ),
            ],
            showCancel: true)
        .then((value) {
      if (value == 1) {
        _onTakePhoto();
      } else if (value == 2) {
        _onTakeVideo();
      }
    });
  }

  _onTakePhoto() async {
    final XFile? photo =
        await _picker.pickImage(source: ImageSource.camera, imageQuality: 80);
    Alog.i(
        tag: 'ChatKit',
        moduleName: 'more action',
        content: 'take photo path:${photo?.path}');
    if (photo != null) {
      final sourceFile = File(photo.path);
      final fileToSend = await _prepareCompressedImageForSend(sourceFile);
      final codec = await instantiateImageCodec(fileToSend.readAsBytesSync());
      final frame = await codec.getNextFrame();
      final fileName = _fileNameFromPath(fileToSend.path);
      context.read<ChatViewModel>().sendImageMessage(
          fileToSend.path, fileName, frame.image.width, frame.image.height);
    }
  }

  Future<File> _prepareCompressedImageForSend(File sourceFile) async {
    if (!sourceFile.existsSync()) {
      return sourceFile;
    }
    final originalBytes = await sourceFile.length();
    final sourceBytes = await sourceFile.readAsBytes();
    final originalImage = img.decodeImage(sourceBytes);
    final compressedPath = await _compressImageToJpeg(
      sourceFile.path,
      minWidth: originalImage?.width,
      minHeight: originalImage?.height,
    );
    if (compressedPath == null || compressedPath.isEmpty) {
      print(
          '[ImageCompress] before=${_formatFileSize(originalBytes)}, after=${_formatFileSize(originalBytes)} use=source (compress failed)');
      return sourceFile;
    }
    final compressedFile = File(compressedPath);
    if (!compressedFile.existsSync()) {
      print(
          '[ImageCompress] before=${_formatFileSize(originalBytes)}, after=${_formatFileSize(originalBytes)} use=source (compressed file missing)');
      return sourceFile;
    }
    final compressedBytes = await compressedFile.length();
    if (compressedBytes < originalBytes) {
      print(
          '[ImageCompress] before=${_formatFileSize(originalBytes)}, after=${_formatFileSize(compressedBytes)} use=compressed');
      return compressedFile;
    }
    print(
        '[ImageCompress] before=${_formatFileSize(originalBytes)}, after=${_formatFileSize(compressedBytes)} use=source (compressed not smaller)');
    try {
      await compressedFile.delete();
    } catch (_) {}
    return sourceFile;
  }

  Future<String?> _compressImageToJpeg(
    String sourcePath, {
    int? minWidth,
    int? minHeight,
  }) async {
    try {
      final fileName = _fileNameFromPath(sourcePath);
      final dotIndex = fileName.lastIndexOf('.');
      final baseName =
          dotIndex > 0 ? fileName.substring(0, dotIndex) : fileName;
      final targetPath =
          '${Directory.systemTemp.path}/${baseName}_${DateTime.now().microsecondsSinceEpoch}.jpg';
      final result = await FlutterImageCompress.compressAndGetFile(
        sourcePath,
        targetPath,
        minWidth: minWidth ?? 0,
        minHeight: minHeight ?? 0,
        format: CompressFormat.jpeg,
        quality: 80,
        keepExif: true,
      );
      return result?.path;
    } catch (_) {
      return null;
    }
  }

  String _formatFileSize(int bytes) {
    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(2)}MB(${bytes}B)';
  }

  String _fileNameFromPath(String path) {
    final normalized = path.replaceAll('\\', '/');
    final segments = normalized.split('/');
    if (segments.isNotEmpty && segments.last.isNotEmpty) {
      return segments.last;
    }
    return 'image_${DateTime.now().millisecondsSinceEpoch}.jpg';
  }

  _onTakeVideo() async {
    final XFile? video = await _picker.pickVideo(source: ImageSource.camera);
    Alog.i(
        tag: 'ChatKit',
        moduleName: 'more action',
        content: 'take video path:${video?.path}');
    if (video != null) {
      VideoPlayerController controller;
      if (Platform.isAndroid) {
        controller = VideoPlayerController.file(File(video.path),
            viewType: VideoViewType.platformView);
      } else {
        controller = VideoPlayerController.file(File(video.path));
      }

      controller.initialize().then((value) {
        context.read<ChatViewModel>().sendVideoMessage(
              video.path,
              video.name,
              controller.value.duration.inMilliseconds,
              controller.value.size.width.toInt(),
              controller.value.size.height.toInt(),
            );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    List<ActionItem> moreActions = getActions(widget.conversationType);
    List<Widget> pages = [];
    int size = (moreActions.length / pageSize).ceil();
    for (int i = 0; i < size; ++i) {
      int start = i * pageSize;
      int end = start + pageSize > moreActions.length
          ? moreActions.length
          : start + pageSize;
      pages.add(MoreActionPage(
        actions: moreActions.sublist(start, end),
        conversationId: widget.conversationId,
        conversationType: widget.conversationType,
        messageSender: (message) {
          context.read<ChatViewModel>().sendMessage(message);
        },
      ));
    }
    return PageView(
      children: pages,
      allowImplicitScrolling: true,
    );
  }
}

class MoreActionPage extends StatelessWidget {
  const MoreActionPage({
    Key? key,
    required this.actions,
    required this.conversationId,
    required this.conversationType,
    this.messageSender,
  }) : super(key: key);

  final List<ActionItem> actions;

  final String conversationId;

  final NIMConversationType conversationType;

  final NIMMessageSender? messageSender;

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ConstrainedBox(
        constraints: const BoxConstraints.expand(),
        child: Wrap(
          spacing: (sw - 56 * 4 - 16 * 2) / 3,
          runSpacing: 16,
          children: actions.map((action) {
            return MoreItemAction(
                action: action,
                conversationId: conversationId,
                conversationType: conversationType,
                messageSender: messageSender);
          }).toList(),
        ),
      ),
    );
  }
}

class MoreItemAction extends StatelessWidget {
  const MoreItemAction(
      {Key? key,
      required this.action,
      required this.conversationId,
      required this.conversationType,
      this.messageSender})
      : super(key: key);

  final ActionItem action;

  final String conversationId;

  final NIMConversationType conversationType;

  final NIMMessageSender? messageSender;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        GestureDetector(
          onTap: action.permissions != null
              ? () async {
                  final granted =
                      await requestActionPermissions(context, action);
                  if (granted && action.onTap != null) {
                    action.onTap!(context, conversationId, conversationType,
                        messageSender: messageSender);
                  }
                }
              : () {
                  if (action.onTap != null) {
                    action.onTap!(context, conversationId, conversationType,
                        messageSender: messageSender);
                  }
                },
          child: Container(
            height: 56,
            width: 56,
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10), color: Colors.white),
            child: action.icon,
          ),
        ),
        const SizedBox(
          height: 4,
        ),
        Text(
          action.title ?? "",
          style:
              const TextStyle(fontSize: 10, color: CommonColors.color_666666),
        )
      ],
    );
  }
}
