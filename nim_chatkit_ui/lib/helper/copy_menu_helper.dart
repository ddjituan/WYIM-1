import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';

class CopyMenuHelper {
  static Future<void> showCopyMenu(
    BuildContext context, {
    required Offset position,
    required String name,
    String? id,
    bool canCopyId = false,
  }) async {
    final overlayState = Overlay.of(context);
    if (overlayState == null) {
      return;
    }
    final overlay = overlayState.context.findRenderObject() as RenderBox;
    final items = <PopupMenuEntry<String>>[
      const PopupMenuItem<String>(
        value: 'name',
        child: Text('复制昵称'),
      ),
    ];

    if (canCopyId && id != null && id.isNotEmpty) {
      items.add(
        const PopupMenuItem<String>(
          value: 'id',
          child: Text('复制ID'),
        ),
      );
    }

    final selected = await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromLTWH(position.dx, position.dy, 0, 0),
        Offset.zero & overlay.size,
      ),
      items: items,
    );

    if (selected == null) {
      return;
    }

    if (selected == 'name') {
      await Clipboard.setData(ClipboardData(text: name));
      Fluttertoast.showToast(msg: '已复制昵称');
      return;
    }

    if (selected == 'id' && canCopyId && id != null && id.isNotEmpty) {
      await Clipboard.setData(ClipboardData(text: id));
      Fluttertoast.showToast(msg: '已复制ID');
    }
  }

  static Widget wrapWithCopyMenu({
    required Widget child,
    required String name,
    String? id,
    bool canCopyId = false,
  }) {
    return Builder(
      builder: (context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onLongPressStart: (details) {
          showCopyMenu(
            context,
            position: details.globalPosition,
            name: name,
            id: id,
            canCopyId: canCopyId,
          );
        },
        onSecondaryTapUp: (details) {
          showCopyMenu(
            context,
            position: details.globalPosition,
            name: name,
            id: id,
            canCopyId: canCopyId,
          );
        },
        child: child,
      ),
    );
  }
}
