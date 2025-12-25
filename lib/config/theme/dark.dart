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
  final Color purpleLight = const Color(0xFFE9D5FF);
  @override
  final Color purpleDark = const Color(0xFFA855F7);
  @override
  final Color purple600 = const Color(0xFF9333EA);
  @override
  final Color purple700 = const Color(0xFF7E22CE);
  @override
  final Color ratingRed = const Color(0xFFEF4444);
  @override
  final Color ratingYellow = const Color(0xFFCA8A04);
  @override
  final Color ratingGreen = const Color(0xFF22C55E);
  @override
  final Color healthCardBg =
      const Color(0xFF292E3A); // Darker surface for card bg in dark mode
  @override
  final Color dailyTipGradientStart = const Color(0xFF6366F1);
  @override
  final Color dailyTipGradientEnd = const Color(0xFF9333EA);
  @override
  final Color taskIconOrange = const Color(0xFFFF9800);
  @override
  final Color taskIconBlue = const Color(0xFF2196F3);
  @override
  final Color taskIconRed = const Color(0xFFF44336);
  @override
  final Color taskIconOrangeBg = const Color(0xFFFF9800).withAlpha(15);
  @override
  final Color taskIconBlueBg = const Color(0xFF2196F3).withAlpha(15);
  @override
  final Color taskIconRedBg = const Color(0xFFF44336).withAlpha(15);
  @override
  final Color white = const Color(0xFFFFFFFF);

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
