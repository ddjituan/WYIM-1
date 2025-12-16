import 'dart:io';

import 'package:bitsdojo_window/bitsdojo_window.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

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

    final buttonColors = WindowButtonColors(
      iconNormal: resolvedIconColor,
      iconMouseOver: resolvedIconColor,
      iconMouseDown: resolvedIconColor,
      mouseOver: resolvedBackground.withValues(alpha: 0.9),
      mouseDown: resolvedBackground.withValues(alpha: 0.8),
    );

    final closeButtonColors = WindowButtonColors(
      iconNormal: resolvedIconColor,
      iconMouseOver: Colors.white,
      iconMouseDown: Colors.white,
      mouseOver: const Color(0xFFE81123),
      mouseDown: const Color(0xFFC80A1D),
    );

    return WindowTitleBarBox(
      child: Container(
        height: 40,
        decoration: BoxDecoration(
          color: resolvedBackground,
          border:
              Border(bottom: BorderSide(color: Color(0xFFE4E6EB), width: 1)),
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
              child: MoveWindow(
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
            Container(
              width: 140,
              child: Row(
                children: [
                  MinimizeWindowButton(colors: buttonColors),
                  MaximizeWindowButton(colors: buttonColors),
                  CloseWindowButton(
                    colors: closeButtonColors,
                    onPressed: () {
                      appWindow.hide();
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
