// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:async';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:nim_chatkit/extension.dart';
import 'package:nim_chatkit/services/message/chat_message.dart';
import 'package:nim_chatkit_ui/helper/thumb_helper.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';
import 'package:nim_chatkit_ui/media/media_bottom_actions.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/pop_menu/chat_kit_message_pop_menu.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/pop_menu/chat_kit_pop_actions.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:yunxin_alog/yunxin_alog.dart';

import '../../chat_kit_client.dart';
import '../../helper/image_message_caption.dart';
import '../../helper/media_attachment_actions.dart';

class DesktopPictureViewer extends StatefulWidget {
  const DesktopPictureViewer({
    Key? key,
    required this.messages,
    required this.initialIndex,
    this.onLocateToChat,
  }) : super(key: key);

  final List<NIMMessage> messages;
  final int initialIndex;
  final Future<void> Function(NIMMessage message)? onLocateToChat;

  @override
  State<StatefulWidget> createState() => _DesktopPictureViewerState();
}

class _DesktopPictureViewerState extends State<DesktopPictureViewer> {
  late final List<NIMMessage> _galleryItems;
  late int _currentIndex;
  late final PageController _pageController;
  final FocusNode _keyboardFocusNode = FocusNode();
  final GlobalKey _rootKey = GlobalKey();
  final GlobalKey _overlayKey = GlobalKey();
  final GlobalKey _leftButtonKey = GlobalKey();
  final GlobalKey _rightButtonKey = GlobalKey();
  late final ChatUIConfig _contextMenuConfig;
  late final PopMenuAction _contextMenuActions;
  final Set<String> _imageViewFallbackMessageIds = <String>{};

  @override
  void initState() {
    super.initState();
    _galleryItems = widget.messages;
    if (_galleryItems.isEmpty) {
      _currentIndex = 0;
    } else {
      final candidate = widget.initialIndex.clamp(0, _galleryItems.length - 1);
      _currentIndex = candidate;
    }
    _pageController = PageController(initialPage: _currentIndex);
    _contextMenuConfig = _buildContextMenuConfig();
    _contextMenuActions = _buildContextMenuActions();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _keyboardFocusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  void _log(String content) {
    Alog.i(
        tag: 'ChatKit', moduleName: 'desktop picture view', content: content);
  }

  PhotoViewGalleryPageOptions _buildItem(BuildContext context, int index) {
    final message = _galleryItems[index];
    final attachment = message.attachment as NIMMessageImageAttachment;
    _applyResolvedUrlForDownload(message, attachment);
    final path = attachment.path ?? '';
    _log('build item index:$index ${message.messageClientId}');
    ImageProvider imageProvider;
    if (!message.isFileDownload()) {
      _log('to download image -->> ${message.messageClientId}');
      final params = NIMDownloadMessageAttachmentParams(
        attachment: message.attachment!,
        type: NIMDownloadAttachmentType.nimDownloadAttachmentTypeSource,
        thumbSize: NIMSize(),
        messageClientId: message.messageClientId,
      );
      NimCore.instance.storageService.downloadAttachment(params).then((result) {
        if (!mounted || !result.isSuccess) {
          return;
        }
        final pos = index;
        if (pos > -1) {
          final updatedAttachment =
              message.attachment as NIMMessageImageAttachment;
          updatedAttachment.path = result.data;
          _galleryItems[pos].attachment = updatedAttachment;
          if (mounted) {
            setState(() {});
          }
          _log('download finish, update $pos');
        }
      });
    }
    var url = attachment.url;
    _log('load from url:$url, path:$path');
    if (ThumbHelper.isRemoteHttpUrl(url)) {
      final remoteUrl = url!;
      final resolvedUrl = _resolveRemoteImageUrl(message, remoteUrl);
      imageProvider = CachedNetworkImageProvider(resolvedUrl);
    } else {
      imageProvider = FileImage(File(path));
    }
    return PhotoViewGalleryPageOptions(
      imageProvider: imageProvider,
      filterQuality: FilterQuality.high,
      initialScale: PhotoViewComputedScale.contained,
      minScale: PhotoViewComputedScale.contained,
      maxScale: PhotoViewComputedScale.contained * 2,
      heroAttributes: PhotoViewHeroAttributes(
        tag: '${message.messageServerId}${message.messageClientId}',
      ),
      errorBuilder: (context, error, stackTrace) {
        final remoteUrl = attachment.url;
        if (ThumbHelper.isRemoteHttpUrl(remoteUrl)) {
          _tryEnableImageViewFallback(message, remoteUrl!, error);
        }
        return const SizedBox.shrink();
      },
    );
  }

  bool _isWindowsDesktop() {
    return !kIsWeb && Platform.isWindows;
  }

  String _resolveRemoteImageUrl(NIMMessage message, String url) {
    final messageKey = _messageKey(message);
    if (!_isWindowsDesktop()) {
      return url;
    }
    if (_imageViewFallbackMessageIds.contains(messageKey)) {
      return _appendImageView(url);
    }
    return url;
  }

  void _tryEnableImageViewFallback(
      NIMMessage message, String originalUrl, Object error) {
    final messageKey = _messageKey(message);
    if (!_isWindowsDesktop()) {
      return;
    }
    if (_imageViewFallbackMessageIds.contains(messageKey) ||
        originalUrl.contains('imageView')) {
      return;
    }
    if (!_isCodecInvalidImageError(error)) {
      return;
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _imageViewFallbackMessageIds.add(messageKey);
    });
    unawaited(_redownloadWithResolvedUrl(message));
  }

