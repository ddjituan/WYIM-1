import 'package:flutter/cupertino.dart';
import 'package:permission_handler/permission_handler.dart';

import '../l10n/S.dart';

class PermissionDialogHelper {
  static Future<void> showPermissionDeniedDialog(
    BuildContext context, {
    String? message,
  }) async {
    if (!context.mounted) {
      return;
    }
    final bool? goSetting = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) {
        return CupertinoAlertDialog(
          title: Text(S.of(ctx).chatPermissionDeniedTitle),
          content: Text(message ?? S.of(ctx).chatPermissionSystemCheck),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(S.of(ctx).messageCancel),
            ),
            CupertinoDialogAction(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(S.of(ctx).chatPermissionGoSetting),
            ),
          ],
        );
      },
    );
    if (goSetting == true) {
      await openAppSettings();
    }
  }
}
