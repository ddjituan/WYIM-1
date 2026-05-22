// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit/extension.dart';
import 'package:nim_chatkit_ui/chat_kit_client.dart';
import 'package:nim_chatkit_ui/helper/thumb_helper.dart';
import 'package:nim_chatkit_ui/services/media_auto_download_policy.dart';
import 'package:nim_chatkit_ui/services/media_settings_service.dart';
import 'package:nim_core_v2/nim_core.dart';

class ChatThumbView extends StatefulWidget {
  const ChatThumbView(
      {Key? key,
      required this.message,
      required this.radius,
      this.onTap,
      this.thumbFromRemote = true,
      this.size})
      : super(key: key);

  final NIMMessage message;
  final BorderRadius radius;
  final Function()? onTap;

  final bool thumbFromRemote;
  final Size? size;

  @override
  State<StatefulWidget> createState() => _ChatThumbViewState();
}

class _ChatThumbViewState extends State<ChatThumbView> {
  late MediaSettings _mediaSettings;
  late final VoidCallback _settingsListener;

  //发送的时候本地路径保存，Android 端在发送成功后会将文件copy到缓存，
  // 导致本地Path变更，图片会闪烁，此字段不更新，解决发送消息后闪烁问题
  String? _localPath;
  bool _autoDownloadScheduled = false;
  final Set<String> _imageViewFallbackUrls = <String>{};

  _isSelf() {
    return widget.message.isSelf == true;
  }

  double _getImageRatio() {
    var attachment;
    if (widget.message.attachment is NIMMessageImageAttachment) {
      attachment = widget.message.attachment as NIMMessageImageAttachment;
    } else if (widget.message.attachment is NIMMessageVideoAttachment) {
      attachment = widget.message.attachment as NIMMessageVideoAttachment;
    }
    if (attachment.width != null &&
        attachment.width != 0 &&
        attachment.height != null &&
        attachment.height != 0) {
      return attachment.width! / attachment.height!;
    }
    return 1.0;
  }

