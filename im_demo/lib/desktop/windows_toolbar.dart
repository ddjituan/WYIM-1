import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

class WindowsToolbar extends StatelessWidget {
  const WindowsToolbar({
    Key? key,
    this.title,
    this.backgroundColor,
    this.iconColor,
    this.hideOnClose = true,
    this.onClose,
  }) : super(key: key);

  final String? title;
  final Color? backgroundColor;
  final Color? iconColor;
  final bool hideOnClose;
  final VoidCallback? onClose;

  bool get _isWindows => !kIsWeb && Platform.isWindows;

  Future<void> _toggleMaximize() async {
    if (await windowManager.isMaximized()) {
      await windowManager.unmaximize();
    } else {
      await windowManager.maximize();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isWindows) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final Color resolvedBackground =
        backgroundColor ?? theme.colorScheme.surface;
    final Color resolvedIconColor =
        iconColor ?? theme.colorScheme.onSurface.withValues(alpha: 0.8);
    final TextStyle resolvedTextStyle = theme.textTheme.titleSmall ??
        const TextStyle(fontSize: 14, fontWeight: FontWeight.w500);

    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: resolvedBackground,
        border: Border(bottom: BorderSide(color: Color(0xFFE4E6EB), width: 1)),
        boxShadow: [
          BoxShadow(
            blurRadius: 12,
            color: Colors.black.withValues(alpha: 0.04),
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          const SizedBox(width: 140),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onPanStart: (_) {
                unawaited(windowManager.startDragging());
              },
              onDoubleTap: () {
                unawaited(_toggleMaximize());
              },
              child: Align(
                alignment: Alignment.center,
                child: Text(
                  title ?? '',
                  style: resolvedTextStyle.copyWith(color: resolvedIconColor),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
          SizedBox(
            width: 140,
            child: Row(
              children: [
                _WindowControlButton(
                  icon: Icons.remove,
                  iconColor: resolvedIconColor,
                  hoverIconColor: resolvedIconColor,
                  normalBackground: Colors.transparent,
                  hoverBackground: resolvedBackground.withValues(alpha: 0.9),
                  pressedBackground: resolvedBackground.withValues(alpha: 0.8),
                  onPressed: () {
                    unawaited(windowManager.minimize());
                  },
                ),
                _WindowControlButton(
                  icon: Icons.crop_square,
                  iconColor: resolvedIconColor,
                  hoverIconColor: resolvedIconColor,
                  normalBackground: Colors.transparent,
                  hoverBackground: resolvedBackground.withValues(alpha: 0.9),
                  pressedBackground: resolvedBackground.withValues(alpha: 0.8),
                  onPressed: () {
                    unawaited(_toggleMaximize());
                  },
                ),
                _WindowControlButton(
                  icon: Icons.close,
                  iconColor: resolvedIconColor,
                  hoverIconColor: Colors.white,
                  normalBackground: Colors.transparent,
                  hoverBackground: const Color(0xFFE81123),
                  pressedBackground: const Color(0xFFC80A1D),
                  onPressed: () {
                    unawaited(windowManager.hide());
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WindowControlButton extends StatefulWidget {
  const _WindowControlButton({
    required this.icon,
    required this.iconColor,
    required this.hoverIconColor,
    required this.normalBackground,
    required this.hoverBackground,
    required this.pressedBackground,
    required this.onPressed,
  });

  final IconData icon;
  final Color iconColor;
  final Color hoverIconColor;
  final Color normalBackground;
  final Color hoverBackground;
  final Color pressedBackground;
  final VoidCallback onPressed;

  @override
  State<_WindowControlButton> createState() => _WindowControlButtonState();
}

class _WindowControlButtonState extends State<_WindowControlButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final bg = _pressed
        ? widget.pressedBackground
        : (_hovered ? widget.hoverBackground : widget.normalBackground);
    final fg = _hovered ? widget.hoverIconColor : widget.iconColor;

    return MouseRegion(
      onEnter: (_) {
        setState(() {
          _hovered = true;
        });
      },
      onExit: (_) {
        setState(() {
          _hovered = false;
          _pressed = false;
        });
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) {
          setState(() {
            _pressed = true;
          });
        },
        onTapCancel: () {
          setState(() {
            _pressed = false;
          });
        },
        onTapUp: (_) {
          setState(() {
            _pressed = false;
          });
          widget.onPressed();
        },
        child: Container(
          width: 46,
          height: 40,
          color: bg,
          alignment: Alignment.center,
          child: Icon(widget.icon, size: 18, color: fg),
        ),
      ),
    );
  }
}
