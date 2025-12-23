import 'package:common/utils/toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:netease_common_ui/base/default_language.dart';

class CopyMenuHelper {
  static Future<void> showCopyMenu(
    BuildContext context, {
    required Offset position,
    required String name,
    String? id,
    bool canCopyId = false,
    bool isTeam = false,
  }) async {
    final strings = _CopyMenuStrings.of(context);
    final overlayState = Overlay.of(context);
    final overlay = overlayState.context.findRenderObject() as RenderBox;
    final items = <PopupMenuEntry<String>>[
      PopupMenuItem<String>(
        value: 'name',
        child: Text(strings.copyNameLabelForContext(isTeam)),
      ),
    ];

    if (canCopyId && id != null && id.isNotEmpty) {
      items.add(
        PopupMenuItem<String>(
          value: 'id',
          child: Text(strings.copyIdLabelForContext(isTeam)),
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
      ChatToast.toast(strings.copyNameToastForContext(isTeam));
      return;
    }

    if (selected == 'id' && canCopyId && id != null && id.isNotEmpty) {
      await Clipboard.setData(ClipboardData(text: id));
      ChatToast.toast(strings.copyIdToastForContext(isTeam));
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

class _CopyMenuStrings {
  const _CopyMenuStrings({
    required this.copyNameLabel,
    required this.copyTeamNameLabel,
    required this.copyIdLabel,
    required this.copyTeamIdLabel,
    required this.copyNameToast,
    required this.copyIdToast,
  });

  final String copyNameLabel;
  final String copyTeamNameLabel;
  final String copyIdLabel;
  final String copyTeamIdLabel;
  final String copyNameToast;
  final String copyIdToast;

  static _CopyMenuStrings of(BuildContext context) {
    final localeCode = CommonUIDefaultLanguage.commonDefaultLanguage;
    print("ddd==$localeCode");
    switch (localeCode) {
      case 'zh':
        return const _CopyMenuStrings(
          copyNameLabel: '复制昵称',
          copyTeamNameLabel: '复制群昵称',
          copyIdLabel: '复制ID',
          copyTeamIdLabel: '复制群号',
          copyNameToast: '已复制昵称',
          copyIdToast: '已复制ID',
        );
      case 'vi':
        return const _CopyMenuStrings(
          copyNameLabel: 'Sao chép biệt danh',
          copyTeamNameLabel: 'Sao chép biệt danh nhóm',
          copyIdLabel: 'Sao chép ID',
          copyTeamIdLabel: 'Sao chép mã nhóm',
          copyNameToast: 'Đã sao chép biệt danh',
          copyIdToast: 'Đã sao chép ID',
        );
      default:
        return const _CopyMenuStrings(
          copyNameLabel: 'Copy nickname',
          copyTeamNameLabel: 'Copy team nickname',
          copyIdLabel: 'Copy ID',
          copyTeamIdLabel: 'Copy team ID',
          copyNameToast: 'Nickname copied',
          copyIdToast: 'ID copied',
        );
    }
  }

  String copyNameLabelForContext(bool isTeam) =>
      isTeam ? copyTeamNameLabel : copyNameLabel;

  String copyIdLabelForContext(bool isTeam) =>
      isTeam ? copyTeamIdLabel : copyIdLabel;

  String copyNameToastForContext(bool _) => copyNameToast;

  String copyIdToastForContext(bool _) => copyIdToast;
}
