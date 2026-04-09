import 'package:flutter/material.dart';

abstract class BaseTheme {
  Color get primary;
  Color get onPrimary;
  Color get background;
  Color get primaryText;
  Color get surface;
  Color get onSurface;
  Color get overlay;
  Color get subText;
  Color get iconColor;
  Color get progressBarActive;
  Color get progressBarInactive;
  Color get inputBackground;
  Color get inputBorder;
  Color get inputHint;
  Color get dividerColor;
  Color get buttonShadow;
  Color get critical;
  Color get like;
  Color get link;
  Color get border;
  Color get eliteTierBadge;

  // Dashboard
  Color get purpleLight;
  Color get purpleDark;
  Color get purple600;
  Color get purple700;
  Color get ratingRed;
  Color get ratingYellow;
  Color get ratingGreen;
  Color get healthCardBg;
  Color get dailyTipGradientStart;
  Color get dailyTipGradientEnd;
  Color get taskIconOrange;
  Color get taskIconBlue;
  Color get taskIconRed;
  Color get taskIconOrangeBg;
  Color get taskIconBlueBg;
  Color get taskIconRedBg;
  Color get white;

  ThemeData get themeData;
}
