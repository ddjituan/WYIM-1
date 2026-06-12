import 'package:flutter/material.dart';
import 'package:netease_common_ui/utils/color_utils.dart';

class MemberLevel {
  static const int normal = 10000000000;
  static const int intermediate = 10000000001;
  static const int advanced = 10000000002;
  static const int core = 10000000003;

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
      case normal:
      case intermediate:
      case advanced:
      case core:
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
    this.style,
    this.maxLines = 1,
    this.overflow = TextOverflow.ellipsis,
    this.forceRedColor = false,
  });

  final String name;
  final dynamic level;
  final TextStyle? style;
  final int maxLines;
  final TextOverflow overflow;
  final bool forceRedColor;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: 13,
      color: CommonColors.color_333333,
      fontWeight: FontWeight.bold,
    );
    if (forceRedColor) {
      return Text(
        name,
        overflow: overflow,
        maxLines: maxLines,
        style: style.copyWith(color: const Color(0xFFFF4D4F)),
      );
    }
    final resolvedLevel = MemberLevel.parse(level);
    if (resolvedLevel == MemberLevel.core) {
      return _DesktopRainbowText(name, style: style);
    }
    if (resolvedLevel == MemberLevel.advanced) {
      return _DesktopStaticRainbowText(name, style: style);
    }
    if (resolvedLevel == MemberLevel.intermediate) {
      return Text(
        name,
        overflow: TextOverflow.ellipsis,
        maxLines: 1,
        style: style.copyWith(color: const Color(0xFFFF4D4F)),
      );
    }
    return Text(
      name,
      overflow: TextOverflow.ellipsis,
      maxLines: 1,
      style: style,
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