  Widget _placeHolder(double aspectRatio, {double? width}) {
    final imagePlaceHolder =
        ChatKitClient.instance.chatUIConfig.imagePlaceHolder;
    if (imagePlaceHolder != null) {
      return imagePlaceHolder.call(aspectRatio, width: width);
    }
    return Container(
      width: width,
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: Container(
          decoration: const BoxDecoration(color: Colors.black26),
        ),
      ),
    );
  }

  Widget getImage(Widget image) {
    // 检查是否已经处于 Hero 树中，避免嵌套 Hero
    bool isInsideHero = false;
    if (mounted) {
      try {
        isInsideHero = context.findAncestorWidgetOfExactType<Hero>() != null;
      } catch (_) {
        // 如果当前 Element 已经脱离树，直接按非 Hero 处理，避免 null 访问
        isInsideHero = false;
      }
    }

    Widget content = SizedBox.expand(child: image);
    if (!isInsideHero) {
      content = Hero(
        tag:
            '${widget.message.messageServerId}${widget.message.messageClientId}',
        child: content,
      );
    }

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xffe2e5e8), width: 1),
        borderRadius: widget.radius,
      ),
      child: ClipRRect(
        borderRadius: widget.radius,
        child: GestureDetector(
          onTap: widget.onTap,
          child: content,
        ),
      ),
    );
  }

  Widget _networkImage(String url) {
    final resolvedUrl = _resolveNetworkUrl(url);
    return getImage(CachedNetworkImage(
      imageUrl: resolvedUrl,
      cacheKey: resolvedUrl,
      placeholder: (context, url) => _placeHolder(_getImageRatio()),
      errorWidget: (context, failedUrl, error) {
        _tryEnableImageViewFallback(url, error);
        return _placeHolder(_getImageRatio());
      },
      fit: BoxFit.cover,
      fadeInDuration: const Duration(milliseconds: 0),
    ));
  }

  Widget _localImage(String path) {
    return Stack(
      alignment: _isSelf()
          ? AlignmentDirectional.topEnd
          : AlignmentDirectional.topStart,
      children: [
        getImage(Image.file(
          File(path),
          fit: BoxFit.cover,
        ))
      ],
    );
  }

  Widget _imageBuilder() {
    if (widget.message.attachment is NIMMessageImageAttachment) {
      return _imageBuilderForPicture();
    } else if (widget.message.attachment is NIMMessageVideoAttachment) {
      return _imageBuilderForVideo();
    }
    return _placeHolder(1);
  }

  Widget _imageBuilderForVideo() {
    if (widget.thumbFromRemote && _getUrlForVideo().isNotEmpty) {
      return _networkImage(_getUrlForVideo());
    }
    return _placeHolder(_getImageRatio());
  }

  Widget _imageBuilderForPicture() {
    if (_isGifAttachment() && !_mediaSettings.autoPlayGif) {
      return _buildGifPreview();
    }
    String path = _getPathForImage();
    if (_fileExistCheck(path)) {
      return _localImage(path);
    }
    var url = _getUrlForImage();
    if (url.isEmpty) {
      return _placeHolder(_getImageRatio());
    }
    return _networkImage(url);
  }

  String _getPathForImage() {
    if (_localPath?.isNotEmpty == true) {
      return _localPath!;
    }
    if (widget.message.attachment is NIMMessageImageAttachment) {
      NIMMessageImageAttachment attachment =
          widget.message.attachment as NIMMessageImageAttachment;
      var path = attachment.path ?? "";
      if (widget.message.isSelf == true) {
        _localPath = path;
      }
      return path;
    }
    return "";
  }

  String _getUrlForImage() {
    if (widget.message.attachment is NIMMessageImageAttachment) {
      NIMMessageImageAttachment attachment =
          widget.message.attachment as NIMMessageImageAttachment;
      if (!ThumbHelper.isRemoteHttpUrl(attachment.url)) {
        return "";
      }

      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
        return attachment.url ?? "";
      }

      var thumbUrl = ThumbHelper.makeImageThumbUrl(context,
          attachment.url ?? '', attachment.width ?? 0, attachment.height ?? 0);
      return thumbUrl ?? attachment.url ?? "";
    }
    return "";
  }

  String _getUrlForVideo() {
    if (widget.message.attachment is NIMMessageVideoAttachment) {
      NIMMessageVideoAttachment attachment =
          widget.message.attachment as NIMMessageVideoAttachment;
      if (!ThumbHelper.isRemoteHttpUrl(attachment.url)) {
        return "";
      }
      var thumbUrl = ThumbHelper.makeVideoThumbUrl(attachment.url);
      return thumbUrl ?? "";
    }
    return "";
  }

  bool _fileExistCheck(String path) {
    bool exist = path.isNotEmpty && File(path).existsSync();
    //localPath置为无效
    if (!exist) {
      _localPath = '';
    }
    return exist;
  }

  @override
  void initState() {
    super.initState();
    _mediaSettings = MediaSettingsService.instance.settings;
    _settingsListener = () {
      final updated = MediaSettingsService.instance.settings;
      if (!mounted || updated == _mediaSettings) {
        return;
      }
      final previous = _mediaSettings;
      _mediaSettings = updated;
      if (_mediaSettings.autoDownload && !previous.autoDownload) {
        _maybeAutoDownload();
      }
      if (_mediaSettings.autoPrecache && !previous.autoPrecache) {
        _maybePrecache();
      }
      setState(() {});
    };
    MediaSettingsService.instance.addListener(_settingsListener);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeAutoDownload();
      _maybePrecache();
    });
  }

  @override
  void dispose() {
    MediaSettingsService.instance.removeListener(_settingsListener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    if (size != null) {
      return SizedBox(
        width: size.width,
        height: size.height,
        child: _imageBuilder(),
      );
    }
    return Container(
      constraints: const BoxConstraints(maxWidth: 222, maxHeight: 222),
      child: _imageBuilder(),
    );
  }

  Future<void> _maybeAutoDownload() async {
    if (!mounted || _autoDownloadScheduled || !_mediaSettings.autoDownload) {
      return;
    }
    final attachment = widget.message.attachment;
    if (attachment is! NIMMessageAttachment) {
      return;
    }
    final allowAutoDownload = await MediaAutoDownloadPolicy.shouldAutoDownload(
      settings: _mediaSettings,
      attachment: attachment,
    );
    if (!allowAutoDownload) {
      return;
    }
    if (widget.message.isFileDownload()) {
      _autoDownloadScheduled = true;
      return;
    }
    if (attachment is NIMMessageImageAttachment) {
      final path = _getPathForImage();
      if (path.isNotEmpty && File(path).existsSync()) {
        _autoDownloadScheduled = true;
        return;
      }
    } else if (attachment is NIMMessageVideoAttachment) {
      final path = attachment.path;
      if (path?.isNotEmpty == true && File(path!).existsSync()) {
        _autoDownloadScheduled = true;
        return;
      }
    }
    final params = NIMDownloadMessageAttachmentParams(
      attachment: attachment,
      type: NIMDownloadAttachmentType.nimDownloadAttachmentTypeSource,
      thumbSize: attachment is NIMMessageVideoAttachment
          ? NIMSize(width: attachment.width, height: attachment.height)
          : NIMSize(),
      messageClientId: widget.message.messageClientId,
    );
    _autoDownloadScheduled = true;
    try {
      final result =
          await NimCore.instance.storageService.downloadAttachment(params);
      if (!mounted || !result.isSuccess) {
        _autoDownloadScheduled = false;
        return;
      }

      final downloadedPath = result.data;
      if (downloadedPath == null || downloadedPath.isEmpty) {
        _autoDownloadScheduled = false;
        return;
      }

      if (attachment is NIMMessageImageAttachment) {
        attachment.path = downloadedPath;
        _localPath = downloadedPath;
      } else if (attachment is NIMMessageVideoAttachment) {
        attachment.path = downloadedPath;
      }

      if (mounted) {
        setState(() {});
      }
    } catch (_) {
      _autoDownloadScheduled = false;
    }
  }

  Future<void> _maybePrecache() async {
    // 当前会话不再预缓存缩略图，直接依赖自动下载逻辑。
    return;
  }

  bool _isGifAttachment() {
    if (widget.message.attachment is! NIMMessageImageAttachment) {
      return false;
    }
    final attachment = widget.message.attachment as NIMMessageImageAttachment;
    bool check(String? candidate) {
      if (candidate == null || candidate.isEmpty) {
        return false;
      }
      final uri = Uri.tryParse(candidate);
      final lower =
          (uri?.path.isNotEmpty == true ? uri!.path : candidate).toLowerCase();
      return lower.endsWith('.gif');
    }

    return check(attachment.path) || check(attachment.url);
  }

  Widget _buildGifPreview() {
    final staticUrl = _getStaticGifUrl();
    final base = staticUrl.isNotEmpty
        ? _networkImage(staticUrl)
        : _placeHolder(_getImageRatio());
    return Stack(
      children: [
        base,
        Positioned.fill(
          child: IgnorePointer(
            child: ClipRRect(
              borderRadius: widget.radius,
              child: Container(
                alignment: Alignment.bottomRight,
                padding: const EdgeInsets.all(6),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'GIF',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  String _getStaticGifUrl() {
    final dynamicUrl = _getUrlForImage();
    if (dynamicUrl.isEmpty) {
      return dynamicUrl;
    }
    if (dynamicUrl.contains('tostatic=')) {
      return dynamicUrl.replaceFirst(RegExp(r'tostatic=\d'), 'tostatic=1');
    }
    final separator = dynamicUrl.contains('?') ? '&' : '?';
    return '$dynamicUrl${separator}tostatic=1';
  }

  bool _isWindowsDesktop() {
    return !kIsWeb && Platform.isWindows;
  }

  String _resolveNetworkUrl(String originalUrl) {
    if (!_isWindowsDesktop()) {
      return originalUrl;
    }
    if (_imageViewFallbackUrls.contains(originalUrl)) {
      return _appendImageView(originalUrl);
    }
    return originalUrl;
  }

  void _tryEnableImageViewFallback(String originalUrl, Object error) {
    if (!_isWindowsDesktop()) {
      return;
    }
    if (_imageViewFallbackUrls.contains(originalUrl) ||
        originalUrl.contains('imageView')) {
      return;
    }
    if (!_isCodecInvalidImageError(error)) {
      return;
    }
    _imageViewFallbackUrls.add(originalUrl);
    if (!mounted) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {});
      }
    });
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
}