  void _applyResolvedUrlForDownload(
      NIMMessage message, NIMMessageImageAttachment attachment) {
    final rawUrl = attachment.url;
    if (!_isWindowsDesktop() || !ThumbHelper.isRemoteHttpUrl(rawUrl)) {
      return;
    }
    final resolvedUrl = _resolveRemoteImageUrl(message, rawUrl!);
    if (resolvedUrl == rawUrl) {
      return;
    }
    attachment.url = resolvedUrl;
  }

  Future<void> _redownloadWithResolvedUrl(NIMMessage message) async {
    final attachment = message.attachment;
    if (attachment is! NIMMessageImageAttachment) {
      return;
    }
    _applyResolvedUrlForDownload(message, attachment);
    if (!ThumbHelper.isRemoteHttpUrl(attachment.url)) {
      return;
    }
    final params = NIMDownloadMessageAttachmentParams(
      attachment: attachment,
      type: NIMDownloadAttachmentType.nimDownloadAttachmentTypeSource,
      thumbSize: NIMSize(),
      messageClientId: message.messageClientId,
    );
    final result =
        await NimCore.instance.storageService.downloadAttachment(params);
    if (!mounted || !result.isSuccess) {
      return;
    }
    final path = result.data;
    if (path == null || path.isEmpty) {
      return;
    }
    attachment.path = path;
    setState(() {});
  }

  String _messageKey(NIMMessage message) {
    return message.messageClientId ?? message.messageServerId ?? '';
  }

  bool _isCodecInvalidImageError(Object error) {
    final message = error.toString();
    return message.contains('Codec failed to produce an image') ||
        message.contains('invalid image data');
  }

  String _appendImageView(String url) {
    if (url.contains('imageView')) {
      return url;
    }
    final separator = url.contains('?') ? '&' : '?';
    return '$url${separator}imageView';
  }

