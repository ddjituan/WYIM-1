import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit/router/imkit_router.dart';
import 'package:nim_chatkit_ui/helper/desktop_layout_preferences.dart';

class NavigationHelper {
  NavigationHelper._();

  static bool get isDesktop =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.linux);

  /// 当前桌面窗口是否处于紧凑（窄屏）模式。
  /// 仅在提供了 [context] 时才能准确判断；未提供时退化为宽屏行为。
  static bool isDesktopCompact(BuildContext context) {
    if (!isDesktop) return false;
    return DesktopLayoutPreferences.shouldUseCompactHomeLayout(
      windowWidth: MediaQuery.sizeOf(context).width,
      quickAccountPanelExpanded:
          DesktopLayoutPreferences.instance.quickAccountPanelExpanded,
    );
  }

  static Future<T?> pushPage<T>(
    BuildContext context,
    WidgetBuilder builder, {
    RouteSettings? settings,
    bool rootNavigator = false,
    bool fullscreenDialog = false,
    bool maintainState = true,
    Duration transitionDuration = const Duration(milliseconds: 300),
    Duration reverseTransitionDuration = const Duration(milliseconds: 300),
    RouteTransitionsBuilder? transitionsBuilder,
    bool barrierDismissible = true,
    Color barrierColor = const Color(0x33000000),
  }) {
    final navigator = Navigator.of(context, rootNavigator: rootNavigator);
    if (isDesktop && !isDesktopCompact(context)) {
      return navigator.push(_DesktopHalfScreenRoute<T>(
        builder: builder,
        settings: settings,
        maintainState: maintainState,
        transitionDuration: transitionDuration,
        reverseTransitionDuration: reverseTransitionDuration,
        transitionsBuilder: transitionsBuilder,
        barrierDismissible: barrierDismissible,
        barrierColor: barrierColor,
      ));
    }

    if (transitionsBuilder != null) {
      return navigator.push(PageRouteBuilder<T>(
        settings: settings,
        maintainState: maintainState,
        opaque: true,
        fullscreenDialog: fullscreenDialog,
        transitionDuration: transitionDuration,
        reverseTransitionDuration: reverseTransitionDuration,
        pageBuilder: (context, animation, secondaryAnimation) =>
            builder(context),
        transitionsBuilder: transitionsBuilder,
      ));
    }

    return navigator.push(MaterialPageRoute<T>(
      builder: builder,
      settings: settings,
      fullscreenDialog: fullscreenDialog,
      maintainState: maintainState,
    ));
  }

  static Future<T?> pushReplacement<T, TO>(
    BuildContext context,
    WidgetBuilder builder, {
    RouteSettings? settings,
    bool rootNavigator = false,
    bool fullscreenDialog = false,
    bool maintainState = true,
    Duration transitionDuration = const Duration(milliseconds: 300),
    Duration reverseTransitionDuration = const Duration(milliseconds: 300),
    RouteTransitionsBuilder? transitionsBuilder,
    bool barrierDismissible = true,
    Color barrierColor = const Color(0x33000000),
    TO? result,
  }) {
    final navigator = Navigator.of(context, rootNavigator: rootNavigator);
    if (isDesktop && !isDesktopCompact(context)) {
      return navigator.pushReplacement<T, TO>(
        _DesktopHalfScreenRoute<T>(
          builder: builder,
          settings: settings,
          maintainState: maintainState,
          transitionDuration: transitionDuration,
          reverseTransitionDuration: reverseTransitionDuration,
          transitionsBuilder: transitionsBuilder,
          barrierDismissible: barrierDismissible,
          barrierColor: barrierColor,
        ),
        result: result,
      );
    }

    if (transitionsBuilder != null) {
      return navigator.pushReplacement<T, TO>(
        PageRouteBuilder<T>(
          settings: settings,
          maintainState: maintainState,
          opaque: true,
          fullscreenDialog: fullscreenDialog,
          transitionDuration: transitionDuration,
          reverseTransitionDuration: reverseTransitionDuration,
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
          transitionsBuilder: transitionsBuilder,
        ),
        result: result,
      );
    }

    return navigator.pushReplacement<T, TO>(
      MaterialPageRoute<T>(
        builder: builder,
        settings: settings,
        fullscreenDialog: fullscreenDialog,
        maintainState: maintainState,
      ),
      result: result,
    );
  }

  static Future<T?> pushAndRemoveUntil<T>(
    BuildContext context,
    WidgetBuilder builder,
    RoutePredicate predicate, {
    RouteSettings? settings,
    bool rootNavigator = false,
    bool fullscreenDialog = false,
    bool maintainState = true,
    Duration transitionDuration = const Duration(milliseconds: 300),
    Duration reverseTransitionDuration = const Duration(milliseconds: 300),
    RouteTransitionsBuilder? transitionsBuilder,
    bool barrierDismissible = true,
    Color barrierColor = const Color(0x33000000),
  }) {
    final navigator = Navigator.of(context, rootNavigator: rootNavigator);
    if (isDesktop && !isDesktopCompact(context)) {
      return navigator.pushAndRemoveUntil<T>(
        _DesktopHalfScreenRoute<T>(
          builder: builder,
          settings: settings,
          maintainState: maintainState,
          transitionDuration: transitionDuration,
          reverseTransitionDuration: reverseTransitionDuration,
          transitionsBuilder: transitionsBuilder,
          barrierDismissible: barrierDismissible,
          barrierColor: barrierColor,
        ),
        predicate,
      );
    }

    if (transitionsBuilder != null) {
      return navigator.pushAndRemoveUntil<T>(
        PageRouteBuilder<T>(
          settings: settings,
          maintainState: maintainState,
          opaque: true,
          fullscreenDialog: fullscreenDialog,
          transitionDuration: transitionDuration,
          reverseTransitionDuration: reverseTransitionDuration,
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
          transitionsBuilder: transitionsBuilder,
        ),
        predicate,
      );
    }

    return navigator.pushAndRemoveUntil<T>(
      MaterialPageRoute<T>(
        builder: builder,
        settings: settings,
        fullscreenDialog: fullscreenDialog,
        maintainState: maintainState,
      ),
      predicate,
    );
  }

  static Future<T?> pushRoute<T>(
    BuildContext context,
    Route<T> route, {
    bool rootNavigator = false,
  }) {
    if (isDesktop && route is MaterialPageRoute<T>) {
      return pushPage<T>(
        context,
        route.builder,
        rootNavigator: rootNavigator,
        settings: route.settings,
        fullscreenDialog: route.fullscreenDialog,
        maintainState: route.maintainState,
      );
    }
    return Navigator.of(context, rootNavigator: rootNavigator).push(route);
  }

  static Future<T?> pushNamed<T>(
    BuildContext context,
    String routeName, {
    Object? arguments,
    bool rootNavigator = false,
  }) {
    final builder = IMKitRouter.instance.routes[routeName];
    final settings = RouteSettings(name: routeName, arguments: arguments);
    if (builder != null) {
      return pushPage<T>(
        context,
        builder,
        settings: settings,
        rootNavigator: rootNavigator,
      );
    }
    return Navigator.of(context, rootNavigator: rootNavigator)
        .pushNamed<T>(routeName, arguments: arguments);
  }
}

