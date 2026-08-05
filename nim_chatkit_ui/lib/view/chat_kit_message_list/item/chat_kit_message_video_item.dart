// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:async';
import 'dart:io';

import 'package:common/common.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_svg/svg.dart';
import 'package:netease_common_ui/extension.dart';
import 'package:netease_common_ui/widgets/neListView/frame_separate_widget.dart';
import 'package:nim_chatkit/extension.dart';
import 'package:nim_chatkit/repo/chat_service_observer_repo.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';
import 'package:nim_chatkit_ui/media/audio_player.dart';
import 'package:nim_chatkit_ui/media/video.dart';
import 'package:nim_chatkit_ui/media/desktop/desktop_video_viewer.dart';
import 'package:nim_chatkit_ui/services/media_auto_download_policy.dart';
import 'package:nim_chatkit_ui/services/media_settings_service.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/widgets/chat_thumb_view.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/widgets/chat_media_size_helper.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import 'package:visibility_detector/visibility_detector.dart';
import 'package:yunxin_alog/yunxin_alog.dart';

import '../../../chat_kit_client.dart';
import '../../../view_model/chat_view_model.dart';

class _InlineVideoSession {
  _InlineVideoSession({
    required this.controller,
    required this.sourcePath,
    required this.position,
    required this.inlinePlaying,
    required this.shouldBePlaying,
    required this.pausedByVisibilityLoss,
  });

  final VideoPlayerController controller;
  final String? sourcePath;
  final Duration position;
  final bool inlinePlaying;
  final bool shouldBePlaying;
  final bool pausedByVisibilityLoss;
  Timer? _disposeTimer;

  void scheduleAutoDispose(Duration delay, VoidCallback action) {
    cancelAutoDispose();
    _disposeTimer = Timer(delay, action);
  }

  void cancelAutoDispose() {
    _disposeTimer?.cancel();
    _disposeTimer = null;
  }

  void disposeNow() {
    cancelAutoDispose();
    void doDispose() {
      try {
        controller.dispose();
      } catch (_) {}
    }

    final phase = SchedulerBinding.instance.schedulerPhase;
    final shouldDefer = phase == SchedulerPhase.transientCallbacks ||
        phase == SchedulerPhase.midFrameMicrotasks ||
        phase == SchedulerPhase.persistentCallbacks;
    if (shouldDefer) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        doDispose();
      });
      return;
    }
    doDispose();
  }
}

class _InlineVideoSessionCache {
  static const Duration _kKeepAliveDuration = Duration(seconds: 5);
  static final Map<String, _InlineVideoSession> _cache = {};

  static _InlineVideoSession? claim(String key) {
    final entry = _cache.remove(key);
    entry?.cancelAutoDispose();
    return entry;
  }

  static void store(String key, _InlineVideoSession session) {
    session.scheduleAutoDispose(_kKeepAliveDuration, () {
      session.disposeNow();
      if (identical(_cache[key], session)) {
        _cache.remove(key);
      }
    });
    _cache[key] = session;
  }

  static void purge(String key) {
    final entry = _cache.remove(key);
    entry?.disposeNow();
  }
}

class ChatKitMessageVideoItem extends StatefulWidget {
  final NIMMessage message;

  ///独立的文件，比如合并转发后的文件
  final bool independentFile;
  final ValueChanged<bool>? keepAliveChanged;
  final bool reuseInlineSession;

  const ChatKitMessageVideoItem(
      {Key? key,
      required this.message,
      this.independentFile = false,
      this.keepAliveChanged,
      this.reuseInlineSession = true})
      : super(key: key);

  @override
  State<StatefulWidget> createState() => _ChatKitMessageVideoState();
}