  void _handleKey(RawKeyEvent event) {
    if (event is! RawKeyDownEvent) {
      return;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      Navigator.of(context).maybePop();
      return;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      _goPrevious();
    } else if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      _goNext();
    }
  }

  void _handleBackgroundTap(Offset globalPosition) {
    if (_galleryItems.isEmpty) {
      Navigator.of(context).maybePop();
      return;
    }
    if (_containsKey(_overlayKey, globalPosition, useHitTest: true) ||
        _containsKey(_leftButtonKey, globalPosition) ||
        _containsKey(_rightButtonKey, globalPosition)) {
      return;
    }
    Navigator.of(context).maybePop();
  }

  void _handleSecondaryTap(Offset globalPosition) {
    if (_galleryItems.isEmpty) {
      return;
    }
    if (_containsKey(_overlayKey, globalPosition, useHitTest: true) ||
        _containsKey(_leftButtonKey, globalPosition) ||
        _containsKey(_rightButtonKey, globalPosition)) {
      return;
    }
    final rootBox = _rootKey.currentContext?.findRenderObject() as RenderBox?;
    if (rootBox == null) {
      return;
    }
    final currentMessage = _galleryItems[_currentIndex];
    final attachment = currentMessage.attachment as NIMMessageImageAttachment?;
    if (attachment == null) {
      return;
    }
    final local = rootBox.globalToLocal(globalPosition);
    final imageRect = _calculateImageRect(rootBox.size, attachment);
    if (!imageRect.contains(local)) {
      return;
    }
    _showContextMenu(globalPosition, currentMessage);
  }

  void _showContextMenu(Offset globalPosition, NIMMessage message) {
    final chatMessage = ChatMessage(message);
    try {
      final controller = ChatKitMessagePopMenu(
        chatMessage,
        true,
        context,
        popMenuAction: _contextMenuActions,
        chatUIConfig: _contextMenuConfig,
        desktopMenuYOffset: 0,
        initialRect: Rect.fromCenter(
          center: globalPosition,
          width: 2,
          height: 2,
        ),
      );
      controller.show();
    } catch (error) {
      _log('show context menu fallback: $error');
      _showFallbackContextMenu(globalPosition, chatMessage);
    }
  }

  void _showFallbackContextMenu(
      Offset globalPosition, ChatMessage chatMessage) {
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (overlay == null) {
      return;
    }
    final position = RelativeRect.fromRect(
      Rect.fromLTWH(globalPosition.dx, globalPosition.dy, 1, 1),
      Offset.zero & overlay.size,
    );
    showMenu<String>(
      context: context,
      position: position,
      items: [
        PopupMenuItem<String>(
          value: 'copy',
          child: Text(S.of(context).chatMessageActionCopy),
        ),
        PopupMenuItem<String>(
          value: 'copyData',
          child: Text(S.of(context).chatMessageActionCopyData),
        ),
        if (imageMessageCaption(chatMessage.nimMessage)?.isNotEmpty == true)
          PopupMenuItem<String>(
            value: 'copyText',
            child: Text(S.of(context).chatMessageActionCopyText),
          ),
        PopupMenuItem<String>(
          value: 'save',
          child: Text(S.of(context).chatMessageActionSave),
        ),
      ],
    ).then((value) {
      if (value == 'copy') {
        unawaited(
          MediaAttachmentActions.copyImageToClipboard(chatMessage.nimMessage),
        );
      } else if (value == 'copyData') {
        unawaited(
          MediaAttachmentActions.copyMessageDataToClipboard(
              chatMessage.nimMessage),
        );
      } else if (value == 'copyText') {
        unawaited(
          MediaAttachmentActions.copyMessageTextToClipboard(
              chatMessage.nimMessage),
        );
      } else if (value == 'save') {
        unawaited(
          MediaAttachmentActions.saveImage(chatMessage.nimMessage),
        );
      }
    });
  }

  Rect _calculateImageRect(
      Size containerSize, NIMMessageImageAttachment attachment) {
    final double width = attachment.width?.toDouble() ?? 0;
    final double height = attachment.height?.toDouble() ?? 0;
    if (width <= 0 || height <= 0) {
      return Offset.zero & containerSize;
    }
    final double containerAspect = containerSize.width / containerSize.height;
    final double imageAspect = width / height;
    double displayWidth;
    double displayHeight;
    if (imageAspect > containerAspect) {
      displayWidth = containerSize.width;
      displayHeight = displayWidth / imageAspect;
    } else {
      displayHeight = containerSize.height;
      displayWidth = displayHeight * imageAspect;
    }
    final double dx = (containerSize.width - displayWidth) / 2;
    final double dy = (containerSize.height - displayHeight) / 2;
    return Rect.fromLTWH(dx, dy, displayWidth, displayHeight);
  }

  bool _containsKey(GlobalKey key, Offset globalPosition,
      {bool useHitTest = false}) {
    final context = key.currentContext;
    if (context == null) {
      return false;
    }
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) {
      return false;
    }
    if (useHitTest) {
      final result = BoxHitTestResult();
      final local = renderBox.globalToLocal(globalPosition);
      return renderBox.hitTest(result, position: local);
    }
    final offset = renderBox.localToGlobal(Offset.zero);
    final rect = offset & renderBox.size;
    return rect.contains(globalPosition);
  }

  void _goPrevious() {
    if (_currentIndex <= 0) {
      return;
    }
    _pageController.previousPage(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
    );
  }

  void _goNext() {
    if (_currentIndex >= _galleryItems.length - 1) {
      return;
    }
    _pageController.nextPage(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
    );
  }

  Widget _buildNavButton({required bool isLeft}) {
    final bool enabled =
        isLeft ? _currentIndex > 0 : _currentIndex < _galleryItems.length - 1;
    if (!enabled) {
      return const SizedBox.shrink();
    }
    final key = isLeft ? _leftButtonKey : _rightButtonKey;
    return Positioned.fill(
      left: isLeft ? 0 : null,
      right: isLeft ? null : 0,
      child: Align(
        alignment: isLeft ? Alignment.centerLeft : Alignment.centerRight,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: isLeft ? _goPrevious : _goNext,
            child: Container(
              key: key,
              width: 40,
              height: 40,
              margin: const EdgeInsets.symmetric(horizontal: 24),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.35),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isLeft ? Icons.arrow_back_ios_new : Icons.arrow_forward_ios,
                size: 20,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIndexIndicator() {
    if (_galleryItems.length <= 1) {
      return const SizedBox.shrink();
    }
    return Positioned(
      top: 28,
      left: 0,
      right: 0,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.45),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            '${_currentIndex + 1}/${_galleryItems.length}',
            style: const TextStyle(color: Colors.white, fontSize: 14),
          ),
        ),
      ),
    );
  }

  ChatUIConfig _buildContextMenuConfig() {
    return ChatUIConfig(
      popMenuConfig: PopMenuConfig(
        enableCopy: true,
        enableSave: true,
        enableForward: false,
        enableReply: false,
        enablePin: false,
        enableMultiSelect: false,
        enableCollect: false,
        enableDelete: false,
        enableRevoke: false,
        enableVoiceSwitch: false,
        enableQuickReaction: false,
        enableReadStatus: false,
      ),
      quickReactionEmojis: const [],
    );
  }

  PopMenuAction _buildContextMenuActions() {
    final locateCallback = widget.onLocateToChat;
    return PopMenuAction(
      onMessageCopy: (chatMessage) {
        unawaited(MediaAttachmentActions.copyImageToClipboard(
            chatMessage.nimMessage));
        return true;
      },
      onMessageCopyData: (chatMessage) {
        unawaited(MediaAttachmentActions.copyMessageDataToClipboard(
            chatMessage.nimMessage));
        return true;
      },
      onMessageCopyText: (chatMessage) {
        unawaited(MediaAttachmentActions.copyMessageTextToClipboard(
            chatMessage.nimMessage));
        return true;
      },
      onMessageSave: (chatMessage) {
        final type = chatMessage.nimMessage.messageType;
        if (type == NIMMessageType.image) {
          unawaited(MediaAttachmentActions.saveImage(chatMessage.nimMessage));
        } else if (type == NIMMessageType.video) {
          unawaited(MediaAttachmentActions.saveVideo(chatMessage.nimMessage));
        }
        return true;
      },
      onMessageLocate: locateCallback == null
          ? null
          : (chatMessage) {
              unawaited(locateCallback(chatMessage.nimMessage));
              return true;
            },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_galleryItems.isEmpty) {
      return const SizedBox.shrink();
    }
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (details) => _handleBackgroundTap(details.globalPosition),
        onSecondaryTapUp: (details) =>
            _handleSecondaryTap(details.globalPosition),
        child: RawKeyboardListener(
          focusNode: _keyboardFocusNode,
          autofocus: true,
          onKey: _handleKey,
          child: Container(
            key: _rootKey,
            color: Colors.transparent,
            child: Stack(
              children: [
                PhotoViewGallery.builder(
                  scrollPhysics: const BouncingScrollPhysics(),
                  gaplessPlayback: true,
                  reverse: true,
                  builder: _buildItem,
                  itemCount: _galleryItems.length,
                  pageController: _pageController,
                  onPageChanged: (index) {
                    setState(() {
                      _currentIndex = index;
                    });
                  },
                ),
                _buildIndexIndicator(),
                _buildNavButton(isLeft: true),
                _buildNavButton(isLeft: false),
                MediaBottomActionOverlay(
                  _galleryItems[_currentIndex],
                  key: _overlayKey,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
