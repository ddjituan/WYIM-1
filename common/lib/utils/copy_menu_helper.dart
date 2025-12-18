import 'package:common/utils/toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class CopyMenuHelper {
  static Future<void> showCopyMenu(
    BuildContext context, {
    required Offset position,
    required String name,
    String? id,
    bool canCopyId = false,
    bool isTeam = false,
  }) async {
    final overlayState = Overlay.of(context);
    final overlay = overlayState.context.findRenderObject() as RenderBox;
    final items = <PopupMenuEntry<String>>[
      PopupMenuItem<String>(
        value: 'name',
        child: Text(isTeam ? '复制群昵称' : '复制昵称'),
      ),
    ];

    if (canCopyId && id != null && id.isNotEmpty) {
      items.add(
        PopupMenuItem<String>(
          value: 'id',
          child: Text(isTeam ? '复制群号' : '复制ID'),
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
      ChatToast.toast('已复制昵称');
      return;
    }

    if (selected == 'id' && canCopyId && id != null && id.isNotEmpty) {
      await Clipboard.setData(ClipboardData(text: id));
      ChatToast.toast('已复制ID');
    }
  }

  static Widget wrapWithCopyMenu({
    required Widget child,
    required String name,
    String? id,
    bool canCopyId = false,
    bool isTeam = false,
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
            isTeam: isTeam,
          );
        },
        onSecondaryTapUp: (details) {
          showCopyMenu(
            context,
            position: details.globalPosition,
            name: name,
            id: id,
            canCopyId: canCopyId,
            isTeam: isTeam,
          );
        },
        child: child,
      ),
    );
  }
}
