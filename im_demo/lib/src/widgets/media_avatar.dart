import 'dart:io';

import 'package:flutter/material.dart';
import 'package:common/avatar.dart';
import 'package:video_player/video_player.dart';

class MediaAvatar extends StatefulWidget {
  const MediaAvatar({
    Key? key,
    this.avatar,
    this.name,
    this.fontSize,
    this.nameColor = Colors.white,
    this.bgCode,
    this.width = 40,
    this.height = 40,
    this.fit = BoxFit.cover,
    this.radius,
  }) : super(key: key);

  final String? avatar;
  final String? name;
  final double? fontSize;
  final Color? nameColor;
  final int? bgCode;
  final double width;
  final double height;
  final BoxFit fit;
  final double? radius;

  @override
  State<MediaAvatar> createState() => _MediaAvatarState();
}

class _MediaAvatarState extends State<MediaAvatar> {
  static const _videoExtensions = [
    '.mp4',
    '.mov',
    '.m4v',
    '.avi',
    '.mkv',
    '.webm'
  ];

  VideoPlayerController? _controller;
  bool _initializing = false;
  bool _initializationFailed = false;

  @override
  void initState() {
    super.initState();
    _setupVideoController();
  }

  @override
  void didUpdateWidget(covariant MediaAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.avatar != widget.avatar) {
      _setupVideoController();
    } else if (_isVideo(widget.avatar) != _isVideo(oldWidget.avatar)) {
      _setupVideoController();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  bool _isCircle() {
    final radius = widget.radius;
    if (radius == null) {
      return true;
    }
    return radius * 2 >= widget.width || radius * 2 >= widget.height;
  }

  bool _isVideo(String? value) {
    if (value == null || value.isEmpty) {
      return false;
    }
    final lower = value.toLowerCase();
    final withoutQuery = lower.split('?').first;
    return _videoExtensions.any((ext) => withoutQuery.endsWith(ext));
  }

  void _setupVideoController() {
    if (!_isVideo(widget.avatar)) {
      _disposeController();
      return;
    }

    final avatar = widget.avatar;
    if (avatar == null || avatar.isEmpty) {
      _disposeController();
      return;
    }

    _disposeController();
    setState(() {
      _initializing = true;
      _initializationFailed = false;
    });

    try {
      final controller = avatar.startsWith('http')
          ? VideoPlayerController.networkUrl(Uri.parse(avatar))
          : VideoPlayerController.file(File(avatar));
      _controller = controller;
      controller
        ..setLooping(true)
        ..setVolume(0);
      controller.initialize().then((_) {
        if (!mounted) {
          return;
        }
        setState(() {
          _initializing = false;
        });
        controller.play();
      }).catchError((_) {
        if (!mounted) {
          return;
        }
        setState(() {
          _initializing = false;
          _initializationFailed = true;
        });
      });
    } catch (_) {
      setState(() {
        _initializing = false;
        _initializationFailed = true;
      });
    }
  }

  void _disposeController() {
    _controller?.dispose();
    _controller = null;
    _initializing = false;
    _initializationFailed = false;
  }

  Widget _buildVideoAvatar() {
    final controller = _controller;
    Widget child;
    if (_initializationFailed) {
      child = Container(
        color: Colors.black54,
        alignment: Alignment.center,
        child: const Icon(Icons.videocam_off, color: Colors.white70, size: 20),
      );
    } else if (controller == null ||
        !controller.value.isInitialized ||
        _initializing) {
      child = Container(
        color: Colors.black12,
        alignment: Alignment.center,
        child: const SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    } else {
      child = FittedBox(
        fit: widget.fit,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(
          width: controller.value.size.width,
          height: controller.value.size.height,
          child: VideoPlayer(controller),
        ),
      );
    }

    final content = SizedBox(
      width: widget.width,
      height: widget.height,
      child: Stack(
        children: [
          Positioned.fill(child: child),
          if (!_initializationFailed &&
              controller != null &&
              controller.value.isInitialized)
            Positioned.fill(
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Color.fromRGBO(0, 0, 0, 0.3),
                      Color.fromRGBO(0, 0, 0, 0.0),
                    ],
                  ),
                ),
              ),
            ),
          if (!_initializationFailed &&
              controller != null &&
              controller.value.isInitialized)
            const Align(
              alignment: Alignment.bottomRight,
              child: Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.play_circle_fill,
                    size: 16, color: Colors.white70),
              ),
            ),
        ],
      ),
    );

    if (_isCircle()) {
      return ClipOval(child: content);
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.radius ?? 0),
      child: content,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_isVideo(widget.avatar)) {
      return CustomAvatar(
        avatar: widget.avatar,
        name: widget.name,
        fontSize: widget.fontSize,
        nameColor: widget.nameColor,
        bgCode: widget.bgCode,
        width: widget.width,
        height: widget.height,
        fit: widget.fit,
        radius: widget.radius,
      );
    }

    return _buildVideoAvatar();
  }
}
