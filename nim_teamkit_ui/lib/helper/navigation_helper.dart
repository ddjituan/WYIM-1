import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit/router/imkit_router.dart';

class NavigationHelper {
  NavigationHelper._();

  static const double _desktopFullscreenFallbackWidth = 900;

  static bool get isDesktop =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.linux);

  static bool _shouldUseHalfScreenRoute(BuildContext context) {
    if (!isDesktop) return false;

    // 已处于半屏路由时继续半屏，避免路由风格跳变。
    if (ModalRoute.of(context) is _DesktopHalfScreenRoute) {
      return true;
    }

    final width = MediaQuery.maybeSizeOf(context)?.width ??
        MediaQuery.of(context).size.width;
    return width >= _desktopFullscreenFallbackWidth;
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
    if (_shouldUseHalfScreenRoute(context)) {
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
