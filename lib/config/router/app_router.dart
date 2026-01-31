import 'package:flutter/cupertino.dart';

class AppRouter {
  static Future<T?> push<T extends Object?>(
    BuildContext context,
    Widget page, {
    Object? arguments,
  }) async {
    return await Navigator.push(
      context,
      CupertinoPageRoute(
        builder: (_) => page,
        settings: RouteSettings(arguments: arguments),
      ),
    );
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
