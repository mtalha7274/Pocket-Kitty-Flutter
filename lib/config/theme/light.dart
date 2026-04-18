import 'package:flutter/material.dart';

import '../app_config.dart';
import 'base.dart';

class LightTheme implements BaseTheme {
  @override
  final Color primary = const Color(0xFF52C7C4);
  @override
  final Color onPrimary = const Color(0xFFFFFFFF);
  @override
  final Color background = const Color(0xFFF8F9FA);
  @override
  final Color primaryText = const Color(0xFF212121);
  @override
  final Color surface = const Color(0xFFFFFFFF);
  @override
  final Color onSurface = const Color(0xFF505B7D);
  @override
  final Color overlay = const Color(0xFF000000).withAlpha(26);
  @override
  final Color subText = const Color(0xFF757575);
  @override
  final Color iconColor = const Color(0xFF424242);
  @override
  final Color progressBarActive = const Color(0xFF48D1CC);
  @override
  final Color progressBarInactive = const Color(0xFFE0E0E0);
  @override
  final Color inputBackground = const Color(0xFFFFFFFF);
  @override
  final Color inputBorder = const Color(0xFFE0E0E0);
  @override
  final Color inputHint = const Color(0xFF9E9E9E);
  @override
  final Color dividerColor = const Color(0xFFDBDBDB).withValues(alpha: 0.4);
  @override
  final Color buttonShadow = const Color(0xFF000000).withAlpha(26);
  @override
  final Color critical = const Color(0xFFDC2626);
  @override
  final Color like = Color(0xFFEF3242);
  @override
  final Color link = const Color(0xFF1565C0);
  @override
  final Color border = const Color(0xFFDBDBDB);
  @override
  final Color eliteTierBadge = const Color(0xFFD4AF37);

  @override
  final Color purpleLight = const Color(0xFFE9D5FF); // purple-100/200ish
  @override
  final Color purpleDark = const Color(0xFFA855F7); // purple-500
  @override
  final Color purple600 = const Color(0xFF9333EA); // purple-600
  @override
  final Color purple700 = const Color(0xFF7E22CE); // purple-700
  @override
  final Color ratingRed = const Color(0xFFEF4444); // red-500
  @override
  final Color ratingYellow = const Color(0xFFCA8A04); // yellow-600
  @override
  final Color ratingGreen = const Color(0xFF22C55E); // green-500
  @override
  final Color healthCardBg = const Color(0xFFFEF2F2); // red-50
  @override
  final Color dailyTipGradientStart = const Color(0xFF6366F1); // indigo-500
  @override
  final Color dailyTipGradientEnd = const Color(0xFF9333EA); // purple-600
  @override
  final Color taskIconOrange = const Color(0xFFFF9800); // orange-500
  @override
  final Color taskIconBlue = const Color(0xFF2196F3); // blue-500
  @override
  final Color taskIconRed = const Color(0xFFF44336); // red-500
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
      fontFamily: AppConfig.fontFamily,
      scaffoldBackgroundColor: surface,
      colorScheme: ColorScheme.fromSeed(seedColor: primary));
}
