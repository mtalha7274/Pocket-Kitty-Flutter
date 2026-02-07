import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

enum RouteTransition {
  defaultTransition,
  fade,
  bottomUp,
}

class AppRouter {
  static Future<T?> push<T extends Object?>(
    BuildContext context,
    Widget page, {
    Object? arguments,
    RouteTransition transition = RouteTransition.defaultTransition,
  }) async {
    PageRoute<T> route;

    switch (transition) {
      case RouteTransition.fade:
        route = _FadePageRoute<T>(
          builder: (_) => page,
          settings: RouteSettings(arguments: arguments),
        );
        break;
      case RouteTransition.bottomUp:
        route = _BottomUpPageRoute<T>(
          builder: (_) => page,
          settings: RouteSettings(arguments: arguments),
        );
        break;
      case RouteTransition.defaultTransition:
        route = CupertinoPageRoute<T>(
          builder: (_) => page,
          settings: RouteSettings(arguments: arguments),
        );
        break;
    }

    return await Navigator.push(context, route);
  }

  static Future<T?> pushReplacement<T extends Object?, TO extends Object?>(
    BuildContext context,
    Widget page, {
    Object? arguments,
    TO? result,
  }) async {
    return await Navigator.pushReplacement(
      context,
      CupertinoPageRoute(
        builder: (_) => page,
        settings: RouteSettings(arguments: arguments),
      ),
      result: result,
    );
  }

  static Future<T?> pushAndRemoveUntil<T extends Object?>(
    BuildContext context,
    Widget page, {
    Object? arguments,
    bool Function(Route<dynamic>)? predicate,
  }) async {
    return await Navigator.pushAndRemoveUntil(
      context,
      CupertinoPageRoute(
        builder: (_) => page,
        settings: RouteSettings(arguments: arguments),
      ),
      predicate ?? (route) => false,
    );
  }

  static void pop<T extends Object?>(BuildContext context, [T? result]) {
    Navigator.pop(context, result);
  }
}

class _FadePageRoute<T> extends PageRoute<T> {
  final WidgetBuilder builder;
  @override
  final RouteSettings settings;

  _FadePageRoute({
    required this.builder,
    required this.settings,
  });

  @override
  bool get opaque => false;

  @override
  Color? get barrierColor => Colors.black;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 300);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return builder(context);
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return FadeTransition(
      opacity: animation,
      child: child,
    );
  }
}

class _BottomUpPageRoute<T> extends PageRoute<T> {
  final WidgetBuilder builder;
  @override
  final RouteSettings settings;

  _BottomUpPageRoute({
    required this.builder,
    required this.settings,
  });

  @override
  bool get opaque => true;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 300);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return builder(context);
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0.0, 1.0),
        end: Offset.zero,
      ).animate(
        CurvedAnimation(
          parent: animation,
          curve: Curves.easeOut,
        ),
      ),
      child: child,
    );
  }
}
