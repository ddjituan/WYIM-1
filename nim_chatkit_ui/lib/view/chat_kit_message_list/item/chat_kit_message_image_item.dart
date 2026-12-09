// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit_ui/chat_kit_client.dart';
import 'package:nim_chatkit_ui/helper/chat_message_helper.dart';
import 'package:nim_chatkit_ui/helper/image_message_caption.dart';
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

  final ChatUIConfig? chatUIConfig;

  final void Function(Offset?)? onSecondaryTap;

  const ChatKitMessageImageItem(
      {Key? key,
      required this.message,
      this.showOneImage = false,
      this.showDirection = true,
      this.chatUIConfig,
      this.onSecondaryTap})
      : super(key: key);

  @override
  State<StatefulWidget> createState() => ChatKitMessageImageState();
}

class ChatKitMessageImageState extends State<ChatKitMessageImageItem> {
  late bool _isReceive;
  final FocusNode _desktopFocusNode =
      FocusNode(debugLabel: 'chat_image_caption_focus');

  @override
  void initState() {
    super.initState();
    _isReceive = widget.message.isSelf == false;
  }

  @override
  void dispose() {
    _desktopFocusNode.dispose();
    super.dispose();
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

  BorderRadius _bubbleRadius() {
    return BorderRadius.only(
      topLeft: Radius.circular((!widget.showDirection || _isReceive) ? 0 : 12),
      topRight: Radius.circular((!widget.showDirection || _isReceive) ? 12 : 0),
      bottomLeft: const Radius.circular(12),
      bottomRight: const Radius.circular(12),
    );
  }

  void _openImage(BuildContext context) {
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
  }

  List<InlineSpan> _captionSpans(String text) {
    final matches = RegExp(r'\[[^\[]{1,10}\]').allMatches(text);
    dynamic remoteExtension;
    final extensionText = widget.message.serverExtension;
    if (extensionText?.isNotEmpty == true) {
      try {
        remoteExtension = jsonDecode(extensionText!);
      } catch (_) {}
    }
    final spans = <InlineSpan>[];
    void addText(String value, int start, {int? end}) {
      spans.addAll(
        ChatMessageHelper.buildTextSpansWithPhoneAndUrlDetection(
          context,
          widget.message.isSelf ?? false,
          value,
          start,
          end: end,
          chatUIConfig: widget.chatUIConfig,
          remoteExtension: remoteExtension,
        ),
      );
    }

    if (matches.isEmpty) {
      addText(text, 0);
      return spans;
    }
    var preIndex = 0;
    for (final match in matches) {
      if (match.start > preIndex) {
        addText(text.substring(preIndex, match.start), preIndex,
            end: match.start);
      }
      final tag = match.group(0);
      final span = ChatMessageHelper.imageSpan(tag);
      if (span != null) {
        spans.add(span);
      } else if (tag?.isNotEmpty == true) {
        addText(tag!, 0);
      }
      preIndex = match.end;
    }
    if (preIndex < text.length) {
      addText(text.substring(preIndex), preIndex);
    }
    return spans;
  }

  Widget _buildCaption(String caption) {
    final spans = TextSpan(children: _captionSpans(caption));
    if (!NavigationHelper.isDesktop) {
      return Text.rich(spans);
    }
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (event) {
        if (event.kind == PointerDeviceKind.mouse &&
            event.buttons == kSecondaryMouseButton) {
          widget.onSecondaryTap?.call(event.position);
        }
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _desktopFocusNode.requestFocus(),
        child: SelectableText.rich(
          spans,
          focusNode: _desktopFocusNode,
          enableInteractiveSelection: true,
          contextMenuBuilder: (context, state) => const SizedBox.shrink(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = _resolveDisplaySize(context);
    final radius = _bubbleRadius();
    final caption = imageMessageCaption(widget.message);
    if (caption == null || caption.isEmpty) {
      return ChatThumbView(
        message: widget.message,
        radius: radius,
        size: size,
        onTap: () => _openImage(context),
      );
    }
    final bubbleColor =
        _isReceive ? const Color(0xFFE8EAED) : const Color(0xFFD6E5F6);
    return ClipRRect(
      borderRadius: radius,
      child: Container(
        width: size.width,
        color: bubbleColor,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            ChatThumbView(
              message: widget.message,
              radius: BorderRadius.only(
                topLeft: radius.topLeft,
                topRight: radius.topRight,
              ),
              size: size,
              onTap: () => _openImage(context),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: _buildCaption(caption),
            ),
          ],
        ),
      ),
    );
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