class _DesktopHalfScreenRoute<T> extends PageRouteBuilder<T> {
  _DesktopHalfScreenRoute({
    required WidgetBuilder builder,
    RouteSettings? settings,
    bool maintainState = true,
    Duration transitionDuration = const Duration(milliseconds: 300),
    Duration reverseTransitionDuration = const Duration(milliseconds: 300),
    RouteTransitionsBuilder? transitionsBuilder,
    bool barrierDismissible = true,
    Color barrierColor = const Color(0x33000000),
  }) : super(
          settings: settings,
          transitionDuration: transitionDuration,
          reverseTransitionDuration: reverseTransitionDuration,
          opaque: false,
          maintainState: maintainState,
          barrierDismissible: barrierDismissible,
          barrierColor: barrierColor,
          pageBuilder: (context, animation, secondaryAnimation) {
            return Align(
              alignment: Alignment.centerRight,
              child: FractionallySizedBox(
                widthFactor: 0.5,
                child: Material(
                  color: Theme.of(context).canvasColor,
                  clipBehavior: Clip.antiAlias,
                  borderRadius:
                      const BorderRadius.horizontal(left: Radius.circular(12)),
                  child: SafeArea(child: Builder(builder: builder)),
                ),
              ),
            );
          },
          transitionsBuilder:
              transitionsBuilder ?? _defaultSlideAndFadeTransition,
        );

  static Widget _defaultSlideAndFadeTransition(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curvedAnimation = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return SlideTransition(
      position: Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero)
          .animate(curvedAnimation),
      child: FadeTransition(
        opacity: curvedAnimation,
        child: child,
      ),
    );
  }
}
