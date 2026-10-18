// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';
import 'package:nim_chatkit_ui/media/desktop/desktop_picture_viewer.dart';
import 'package:nim_chatkit_ui/media/picture.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/widgets/chat_thumb_view.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/widgets/chat_media_size_helper.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:provider/provider.dart';

import '../../../view_model/chat_view_model.dart';

class ChatKitMessageImageItem extends StatefulWidget {
  final NIMMessage message;

  final bool showOneImage;

  //是否显示方向
  final bool showDirection;

  const ChatKitMessageImageItem(
      {Key? key,
      required this.message,
      this.showOneImage = false,
      this.showDirection = true})
      : super(key: key);

  @override
  State<StatefulWidget> createState() => ChatKitMessageImageState();
}

class ChatKitMessageImageState extends State<ChatKitMessageImageItem> {
  late bool _isReceive;

  @override
  void initState() {
    super.initState();
    _isReceive = widget.message.isSelf == false;
  }

  bool get _isDesktopPlatform {
    if (kIsWeb) {
      return false;
    }
    final platform = defaultTargetPlatform;
    return platform == TargetPlatform.macOS ||
        platform == TargetPlatform.windows ||
        platform == TargetPlatform.linux;
  }

  int _resolveInitialIndex(List<NIMMessage> messages) {
    final message = widget.message;
    final clientId = message.messageClientId;
    if (clientId != null && clientId.isNotEmpty) {
      final byClientId =
          messages.indexWhere((element) => element.messageClientId == clientId);
      if (byClientId >= 0) {
        return byClientId;
      }
    }

    final serverId = message.messageServerId;
    if (serverId != null &&
        serverId.isNotEmpty &&
        serverId != '0' &&
        serverId != '-1') {
      final byServerId =
          messages.indexWhere((element) => element.messageServerId == serverId);
      if (byServerId >= 0) {
        return byServerId;
      }
    }

    final createTime = message.createTime;
    final senderId = message.senderId;
    if (createTime != null && senderId != null && senderId.isNotEmpty) {
      final byTimeAndSender = messages.indexWhere((element) =>
          element.createTime == createTime && element.senderId == senderId);
      if (byTimeAndSender >= 0) {
        return byTimeAndSender;
      }
    }

    final fallback = messages.indexOf(message);
    return fallback >= 0 ? fallback : 0;
  }

  Future<void> _pushDesktopOverlay(BuildContext context, Widget child) {
    final chatViewModel = context.read<ChatViewModel>();
    return Navigator.of(context).push(PageRouteBuilder<void>(
      opaque: false,
      barrierDismissible: true,
      barrierColor: Colors.black.withOpacity(0.8),
      transitionDuration: const Duration(milliseconds: 200),
      reverseTransitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (_, __, ___) => ChangeNotifierProvider<ChatViewModel>.value(
        value: chatViewModel,
        child: child,
      ),
      transitionsBuilder: (_, animation, __, widget) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(opacity: curved, child: widget);
      },
    ));
  }

  @override
  Widget build(BuildContext context) {
    final size = _resolveDisplaySize(context);
    print("ddd==${widget.message.attachment?.toJson()}");
    return ChatThumbView(
        message: widget.message,
        radius: BorderRadius.only(
            topLeft:
                Radius.circular((!widget.showDirection || _isReceive) ? 0 : 12),
            topRight:
                Radius.circular((!widget.showDirection || _isReceive) ? 12 : 0),
            bottomLeft: const Radius.circular(12),
            bottomRight: const Radius.circular(12)),
        size: size,
        onTap: () {
          List<NIMMessage> messagesList;
          if (!widget.showOneImage) {
            messagesList = context
                .read<ChatViewModel>()
                .messageList
                .where((element) =>
                    element.nimMessage.attachment is NIMMessageImageAttachment)
                .map((e) => e.nimMessage)
                .toList();
          } else {
            messagesList = [widget.message];
          }

          final initialIndex = _resolveInitialIndex(messagesList);
          if (_isDesktopPlatform) {
            _pushDesktopOverlay(
              context,
              DesktopPictureViewer(
                messages: messagesList,
                initialIndex: initialIndex,
              ),
            );
          } else {
            NavigationHelper.pushPage(
              context,
              (_) => PictureViewer(
                messages: messagesList,
                showIndex: initialIndex,
              ),
              transitionDuration: const Duration(milliseconds: 300),
              reverseTransitionDuration: const Duration(milliseconds: 300),
              transitionsBuilder: (_, __, ___, child) => child,
              barrierDismissible: true,
              barrierColor: Colors.black.withOpacity(0.8),
            );
          }
        });
  }

  Size _resolveDisplaySize(BuildContext context) {
    final attachment = widget.message.attachment;
    double? width;
    double? height;
    if (attachment is NIMMessageImageAttachment) {
      width = attachment.width?.toDouble();
      height = attachment.height?.toDouble();
    }
    return ChatMediaSizeHelper.resolve(
        context: context, width: width, height: height);
  }
}
