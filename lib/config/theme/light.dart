import 'package:flutter/material.dart';

import '../config.dart';
import 'base.dart';

class LightTheme implements BaseTheme {
  @override
  final Color primary = const Color(0xFF48D1CC);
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
  final Color overlay = const Color(0xFF000000).withOpacity(0.1);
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
  final Color dividerColor = const Color(0xFFDBDBDB);
  @override
  final Color buttonShadow = const Color(0xFF000000).withOpacity(0.1);
  @override
  final Color toggleBackground = const Color(0xFFF1F1F1);
  @override
  final Color toggleActive = const Color(0xFFFFFFFF);

  @override
  late final ThemeData themeData = ThemeData(
      fontFamily: Config.fontFamily,
      scaffoldBackgroundColor: background,
      colorScheme: ColorScheme.fromSeed(seedColor: primary));
}
