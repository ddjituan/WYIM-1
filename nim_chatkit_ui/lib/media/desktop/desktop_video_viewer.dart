// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:async';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';
import 'package:netease_callkit/netease_callkit.dart';
import 'package:netease_common_ui/extension.dart';
import 'package:nim_chatkit/services/message/chat_message.dart';
import 'package:nim_chatkit_ui/media/media_bottom_actions.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/pop_menu/chat_kit_message_pop_menu.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/pop_menu/chat_kit_pop_actions.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:video_player/video_player.dart';

import '../../chat_kit_client.dart';
import '../../helper/media_attachment_actions.dart';
import '../../services/media_settings_service.dart';

class DesktopVideoViewer extends StatefulWidget {
  const DesktopVideoViewer({Key? key, required this.message}) : super(key: key);

  final NIMMessage message;

  @override
  State<StatefulWidget> createState() => _DesktopVideoViewerState();
}

class _DesktopVideoViewerState extends State<DesktopVideoViewer>
    with WidgetsBindingObserver {
  late VideoPlayerController _controller;
  bool _progressShow = true;
  Timer? _timer;
  bool _isPlaying = true;
  StreamSubscription? _phoneStateSub;

  late NIMMessageVideoAttachment attachment;
  late MediaSettings _mediaSettings;
  late final VoidCallback _settingsListener;
  late NECallEngineDelegate _callDelegate;
  final FocusNode _keyboardFocusNode = FocusNode();
  final GlobalKey _videoKey = GlobalKey();
  final GlobalKey _overlayKey = GlobalKey();
  final GlobalKey _controlBarKey = GlobalKey();
  late final ChatUIConfig _contextMenuConfig;
  late final PopMenuAction _contextMenuActions;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    attachment = widget.message.attachment as NIMMessageVideoAttachment;
    _mediaSettings = MediaSettingsService.instance.settings;
    _isPlaying = _mediaSettings.autoPlayVideo;
    _settingsListener = () {
      final updated = MediaSettingsService.instance.settings;
      if (!mounted || updated == _mediaSettings) {
        return;
      }
      _mediaSettings = updated;
      if (!_mediaSettings.autoPlayVideo && _controller.value.isPlaying) {
        _isPlaying = false;
        _controller.pause();
        setState(() {});
      } else if (_mediaSettings.autoPlayVideo &&
          !_controller.value.isPlaying &&
          _controller.value.isInitialized) {
        _isPlaying = true;
        _controller.play();
        _playProgressAutoHide();
        setState(() {});
      }
    };
    MediaSettingsService.instance.addListener(_settingsListener);
    if (Platform.isAndroid) {
      _controller = VideoPlayerController.file(
        File(attachment.path!),
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: false),
        viewType: VideoViewType.platformView,
      );
    } else {
      _controller = VideoPlayerController.file(
        File(attachment.path!),
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: false),
      );
    }

    _controller.addListener(() {
      if (!_controller.value.isPlaying &&
          _controller.value.position == _controller.value.duration) {
        _controller.seekTo(Duration.zero);
        _isPlaying = false;
      }
      if (mounted) {
        setState(() {});
      }
    });
    _controller.setLooping(false);
    _controller.initialize().then((_) {
      if (!mounted) {
        return;
      }
      setState(() {});
      if (_mediaSettings.autoPlayVideo) {
        _isPlaying = true;
        _controller.play();
        _playProgressAutoHide();
      } else {
        _isPlaying = false;
      }
    });
    if (!_mediaSettings.autoPlayVideo) {
      _isPlaying = false;
    }
    _callDelegate = NECallEngineDelegate(onReceiveInvited: (info) {
      if (_isPlaying) {
        _isPlaying = false;
        _controller.pause();
        if (mounted) {
          setState(() {});
        }
      }
    });
    NECallEngine.instance.addCallDelegate(_callDelegate);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _keyboardFocusNode.requestFocus();
      }
    });
    _contextMenuConfig = _buildContextMenuConfig();
    _contextMenuActions = _buildContextMenuActions();
  }

  void _handleKey(RawKeyEvent event) {
    if (event is! RawKeyDownEvent) {
      return;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      Navigator.of(context).maybePop();
      return;
    }
    if (event.logicalKey == LogicalKeyboardKey.space) {
      _togglePlay();
    }
  }

  void _togglePlay() {
    if (_controller.value.isInitialized) {
      if (_isPlaying) {
        _isPlaying = false;
        _controller.pause();
      } else {
        _isPlaying = true;
        _controller.play();
        _playProgressAutoHide();
      }
      setState(() {});
    }
  }

  void _playProgressAutoHide() {
    _timer?.cancel();
    if (_progressShow) {
      _timer = Timer(const Duration(seconds: 3), () {
        if (_progressShow && mounted) {
          setState(() {
            _progressShow = false;
          });
        }
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if ((state == AppLifecycleState.paused ||
            state == AppLifecycleState.inactive) &&
        _isPlaying) {
      _isPlaying = false;
      _controller.pause();
      if (mounted) {
        setState(() {});
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    _timer?.cancel();
    _phoneStateSub?.cancel();
    _phoneStateSub = null;
    NECallEngine.instance.removeCallDelegate(_callDelegate);
    MediaSettingsService.instance.removeListener(_settingsListener);
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              Center(
                child: Hero(
                  tag:
                      '${widget.message.messageServerId}${widget.message.messageClientId}',
                  child: _controller.value.isInitialized
                      ? GestureDetector(
                          onTap: () {
                            setState(() {
                              _progressShow = !_progressShow;
                              if (_progressShow) {
                                _playProgressAutoHide();
                              } else {
                                _timer?.cancel();
                              }
                            });
                          },
                          child: Container(
                            key: _videoKey,
                            child: AspectRatio(
                              aspectRatio: _controller.value.aspectRatio,
                              child: VideoPlayer(_controller),
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
              Visibility(
                visible: !_isPlaying,
                child: GestureDetector(
                  onTap: _togglePlay,
                  child: Center(
                    child: SvgPicture.asset(
                      'images/ic_video_player.svg',
                      package: kPackage,
                      height: 80,
                      width: 80,
                    ),
                  ),
                ),
              ),
              if (_controller.value.isInitialized)
                Positioned(
                  top: 28,
                  right: 28,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.45),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      '${_controller.value.position.inSeconds.formatTimeMMSS()}/${_controller.value.duration.inSeconds.formatTimeMMSS()}',
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ),
              Positioned(
                left: 20,
                right: 20,
                bottom: 75,
                child: Visibility(
                  visible: _progressShow && _controller.value.isInitialized,
                  child: Container(
                    key: _controlBarKey,
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: _togglePlay,
                          child: SvgPicture.asset(
                            _isPlaying
                                ? 'images/ic_video_pause.svg'
                                : 'images/ic_video_resume.svg',
                            package: kPackage,
                            height: 26,
                            width: 26,
                          ),
                        ),
                        const SizedBox(width: 20),
                        Text(
                          _controller.value.position.inSeconds.formatTimeMMSS(),
                          style: const TextStyle(
                              color: Colors.white, fontSize: 12),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SizedBox(
                            height: 2,
                            child: VideoProgressIndicator(
                              _controller,
                              colors: const VideoProgressColors(
                                playedColor: Colors.white,
                                backgroundColor: Color(0x4d000000),
                              ),
                              padding: EdgeInsets.zero,
                              allowScrubbing: false,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          _controller.value.duration.inSeconds.formatTimeMMSS(),
                          style: const TextStyle(
                              color: Colors.white, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              MediaBottomActionOverlay(
                widget.message,
                key: _overlayKey,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _handlePointerDown(PointerDownEvent event) {
    if (event.kind == PointerDeviceKind.mouse &&
        (event.buttons & kSecondaryMouseButton) != 0) {
      _handleSecondaryTap(event.position);
    }
  }

  void _handleBackgroundTap(Offset globalPosition) {
    if (_containsKey(_overlayKey, globalPosition) ||
        _containsKey(_controlBarKey, globalPosition)) {
      return;
    }
    final Rect? videoRect = _globalRectForKey(_videoKey);
    if (videoRect != null && videoRect.contains(globalPosition)) {
      return;
    }
    Navigator.of(context).maybePop();
  }

  void _handleSecondaryTap(Offset globalPosition) {
    // if (_containsKey(_overlayKey, globalPosition) ||
    //     _containsKey(_controlBarKey, globalPosition)) {
    //   return;
    // }
    final Rect? videoRect = _globalRectForKey(_videoKey);
    if (videoRect == null || !videoRect.contains(globalPosition)) {
      return;
    }
    _showContextMenu(globalPosition);
  }

  bool _containsKey(GlobalKey key, Offset globalPosition) {
    final rect = _globalRectForKey(key);
    if (rect == null) {
      return false;
    }
    return rect.contains(globalPosition);
  }

  Rect? _globalRectForKey(GlobalKey key) {
    final context = key.currentContext;
    if (context == null) {
      return null;
    }
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) {
      return null;
    }
    final offset = renderBox.localToGlobal(Offset.zero);
    return offset & renderBox.size;
  }

  void _showContextMenu(Offset globalPosition) {
    final controller = ChatKitMessagePopMenu(
      ChatMessage(widget.message),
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
  }

  ChatUIConfig _buildContextMenuConfig() {
    return ChatUIConfig(
      popMenuConfig: PopMenuConfig(
        enableSave: true,
        enableCopy: false,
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
    return PopMenuAction(
      onMessageSave: (chatMessage) {
        unawaited(MediaAttachmentActions.saveVideo(chatMessage.nimMessage));
        return true;
      },
    );
  }
}
