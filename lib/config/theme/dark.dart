import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../config.dart';
import 'base.dart';

class DarkTheme implements BaseTheme {
  @override
  final Color primary = const Color(0xFF48D1CC);
  @override
  final Color onPrimary = const Color(0xFFFFFFFF);
  @override
  final Color background = const Color(0xFF102216);
  @override
  final Color primaryText = const Color(0xFFF5F5F5);
  @override
  final Color surface = const Color(0xFF292E3A);
  @override
  final Color onSurface = const Color(0xFF8E9FC7);
  @override
  final Color overlay = const Color(0xFF000000).withOpacity(0.2);
  @override
  final Color subText = const Color(0xFFBDBDBD);
  @override
  final Color iconColor = const Color(0xFFEEEEEE);
  @override
  final Color progressBarActive = const Color(0xFF48D1CC);
  @override
  final Color progressBarInactive = const Color(0xFF616161);
  @override
  final Color inputBackground = const Color(0xFF616161);
  @override
  final Color inputBorder = const Color(0xFF757575);
  @override
  final Color inputHint = const Color(0xFFBDBDBD);
  @override
  final Color dividerColor = const Color(0xFF9E9E9E);
  @override
  final Color buttonShadow = const Color(0xFF000000).withOpacity(0.1);
  @override
  final Color toggleBackground = const Color(0xFF333333);
  @override
  final Color toggleActive = const Color(0xFF424242);

  @override
  late final ThemeData themeData = ThemeData(
      fontFamily: Config.fontFamily,
      scaffoldBackgroundColor: background,
      textTheme: TextTheme(
        bodyLarge: TextStyle(
          fontSize: AppConstants.font16Px,
          fontWeight: FontWeight.normal,
          color: primaryText,
        ),
      ),
      colorScheme: ColorScheme.fromSeed(seedColor: primary));
}