class _ChatKitMessageVideoState extends State<ChatKitMessageVideoItem>
    with AutomaticKeepAliveClientMixin {
  static final Map<String, _ChatKitMessageVideoState> _activeStates = {};
  static const double _kVisibilityPlaybackThreshold = 0.2;
  StreamSubscription? _subscriptionMsgDownload;
  late StreamController<double> _progress;

  String? _localPath;
  late MediaSettings _mediaSettings;
  late final VoidCallback _settingsListener;
  bool _autoDownloadTriggered = false;
  VideoPlayerController? _inlineController;
  Future<void>? _controllerInitializeFuture;
  bool _isInlinePlaying = false;
  bool _isVisibleInViewport = false;
  bool _isStartingPlayback = false;
  Future<String?>? _downloadFuture;
  String? _currentControllerSource;
  Duration _inlinePlaybackPosition = Duration.zero;
  VoidCallback? _controllerListener;
  VideoPlayerController? _listenerAttachedController;
  Timer? _visibilityLossDebounce;
  bool _pausedByVisibilityLoss = false;
  Timer? _visibilityRecoveryTimer;
  VisibilityInfo? _lastVisibilityInfo;
  bool _pendingVisibilityLoss = false;
  bool _shouldBePlaying = false;
  bool _isRecoveringPlayback = false;
  bool _visibilityGraceActive = false;
  Timer? _visibilityGraceTimer;
  bool _inPreview = false;
  bool _resumeCheckScheduled = false;
  bool _controllerDisposedCleanupScheduled = false;
  final Set<VideoPlayerController> _deferredDisposeControllers =
      <VideoPlayerController>{};

  String get _messageCacheKey => _messageCacheKeyForMessage(widget.message);

  NIMMessageVideoAttachment get attachment =>
      widget.message.attachment as NIMMessageVideoAttachment;

  String _videoDuration() {
    if (attachment.duration != null) {
      int sec = (attachment.duration! / 1000).ceil();
      return sec.formatTimeMMSS();
    }
    return '';
  }

  Size _getVideoSize(BuildContext context) {
    return ChatMediaSizeHelper.resolve(
      context: context,
      width: attachment.width?.toDouble(),
      height: attachment.height?.toDouble(),
    );
  }

  Widget _buildLoading() {
    return StreamBuilder<double>(
        stream: _progress.stream,
        initialData: 1,
        builder: (BuildContext context, AsyncSnapshot<double> snapshot) {
          _log(
              'buildLoading file downloaded:${widget.message.isFileDownload()}, progress:${snapshot.data}');
          if (widget.message.isFileDownload() || snapshot.data == 1) {
            return CommonSvgPicture.asset(
              'images/ic_video_player.svg',
              package: kPackage,
              width: 60,
              height: 60,
            );
          }
          return Stack(
            alignment: Alignment.center,
            children: [
              CommonSvgPicture.asset(
                'images/ic_video_pause_thumb.svg',
                package: kPackage,
                width: 13,
                height: 18,
              ),
              SizedBox(
                width: 42,
                height: 42,
                child: CircularProgressIndicator(
                  value: snapshot.data,
                  color: Colors.white,
                  backgroundColor: const Color(0x4d000000),
                ),
              )
            ],
          );
        });
  }

  Future<void> _goVideoViewer(String? path) async {
    var attachment = widget.message.attachment as NIMMessageVideoAttachment;
    if (attachment.path?.isNotEmpty != true) {
      attachment.path = path;
    }

    //播放视频前停止播放语音消息
    ChatAudioPlayer.instance.stopAll();
    _info('goVideoViewer start path:$path');

    final bool isDesktop = _isDesktopPlatform;
    if (isDesktop) {
      await _pushDesktopOverlay(DesktopVideoViewer(message: widget.message));
      _info('goVideoViewer desktop done');
      return;
    }
    await NavigationHelper.pushPage(
      context,
      (_) => VideoViewer(
        message: widget.message,
      ),
      transitionDuration: const Duration(milliseconds: 300),
      reverseTransitionDuration: const Duration(milliseconds: 300),
      transitionsBuilder: (_, __, ___, child) => child,
      barrierDismissible: true,
      barrierColor: Colors.black.withOpacity(0.8),
    );
    _info('goVideoViewer mobile done');
  }

  void _videoOnTap() async {
    LogUtils.instance
        .i('VideoItem', '视频被点击. msgId: ${widget.message.messageClientId}');
    if (attachment.path?.isNotEmpty == true) {
      _cacheLocalPath(attachment.path);
    }
    _inPreview = true;
    _pauseInlinePlayback();
    _disposeInlineController(cacheForReuse: false);
    try {
      final readyPath = await _ensureLocalPath();
      if (!mounted) {
        return;
      }
      if (readyPath?.isNotEmpty == true && File(readyPath!).existsSync()) {
        LogUtils.instance.i('VideoItem', '打开视频，path: $readyPath');
        _cacheLocalPath(readyPath);
        await _goVideoViewer(_localPath);
        return;
      }
      LogUtils.instance.i('VideoItem', '文件不存在，开始下载');
      final params = _createDownloadParams();
      try {
        final result =
            await NimCore.instance.storageService.downloadAttachment(params);
        final dataPath = result.data;
        if (dataPath?.isNotEmpty == true) {
          LogUtils.instance.i('VideoItem', '下载成功: $dataPath');
          final processed = await _processDownloadedFile(dataPath!);
          LogUtils.instance.i('VideoItem', 'path: $processed');
          if (mounted) {
            await _goVideoViewer(_localPath);
          }
        } else {
          LogUtils.instance.e('VideoItem', '下载成功路径为空');
        }
      } catch (error) {
        LogUtils.instance.e('VideoItem', '下载失败', error);
        _log('manual download failed: $error');
      }
    } finally {
      if (mounted) {
        _inPreview = false;
        _updatePlaybackState();
      }
    }
  }

  @override
  void initState() {
    super.initState();
    if (widget.reuseInlineSession) {
      _restoreCachedSessionIfNeeded();
      _activeStates[_messageCacheKey] = this;
    }
    _progress = StreamController<double>.broadcast();
    _mediaSettings = MediaSettingsService.instance.settings;
    _settingsListener = () {
      final updated = MediaSettingsService.instance.settings;
      if (updated == _mediaSettings) {
        return;
      }
      final previous = _mediaSettings;
      _mediaSettings = updated;
      _info(
          'settings changed autoDownload:${_mediaSettings.autoDownload} autoPlay:${_mediaSettings.autoPlayVideo}');
      if (_mediaSettings.autoDownload && !previous.autoDownload) {
        _maybeAutoDownload();
      }
      if (_mediaSettings.autoPlayVideo != previous.autoPlayVideo) {
        if (_mediaSettings.autoPlayVideo) {
          _updatePlaybackState();
        } else {
          _pauseInlinePlayback();
        }
        if (mounted) {
          setState(() {});
        }
      }
    };
    MediaSettingsService.instance.addListener(_settingsListener);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeAutoDownload();
      _updatePlaybackState();
    });

    _subscriptionMsgDownload =
        ChatServiceObserverRepo.observeAttachmentProgress().listen((event) {
      if (event.downloadParam?.messageClientId ==
          widget.message.messageClientId) {
        _log(
            'onAttachmentProgress -->> ${event.downloadParam?.messageClientId} : ${event.progress}');
        if (event.progress != null) {
          final ratio = (event.progress!.clamp(0, 100)) / 100;
          _emitProgress(ratio);
          if (ratio >= 1) {
            _onAttachmentReady();
          }
        }
      }
    });
  }

  @override
  void didUpdateWidget(covariant ChatKitMessageVideoItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.reuseInlineSession) {
      return;
    }
    final oldClientId = oldWidget.message.messageClientId;
    final newClientId = widget.message.messageClientId;
    final oldServerId = oldWidget.message.messageServerId;
    final newServerId = widget.message.messageServerId;

    // 只要有一个非空 ID 相同，就认为是同一条消息
    final bool sameClient = newClientId != null && newClientId == oldClientId;
    final bool sameServer = newServerId != null && newServerId == oldServerId;
    final bool allNull = newClientId == null &&
        oldClientId == null &&
        newServerId == null &&
        oldServerId == null;

    if (!sameClient && !sameServer && !allNull) {
      final oldKey = _messageCacheKeyForMessage(oldWidget.message);
      if (_activeStates[oldKey] == this) {
        _activeStates.remove(oldKey);
      }
      _activeStates[_messageCacheKey] = this;
      _InlineVideoSessionCache.purge(oldKey);
      _resetForNewMessage();
    }
  }

  @override
  void dispose() {
    if (widget.reuseInlineSession) {
      if (_activeStates[_messageCacheKey] == this) {
        _activeStates.remove(_messageCacheKey);
      }
      _disposeInlineController(cacheForReuse: true);
    } else {
      _disposeInlineController(cacheForReuse: false);
    }
    _progress.close();
    _subscriptionMsgDownload?.cancel();
    MediaSettingsService.instance.removeListener(_settingsListener);
    _cancelVisibilityDebounce();
    _stopVisibilityRecoveryPolling();
    _endVisibilityGracePeriod();
    _pendingVisibilityLoss = false;
    _lastVisibilityInfo = null;
    widget.keepAliveChanged?.call(false);
    super.dispose();
  }

  void _log(String content) {
    Alog.d(tag: 'ChatKit', moduleName: 'video item -->> ', content: content);
  }

  void _info(String content) {
    LogUtils.instance.i('VideoItem', content);
  }

  void _notifyKeepAlive() {
    if (!mounted) {
      return;
    }
    widget.keepAliveChanged?.call(_shouldBePlaying);
  }

  VideoPlayerValue? _tryGetControllerValue(
    VideoPlayerController? controller, {
    required String scene,
  }) {
    if (controller == null) {
      return null;
    }
    try {
      return controller.value;
    } catch (error) {
      _log('controller value unavailable at $scene: $error');
      _handleDisposedInlineController(controller, scene: scene);
      return null;
    }
  }

  void _handleDisposedInlineController(
    VideoPlayerController controller, {
    required String scene,
  }) {
    if (!identical(_inlineController, controller)) {
      return;
    }
    _info('inline controller disposed unexpectedly at $scene, reset state');
    _inlineController = null;
    _controllerInitializeFuture = null;
    _currentControllerSource = null;
    _controllerListener = null;
    _listenerAttachedController = null;
    _isInlinePlaying = false;
    _shouldBePlaying = false;
    _pausedByVisibilityLoss = false;
    _inlinePlaybackPosition = Duration.zero;
    _notifyKeepAlive();
    if (!mounted || _controllerDisposedCleanupScheduled) {
      return;
    }
    _controllerDisposedCleanupScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controllerDisposedCleanupScheduled = false;
      if (!mounted) {
        return;
      }
      setState(() {});
    });
  }

  void _disposeControllerSafely(VideoPlayerController controller) {
    if (_deferredDisposeControllers.contains(controller)) {
      return;
    }

    void disposeAtFrameEnd() {
      _deferredDisposeControllers.remove(controller);
      try {
        controller.dispose();
      } catch (error) {
        _log('dispose inline controller failed: $error');
      }
    }

    _deferredDisposeControllers.add(controller);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      disposeAtFrameEnd();
    });
  }

  void _beginVisibilityGracePeriod() {
    _visibilityGraceActive = true;
    _visibilityGraceTimer?.cancel();
    _visibilityGraceTimer = Timer(const Duration(milliseconds: 600), () {
      _visibilityGraceActive = false;
      _visibilityGraceTimer = null;
    });
  }

  void _endVisibilityGracePeriod() {
    _visibilityGraceTimer?.cancel();
    _visibilityGraceTimer = null;
    _visibilityGraceActive = false;
  }

  void _restoreCachedSessionIfNeeded() {
    if (!widget.reuseInlineSession) {
      return;
    }
    final activeState = _activeStates[_messageCacheKey];
    if (activeState != null &&
        activeState != this &&
        activeState._inlineController != null) {
      _log('restore session from active state: $_messageCacheKey');
      _inlineController = activeState._inlineController;
      _currentControllerSource = activeState._currentControllerSource;
      _inlinePlaybackPosition = activeState._inlinePlaybackPosition;
      _isInlinePlaying = activeState._isInlinePlaying;
      _shouldBePlaying = activeState._shouldBePlaying;
      _pausedByVisibilityLoss = activeState._pausedByVisibilityLoss;

      if (activeState._controllerListener != null) {
        _inlineController!.removeListener(activeState._controllerListener!);
        activeState._controllerListener = null;
      }
      activeState._listenerAttachedController = null;
      activeState._inlineController = null;
      activeState._currentControllerSource = null;

      _isVisibleInViewport = true;
      _notifyKeepAlive();
      _beginVisibilityGracePeriod();
      _attachControllerListener(_inlineController!);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        if (_shouldBePlaying) {
          _ensureControllerPlaying();
        }
      });
      return;
    }

    final cached = _InlineVideoSessionCache.claim(_messageCacheKey);
    if (cached == null) {
      return;
    }
    _log('restore inline session cache: $_messageCacheKey');
    _inlineController = cached.controller;
    _currentControllerSource = cached.sourcePath;
    _inlinePlaybackPosition = cached.position;
    _isInlinePlaying = cached.inlinePlaying;
    _shouldBePlaying = cached.shouldBePlaying;
    _pausedByVisibilityLoss = cached.pausedByVisibilityLoss;
    _isVisibleInViewport = true;
    _notifyKeepAlive();
    _beginVisibilityGracePeriod();
    _attachControllerListener(cached.controller);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      if (_shouldBePlaying) {
        _ensureControllerPlaying();
      }
    });
  }

  Future<void> _maybeAutoDownload() async {
    if (_autoDownloadTriggered || !_mediaSettings.autoDownload) {
      return;
    }
    _info('maybeAutoDownload start');
    if (widget.message.isFileDownload()) {
      _autoDownloadTriggered = true;
      _info('autoDownload skipped: already downloaded');
      return;
    }
    final existingPath = _resolveExistingLocalPath(attachment.path);
    if (existingPath != null) {
      _autoDownloadTriggered = true;
      await _processDownloadedFile(existingPath);
      _info('autoDownload use existing path:$existingPath');
      return;
    }
    if ((attachment.url ?? '').isEmpty) {
      _info('autoDownload skipped: empty url');
      return;
    }
    final allowAutoDownload = await MediaAutoDownloadPolicy.shouldAutoDownload(
      settings: _mediaSettings,
      attachment: attachment,
    );
    if (!allowAutoDownload) {
      _info('autoDownload disallowed by policy');
      return;
    }
    final params = NIMDownloadMessageAttachmentParams(
        attachment: attachment,
        type: NIMDownloadAttachmentType.nimDownloadAttachmentTypeSource,
        thumbSize: NIMSize(width: attachment.width, height: attachment.height),
        messageClientId: widget.message.messageClientId);
    _autoDownloadTriggered = true;
    try {
      final result =
          await NimCore.instance.storageService.downloadAttachment(params);
      final downloadedPath = result.data;
      if (downloadedPath != null &&
          downloadedPath.isNotEmpty &&
          File(downloadedPath).existsSync()) {
        await _processDownloadedFile(downloadedPath);
        _onAttachmentReady();
        _info('autoDownload success path:$downloadedPath');
      }
    } catch (_) {
      _info('autoDownload failed');
      _autoDownloadTriggered = false;
    }
  }

  void _emitProgress(double value) {
    if (_progress.isClosed) {
      return;
    }
    final normalized = value.clamp(0, 1).toDouble();
    _progress.add(normalized);
  }

  void _cacheLocalPath(String? path) {
    if (path == null || path.isEmpty) {
      return;
    }
    _localPath = path;
    attachment.path = path;
  }

  Future<String> _ensureVideoFileHasExtension(String path) async {
    if (_hasFileExtension(path)) {
      return path;
    }
    final ext = _preferredVideoExtension();
    if (ext == null || ext.isEmpty) {
      return path;
    }
    final sanitizedExt = ext.startsWith('.') ? ext.substring(1) : ext;
    if (sanitizedExt.isEmpty) {
      return path;
    }
    final targetPath = '$path.$sanitizedExt';
    final sourceFile = File(path);
    if (!sourceFile.existsSync()) {
      return path;
    }
    final targetFile = File(targetPath);
    if (targetFile.existsSync()) {
      return targetPath;
    }
    if (targetPath == path) {
      return path;
    }
    try {
      final file = await sourceFile.rename(targetPath);
      return file.path;
    } catch (linkError) {
      _log('link video file failed: $linkError');
      try {
        final copied = await sourceFile.copy(targetPath);
        return copied.path;
      } catch (copyError) {
        _log('copy video file failed: $copyError');
        return path;
      }
    }
  }

  String? _resolveExistingLocalPath(String? rawPath) {
    final path = rawPath?.trim();
    if (path == null || path.isEmpty) {
      return null;
    }
    if (File(path).existsSync()) {
      return path;
    }

    if (_hasFileExtension(path)) {
      return null;
    }

    final candidates = <String>[];
    final preferred = _preferredVideoExtension();
    if (preferred != null && preferred.isNotEmpty) {
      final normalized =
          preferred.startsWith('.') ? preferred.substring(1) : preferred;
      candidates.add(normalized);
    }
    if (!candidates.contains('mp4')) {
      candidates.add('mp4');
    }

    for (final ext in candidates) {
      final candidate = '$path.$ext';
      if (File(candidate).existsSync()) {
        return candidate;
      }
    }
    return null;
  }

  bool _hasFileExtension(String path) {
    final normalizedPath = path.replaceAll('\\', '/');
    final fileName = normalizedPath.split('/').last;
    final dotIndex = fileName.lastIndexOf('.');
    return dotIndex > 0 && dotIndex < fileName.length - 1;
  }

  String? _preferredVideoExtension() {
    final raw = attachment.ext?.trim();
    if (raw?.isNotEmpty == true) {
      final normalized = raw!.startsWith('.') ? raw.substring(1) : raw;
      return normalized.toLowerCase();
    }
    return null;
  }

  Future<String> _processDownloadedFile(String path) async {
    final normalized = await _ensureVideoFileHasExtension(path);
    _cacheLocalPath(normalized);
    _emitProgress(1);
    return normalized;
  }

  String _escapePathForFfmpeg(String path) {
    return path.replaceAll("'", "\\'");
  }

  void _onAttachmentReady() {
    if (!mounted) {
      return;
    }
    _updatePlaybackState();
  }

  NIMDownloadMessageAttachmentParams _createDownloadParams() {
    return NIMDownloadMessageAttachmentParams(
      attachment: attachment,
      type: NIMDownloadAttachmentType.nimDownloadAttachmentTypeSource,
      thumbSize: NIMSize(width: attachment.width, height: attachment.height),
      messageClientId: widget.message.messageClientId,
    );
  }

  Future<String?> _ensureLocalPath({bool allowDownload = true}) async {
    LogUtils.instance
        .i('VideoItem', '检测本地路径. msgId: ${widget.message.messageClientId}');
    final cachedPath = _localPath;
    final resolvedCache = _resolveExistingLocalPath(cachedPath);
    if (resolvedCache != null) {
      LogUtils.instance.i('VideoItem', '使用缓存: $resolvedCache');
      return _processDownloadedFile(resolvedCache);
    }

    final attachmentPath = attachment.path;
    final resolvedAttachment = _resolveExistingLocalPath(attachmentPath);
    if (resolvedAttachment != null) {
      LogUtils.instance.i('VideoItem', '使用附件: $resolvedAttachment');
      return _processDownloadedFile(resolvedAttachment);
    }

    final pending = _downloadFuture;
    if (pending != null) {
      LogUtils.instance.i('VideoItem', '正在下载');
      final result = await pending;
      if (result != null && result.isNotEmpty && File(result).existsSync()) {
        return _processDownloadedFile(result);
      }
      return result;
    }

    if ((attachment.url ?? '').isEmpty) {
      LogUtils.instance.w('VideoItem', '附件 URL 为空');
      return null;
    }

    if (!allowDownload) {
      _info('ensureLocalPath skip download');
      return null;
    }

    final params = _createDownloadParams();
    _emitProgress(0);
    LogUtils.instance.i('VideoItem', '开始下载，URL: ${attachment.url}');
    final future = NimCore.instance.storageService
        .downloadAttachment(params)
        .then((result) async {
      String? path = result.data;
      if (result.isSuccess) {
        LogUtils.instance.i('VideoItem', '下载成功. path: ${result.data}');
      } else {
        LogUtils.instance.e('VideoItem',
            '下载失败. code: ${result.code}, msg: ${result.errorDetails}');
        path ??= attachment.path;
      }
      if (path != null && path.isNotEmpty && File(path).existsSync()) {
        final processed = await _processDownloadedFile(path);
        LogUtils.instance.i('VideoItem', '下载后path: $processed');
        return processed;
      }
      final updatedPath = attachment.path;
      if (updatedPath != null &&
          updatedPath.isNotEmpty &&
          File(updatedPath).existsSync()) {
        final processed = await _processDownloadedFile(updatedPath);
        LogUtils.instance.i('VideoItem', '更新path: $processed');
        return processed;
      }
      return null;
    }).catchError((e, s) {
      LogUtils.instance.e('VideoItem', '下载失败', e, s);
      return null;
    });
    _downloadFuture = future;
    try {
      final resolved = await future;
      if (resolved?.isNotEmpty == true) {
        _emitProgress(1);
        _info('ensureLocalPath downloaded path:$resolved');
      }
      return resolved;
    } finally {
      if (identical(_downloadFuture, future)) {
        _downloadFuture = null;
      }
    }
  }

  void _handleVisibilityChanged(VisibilityInfo info) {
    if (!mounted) {
      return;
    }
    _endVisibilityGracePeriod();
    _lastVisibilityInfo = info;
    final visible = info.visibleFraction >= _kVisibilityPlaybackThreshold;
    if (!visible) {
      // Rebuilds may briefly report zero visibility even though the widget
      // never left the viewport. Double-check using the render tree before
      // we treat it as hidden.
      if (_estimateIsInViewport()) {
        if (!_isVisibleInViewport) {
          _isVisibleInViewport = true;
          _pausedByVisibilityLoss = false;
          _cancelVisibilityDebounce();
          _stopVisibilityRecoveryPolling();
          _updatePlaybackState();
        }
        return;
      }
    }
    if (visible == _isVisibleInViewport) {
      if (visible) {
        _cancelVisibilityDebounce();
        if (_pausedByVisibilityLoss || !_isInlinePlaying) {
          _pausedByVisibilityLoss = false;
          _stopVisibilityRecoveryPolling();
          _updatePlaybackState();
        }
      }
      return;
    }
    if (visible) {
      _cancelVisibilityDebounce();
      _pendingVisibilityLoss = false;
      _isVisibleInViewport = true;
      _pausedByVisibilityLoss = false;
      _stopVisibilityRecoveryPolling();
      _updatePlaybackState();
    } else {
      _pendingVisibilityLoss = true;
      _scheduleVisibilityPause();
    }
  }

  void _scheduleVisibilityPause() {
    _cancelVisibilityDebounce();
    _visibilityLossDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) {
        return;
      }
      if (!_pendingVisibilityLoss) {
        return;
      }
      final fraction = _lastVisibilityInfo?.visibleFraction ?? 0;
      if (fraction >= _kVisibilityPlaybackThreshold ||
          _estimateIsInViewport()) {
        _pendingVisibilityLoss = false;
        _isVisibleInViewport = true;
        _pausedByVisibilityLoss = false;
        _stopVisibilityRecoveryPolling();
        _updatePlaybackState();
        return;
      }
      _pendingVisibilityLoss = false;
      if (_isVisibleInViewport) {
        _isVisibleInViewport = false;
      }
      _pauseInlinePlayback(dueToVisibilityLoss: true);
    });
  }

  void _cancelVisibilityDebounce() {
    _visibilityLossDebounce?.cancel();
    _visibilityLossDebounce = null;
  }

  void _startVisibilityRecoveryPolling() {
    if (_visibilityRecoveryTimer?.isActive == true) {
      return;
    }
    _visibilityRecoveryTimer =
        Timer.periodic(const Duration(milliseconds: 200), (_) {
      if (!mounted) {
        _stopVisibilityRecoveryPolling();
        return;
      }
      if (!_pausedByVisibilityLoss) {
        _stopVisibilityRecoveryPolling();
        return;
      }
      if (_estimateIsInViewport()) {
        _stopVisibilityRecoveryPolling();
        _isVisibleInViewport = true;
        _pausedByVisibilityLoss = false;
        _updatePlaybackState();
      }
    });
  }

  void _stopVisibilityRecoveryPolling() {
    _visibilityRecoveryTimer?.cancel();
    _visibilityRecoveryTimer = null;
  }

  bool _estimateIsInViewport() {
    if (!mounted) {
      return false;
    }
    final renderObject = context.findRenderObject();
    if (renderObject is! RenderBox ||
        !renderObject.hasSize ||
        !renderObject.attached) {
      return false;
    }
    final RenderAbstractViewport? viewport =
        RenderAbstractViewport.of(renderObject);
    final ScrollableState? scrollableState = Scrollable.of(context);
    if (viewport != null && scrollableState != null) {
      final position = scrollableState.position;
      try {
        final offsetTop = viewport.getOffsetToReveal(renderObject, 0.0).offset;
        final offsetBottom =
            viewport.getOffsetToReveal(renderObject, 1.0).offset;
        final minVisible = position.pixels;
        final maxVisible = position.pixels + position.viewportDimension;
        return offsetBottom > minVisible && offsetTop < maxVisible;
      } catch (error, stack) {
        _log('estimate viewport failed: $error\n$stack');
      }
    }
    final translation = renderObject.getTransformTo(null).getTranslation();
    final rect = renderObject.paintBounds.shift(
      Offset(translation.x, translation.y),
    );
    final size = MediaQuery.maybeOf(context)?.size;
    if (size == null) {
      return true;
    }
    final screenRect = Offset.zero & size;
    return rect.overlaps(screenRect);
  }

  void _updatePlaybackState() {
    _info(
        'updatePlaybackState visible:${_shouldTreatAsVisible()} playing:${_isInlinePlaying} preview:${_inPreview} autoPlay:${_mediaSettings.autoPlayVideo}');
    if (_inPreview) {
      _pauseInlinePlayback();
      return;
    }
    if (!_mediaSettings.autoPlayVideo) {
      _pauseInlinePlayback();
      return;
    }
    if (!_shouldTreatAsVisible()) {
      _pauseInlinePlayback(dueToVisibilityLoss: true);
      return;
    }
    if (_isStartingPlayback) {
      return;
    }
    _startInlinePlayback();
  }

  bool _shouldTreatAsVisible() {
    if (!mounted) {
      return false;
    }
    if (_visibilityGraceActive) {
      return true;
    }
    if (_isVisibleInViewport) {
      return true;
    }
    if (_pendingVisibilityLoss) {
      return true;
    }
    if (_pausedByVisibilityLoss && _visibilityRecoveryTimer?.isActive == true) {
      // Already polling for recovery; treat as visible to keep playback state.
      return true;
    }
    return _estimateIsInViewport();
  }

  Future<void> _startInlinePlayback() async {
    if (_isStartingPlayback) {
      return;
    }
    if (_inPreview) {
      return;
    }
    _info('startInlinePlayback begin');
    _isStartingPlayback = true;
    try {
      if (!_mediaSettings.autoPlayVideo || !_shouldTreatAsVisible()) {
        _info('startInlinePlayback abort: not visible or autoplay off');
        return;
      }
      // Ensure we track visibility state correctly if we start playing
      if (!_isVisibleInViewport) {
        _isVisibleInViewport = true;
      }
      LogUtils.instance
          .i('VideoItem', '尝试自动播放. msgId: ${widget.message.messageClientId}');
      final allowAutoDownload =
          await MediaAutoDownloadPolicy.shouldAutoDownload(
        settings: _mediaSettings,
        attachment: attachment,
      );
      final path = await _ensureLocalPath(allowDownload: allowAutoDownload);
      if (!mounted || path == null || path.isEmpty) {
        _info('startInlinePlayback abort: path invalid');
        LogUtils.instance.w('VideoItem', '自动播放中止: path 无效');
        return;
      }
      if (!File(path).existsSync()) {
        _info('startInlinePlayback abort: file missing');
        LogUtils.instance.e('VideoItem', '自动播放中止: 文件未找到 $path');
        return;
      }
      await _initializeControllerIfNeeded(path);
      if (!mounted) {
        return;
      }
      final controller = _inlineController;
      final controllerValue =
          _tryGetControllerValue(controller, scene: 'startInlinePlayback');
      if (controller == null || controllerValue?.isInitialized != true) {
        LogUtils.instance.w('VideoItem', '自动播放中止: controller未初始化');
        return;
      }
      controller.setVolume(0);
      if (controllerValue?.isPlaying != true) {
        try {
          await controller.play();
          LogUtils.instance.i('VideoItem', '自动播放开始');
        } catch (error) {
          LogUtils.instance.e('VideoItem', '自动播放失败', error);
          _log('auto play failed: $error');
          return;
        }
      }
      _shouldBePlaying = true;
      _notifyKeepAlive();
      _pausedByVisibilityLoss = false;
      _stopVisibilityRecoveryPolling();
      if (!mounted) {
        return;
      }
      final currentPosition =
          _tryGetControllerValue(controller, scene: 'startInlinePlayback.pos')
                  ?.position ??
              _inlinePlaybackPosition;
      if (!_isInlinePlaying) {
        setState(() {
          _isInlinePlaying = true;
          _inlinePlaybackPosition = currentPosition;
        });
      } else {
        setState(() {
          _inlinePlaybackPosition = currentPosition;
        });
      }
      _emitProgress(1);
    } finally {
      _info('startInlinePlayback end');
      _isStartingPlayback = false;
    }
  }

  Future<void> _initializeControllerIfNeeded(String path) async {
    final currentValue = _tryGetControllerValue(
      _inlineController,
      scene: 'initializeControllerIfNeeded.current',
    );
    if (_inlineController != null &&
        _currentControllerSource == path &&
        currentValue?.isInitialized == true) {
      return;
    }
    if (_inlineController != null && _currentControllerSource == path) {
      final pending = _controllerInitializeFuture;
      if (pending != null) {
        await pending;
      }
      return;
    }
    _disposeInlineController();
    LogUtils.instance.i('VideoItem', '正在初始化controller，path: $path');
    _info('controller init start path:$path');
    final controller = VideoPlayerController.file(
      File(path),
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    _inlineController = controller;
    _currentControllerSource = path;
    _attachControllerListener(controller);
    final future = controller.initialize().then((_) {
      if (!mounted) {
        return;
      }
      final initializedValue = _tryGetControllerValue(
        controller,
        scene: 'initializeControllerIfNeeded.initialized',
      );
      if (initializedValue?.isInitialized != true) {
        return;
      }
      LogUtils.instance.i('VideoItem', 'controller初始化成功');
      _info('controller init success');
      controller.setLooping(true);
      controller.setVolume(0);
      setState(() {});
    }).catchError((error) {
      LogUtils.instance.e('VideoItem', 'controller初始化失败', error);
      _log('initialize inline video failed: $error');
      _info('controller init failed: $error');
    });
    _controllerInitializeFuture = future;
    try {
      await future;
    } finally {
      if (identical(_controllerInitializeFuture, future)) {
        _controllerInitializeFuture = null;
      }
    }
  }

  void _pauseInlinePlayback({bool dueToVisibilityLoss = false}) {
    final controller = _inlineController;
    final controllerValue =
        _tryGetControllerValue(controller, scene: 'pauseInlinePlayback');
    if (controller != null && controllerValue?.isPlaying == true) {
      controller.pause();
    }
    if (mounted && _isInlinePlaying) {
      setState(() {
        _isInlinePlaying = false;
      });
    }
    _pausedByVisibilityLoss = dueToVisibilityLoss;
    if (!dueToVisibilityLoss) {
      _shouldBePlaying = false;
    }
    if (!dueToVisibilityLoss) {
      _endVisibilityGracePeriod();
    }
    _notifyKeepAlive();
    _isRecoveringPlayback = false;
    if (dueToVisibilityLoss) {
      _startVisibilityRecoveryPolling();
    } else {
      _stopVisibilityRecoveryPolling();
    }
  }

  void _disposeInlineController({bool cacheForReuse = false}) {
    final controller = _inlineController;
    if (controller == null) {
      return;
    }
    if (_controllerListener != null && _listenerAttachedController != null) {
      try {
        _listenerAttachedController!.removeListener(_controllerListener!);
      } catch (error) {
        _log('remove listener failed while disposing: $error');
      }
    }
    final controllerValue =
        _tryGetControllerValue(controller, scene: 'disposeInlineController');
    final shouldCache = cacheForReuse &&
        widget.reuseInlineSession &&
        controllerValue?.isInitialized == true &&
        (_shouldBePlaying || _isInlinePlaying);
    if (shouldCache) {
      _log('cache inline session: $_messageCacheKey');
      final session = _InlineVideoSession(
        controller: controller,
        sourcePath: _currentControllerSource,
        position: controllerValue?.position ?? _inlinePlaybackPosition,
        inlinePlaying: _isInlinePlaying,
        shouldBePlaying: _shouldBePlaying,
        pausedByVisibilityLoss: _pausedByVisibilityLoss,
      );
      _InlineVideoSessionCache.store(_messageCacheKey, session);
    } else {
      _disposeControllerSafely(controller);
    }
    _inlineController = null;
    _controllerInitializeFuture = null;
    _currentControllerSource = null;
    _controllerListener = null;
    _listenerAttachedController = null;
  }

  Widget _buildInlineVideo() {
    final controller = _inlineController;
    final controllerValue =
        _tryGetControllerValue(controller, scene: 'buildInlineVideo');
    if (controller == null || controllerValue?.isInitialized != true) {
      return const SizedBox.shrink();
    }
    final videoSize = controllerValue?.size ?? Size.zero;
    if (videoSize.isEmpty) {
      return VideoPlayer(controller);
    }
    return FittedBox(
      fit: BoxFit.cover,
      child: SizedBox(
        width: videoSize.width,
        height: videoSize.height,
        child: VideoPlayer(controller),
      ),
    );
  }

  void _resetForNewMessage() {
    _pauseInlinePlayback();
    _notifyKeepAlive();
    _localPath = null;
    _downloadFuture = null;
    _currentControllerSource = null;
    _isInlinePlaying = false;
    _isVisibleInViewport = false;
    _autoDownloadTriggered = false;
    _emitProgress(1);
    _disposeInlineController(cacheForReuse: widget.reuseInlineSession);
    _inlinePlaybackPosition = Duration.zero;
    _cancelVisibilityDebounce();
    _stopVisibilityRecoveryPolling();
    _pendingVisibilityLoss = false;
    _lastVisibilityInfo = null;
    _endVisibilityGracePeriod();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _maybeAutoDownload();
      _updatePlaybackState();
    });
  }

  String _messageCacheKeyForMessage(NIMMessage message) {
    return message.messageClientId ??
        message.messageServerId ??
        message.hashCode.toString();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final controller = _inlineController;
    final controllerValue =
        _tryGetControllerValue(controller, scene: 'build.showInlineVideo');
    final bool controllerInitialized = controllerValue?.isInitialized == true;
    final bool showInlineVideo = controllerInitialized && _isInlinePlaying;
    final size = _getVideoSize(context);
    const borderRadius = BorderRadius.all(Radius.circular(12));
    final placeholder = SizedBox(
      width: size.width,
      height: size.height,
    );

    return FrameSeparateWidget.builder(
      id: widget.message.messageClientId,
      placeHolder: placeholder,
      builder: (context) {
        _scheduleResumeCheck();
        final keyValue = widget.message.messageClientId ??
            widget.message.messageServerId ??
            widget.message.hashCode.toString();
        return VisibilityDetector(
          key: ValueKey('video-$keyValue'),
          onVisibilityChanged: _handleVisibilityChanged,
          child: SizedBox(
            width: size.width,
            height: size.height,
            child: Stack(
              children: [
                ChatThumbView(
                  message: widget.message,
                  radius: borderRadius,
                  thumbFromRemote: true,
                  size: size,
                  onTap: _videoOnTap,
                ),
                if (showInlineVideo)
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: borderRadius,
                      child: IgnorePointer(
                        child: _buildInlineVideo(),
                      ),
                    ),
                  ),
                if (showInlineVideo)
                  Positioned(
                    left: 6,
                    top: 6,
                    child: _buildInlinePlaybackBadge(),
                  ),
                Positioned.fill(
                  child: Visibility(
                    visible: !showInlineVideo,
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onTap: _videoOnTap,
                      child: Center(
                        child: _buildLoading(),
                      ),
                    ),
                  ),
                ),
                if (!showInlineVideo && attachment.duration != null)
                  Positioned(
                    right: 6,
                    bottom: 6,
                    child: Container(
                      decoration: const BoxDecoration(
                        borderRadius: BorderRadius.all(Radius.circular(4)),
                        color: Color(0x99000000),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            vertical: 1, horizontal: 2),
                        child: Text(
                          _videoDuration(),
                          style: const TextStyle(
                              color: Colors.white, fontSize: 10),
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
  }

  void _scheduleResumeCheck() {
    if (_resumeCheckScheduled) {
      return;
    }
    _resumeCheckScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _resumeCheckScheduled = false;
      if (!mounted) return;
      if (_inPreview) return;
      if (!_mediaSettings.autoPlayVideo) return;
      if (_isInlinePlaying) return;
      _isVisibleInViewport = true;
      _pendingVisibilityLoss = false;
      _pausedByVisibilityLoss = false;
      _beginVisibilityGracePeriod();
      if (_inlineController != null && _shouldBePlaying) {
        _ensureControllerPlaying();
      } else {
        _updatePlaybackState();
      }
    });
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

  Future<void> _pushDesktopOverlay(Widget child) {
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

  void _attachControllerListener(VideoPlayerController controller) {
    if (_controllerListener != null && _listenerAttachedController != null) {
      try {
        _listenerAttachedController!.removeListener(_controllerListener!);
      } catch (error) {
        _log('remove previous listener failed: $error');
      }
    }
    _controllerListener = () {
      if (!mounted) {
        return;
      }
      if (!_isInlinePlaying) {
        return;
      }
      final controllerValue =
          _tryGetControllerValue(controller, scene: 'controllerListener');
      if (controllerValue == null) {
        return;
      }
      final current = controllerValue.position;
      if ((current - _inlinePlaybackPosition).abs().inMilliseconds >= 500) {
        setState(() {
          _inlinePlaybackPosition = current;
        });
      }
      _ensureControllerPlaying();
    };
    _listenerAttachedController = controller;
    controller.addListener(_controllerListener!);
  }

  void _ensureControllerPlaying() {
    final controller = _inlineController;
    if (!_shouldBePlaying || controller == null) {
      return;
    }
    final controllerValue =
        _tryGetControllerValue(controller, scene: 'ensureControllerPlaying');
    if (controllerValue?.isInitialized != true) {
      return;
    }
    if (controllerValue?.isPlaying == true) {
      return;
    }
    if (!_shouldTreatAsVisible()) {
      return;
    }
    if (_isRecoveringPlayback) {
      return;
    }
    _isRecoveringPlayback = true;
    controller.play().catchError((error) {
      _log('recover inline playback failed: $error');
    }).whenComplete(() {
      _isRecoveringPlayback = false;
    });
  }

  Widget _buildInlinePlaybackBadge() {
    final controller = _inlineController;
    final controllerValue =
        _tryGetControllerValue(controller, scene: 'buildInlinePlaybackBadge');
    Duration totalDuration = controllerValue?.duration ?? Duration.zero;
    if (totalDuration == Duration.zero && attachment.duration != null) {
      totalDuration = Duration(milliseconds: attachment.duration!);
    }
    Duration remaining = totalDuration - _inlinePlaybackPosition;
    if (remaining.isNegative) {
      remaining = Duration.zero;
    }
    final label = remaining.inSeconds.formatTimeMMSS();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0x99000000),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 4),
          const Icon(
            Icons.volume_off,
            size: 14,
            color: Colors.white,
          ),
        ],
      ),
    );
  }

  @override
  bool get wantKeepAlive => true;
}
