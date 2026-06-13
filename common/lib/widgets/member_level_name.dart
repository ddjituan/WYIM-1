import 'dart:io';

import 'package:flutter/material.dart';
import 'package:netease_common_ui/utils/color_utils.dart';

class MemberLevel {
  static const int l0 = 10000000000;
  static const int l1 = 10000000001;
  static const int l2 = 10000000002;
  static const int l3 = 10000000003;

  static const String l0Label = '普通星';
  static const String l1Label = '中级星';
  static const String l2Label = '高级星';
  static const String l3Label = '核心星';

  static String label(int level) {
    switch (level) {
      case l1:
        return l1Label;
      case l2:
        return l2Label;
      case l3:
        return l3Label;
      case l0:
      default:
        return l0Label;
    }
  }

  static int? parse(dynamic rawLevel) {
    int? level;
    if (rawLevel is int) {
      level = rawLevel;
    } else if (rawLevel is num) {
      level = rawLevel.toInt();
    } else if (rawLevel is String) {
      level = int.tryParse(rawLevel.trim());
    }
    if (level == null) {
      return null;
    }
    switch (level) {
      case l0:
      case l1:
      case l2:
      case l3:
        return level;
      default:
        return null;
    }
  }
}

class MemberLevelName extends StatelessWidget {
  const MemberLevelName({
    super.key,
    required this.name,
    this.level,
    this.showLevelLabel = true,
    this.style,
    this.maxLines = 1,
    this.overflow = TextOverflow.ellipsis,
    this.forceRedColor = false,
    this.selectable = false,
  });

  final String name;
  final dynamic level;
  final bool showLevelLabel;
  final TextStyle? style;
  final int maxLines;
  final TextOverflow overflow;
  final bool forceRedColor;
  final bool selectable;

  Widget _wrapSelection(Widget child) {
    if (!selectable) {
      return child;
    }
    if (!Platform.isWindows && !Platform.isMacOS) {
      return child;
    }
    return SelectionArea(child: child);
  }

  @override
  Widget build(BuildContext context) {
    final style =
        this.style ??
        TextStyle(
          fontSize: 13,
          color: CommonColors.color_333333,
          fontWeight: FontWeight.bold,
        );
    final resolvedLevel = MemberLevel.parse(level);
    final bool shouldPrefixUserLevel = showLevelLabel && resolvedLevel != null;
    final displayName = shouldPrefixUserLevel
        ? '${MemberLevel.label(resolvedLevel)}·$name'
        : name;

    if (forceRedColor) {
      return _wrapSelection(
        Text(
          displayName,
          overflow: overflow,
          maxLines: maxLines,
          style: style.copyWith(color: const Color(0xFFFF4D4F)),
        ),
      );
    }
    if (resolvedLevel == MemberLevel.l3) {
      return _wrapSelection(_DesktopRainbowText(displayName, style: style));
    }
    if (resolvedLevel == MemberLevel.l2) {
      return _wrapSelection(_DesktopRainbowText(displayName, style: style));
    }
    if (resolvedLevel == MemberLevel.l2) {
      return _DesktopStaticRainbowText(displayName, style: style);
    }
    if (resolvedLevel == MemberLevel.l1) {
      return _wrapSelection(
        Text(
          displayName,
          overflow: overflow,
          maxLines: maxLines,
          style: style.copyWith(color: const Color(0xFFFF4D4F)),
        ),
      );
    }
    return _wrapSelection(
      Text(displayName, overflow: overflow, maxLines: maxLines, style: style),
    );
  }
}

class _DesktopRainbowText extends StatefulWidget {
  const _DesktopRainbowText(this.text, {required this.style});

  final String text;
  final TextStyle style;

  @override
  State<_DesktopRainbowText> createState() => _DesktopRainbowTextState();
}

class _DesktopRainbowTextState extends State<_DesktopRainbowText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        return ShaderMask(
          shaderCallback: (Rect bounds) {
            return LinearGradient(
              begin: Alignment(-1.0 + 2.0 * t, 0.0),
              end: Alignment(1.0 + 2.0 * t, 0.0),
              colors: const <Color>[
                Colors.red,
                Colors.orange,
                Colors.yellow,
                Colors.green,
                Colors.blue,
                Colors.indigo,
                Colors.purple,
              ],
              tileMode: TileMode.mirror,
            ).createShader(Offset.zero & bounds.size);
          },
          blendMode: BlendMode.srcIn,
          child: Text(
            widget.text,
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            style: widget.style.copyWith(color: Colors.white),
          ),
        );
      },
    );
  }
}

class _DesktopStaticRainbowText extends StatelessWidget {
  const _DesktopStaticRainbowText(this.text, {required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) {
        final width = bounds.width <= 0 ? 1.0 : bounds.width;
        return const LinearGradient(
          colors: [
            Color(0xFFFF6A00),
            Color(0xFFFFD500),
            Color(0xFF32D74B),
            Color(0xFF0A84FF),
            Color(0xFFBF5AF2),
          ],
          stops: [0.0, 0.25, 0.5, 0.75, 1.0],
        ).createShader(Rect.fromLTWH(0, 0, width, bounds.height));
      },
      child: Text(
        text,
        overflow: TextOverflow.ellipsis,
        maxLines: 1,
        style: style,
      ),
    );
  }
}
