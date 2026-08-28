import 'package:flutter/material.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';
import 'package:nim_chatkit_ui/l10n/chat_localization/chat_kit_client_localizations.dart';

/// 福袋弹窗布局：桌面宽屏时在右侧聊天区域（窗口宽度 50%）居中展示。
abstract final class LuckyBagDialogLayout {
  LuckyBagDialogLayout._();

  static const double _chatPanelWidthFactor = 0.5;

  /// 桌面宽屏：弹窗与遮罩仅覆盖右侧聊天区域。
  static bool useDesktopChatScope(BuildContext context) =>
      NavigationHelper.isDesktop &&
      !NavigationHelper.isDesktopCompact(context);

  static double desktopMaxWidth(BuildContext context) {
    final panelWidth =
        MediaQuery.sizeOf(context).width * _chatPanelWidthFactor;
    return panelWidth - 48;
  }

  static EdgeInsets dialogInsetPadding(
    BuildContext context, {
    EdgeInsets mobile = const EdgeInsets.symmetric(horizontal: 40),
  }) {
    if (useDesktopChatScope(context)) {
      return const EdgeInsets.symmetric(horizontal: 24, vertical: 24);
    }
    return mobile;
  }

  static Widget constrain(BuildContext context, Widget child) {
    if (!useDesktopChatScope(context)) {
      return child;
    }
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: desktopMaxWidth(context)),
      child: child,
    );
  }

  static Widget bottomSheetWrapper(BuildContext context, Widget child) {
    if (useDesktopChatScope(context)) {
      return Center(child: constrain(context, child));
    }
    return child;
  }

  static Future<T?> showScopedDialog<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    bool barrierDismissible = true,
    Color barrierColor = const Color(0x8C000000),
  }) {
    if (!useDesktopChatScope(context)) {
      return showDialog<T>(
        context: context,
        barrierDismissible: barrierDismissible,
        barrierColor: barrierColor,
        builder: builder,
      );
    }

    return showGeneralDialog<T>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.transparent,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      pageBuilder: (ctx, animation, secondaryAnimation) {
        return _DesktopChatScopedDialogHost(
          barrierDismissible: barrierDismissible,
          barrierColor: barrierColor,
          child: builder(ctx),
        );
      },
      transitionBuilder: (ctx, animation, secondaryAnimation, child) {
        return FadeTransition(opacity: animation, child: child);
      },
    );
  }

  static Future<T?> showScopedBottomSheet<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    bool barrierDismissible = true,
    Color barrierColor = const Color(0x8C000000),
  }) {
    if (!useDesktopChatScope(context)) {
      return showModalBottomSheet<T>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: builder,
      );
    }

    return showScopedDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierColor: barrierColor,
      builder: (ctx) => bottomSheetWrapper(ctx, builder(ctx)),
    );
  }
}

class LuckyBagNumberLabel extends StatelessWidget {
  const LuckyBagNumberLabel({
    super.key,
    required this.bagId,
    this.textAlign = TextAlign.center,
  });

  final String bagId;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final trimmed = bagId.trim();
    if (trimmed.isEmpty) {
      return const SizedBox.shrink();
    }
    final l10n = S.of(context) as ChatKitClientLocalizations;
    return Text(
      l10n.luckyBagNumberLabel(trimmed),
      textAlign: textAlign,
      style: const TextStyle(
        fontSize: 13,
        color: Color(0xFF999999),
      ),
    );
  }
}

class _DesktopChatScopedDialogHost extends StatelessWidget {
  const _DesktopChatScopedDialogHost({
    required this.barrierDismissible,
    required this.barrierColor,
    required this.child,
  });

  final bool barrierDismissible;
  final Color barrierColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          width: MediaQuery.sizeOf(context).width *
              LuckyBagDialogLayout._chatPanelWidthFactor,
          child: const IgnorePointer(child: SizedBox.expand()),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: FractionallySizedBox(
            widthFactor: LuckyBagDialogLayout._chatPanelWidthFactor,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ModalBarrier(
                  dismissible: barrierDismissible,
                  color: barrierColor,
                ),
                Center(
                  child: Material(
                    type: MaterialType.transparency,
                    child: child,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
