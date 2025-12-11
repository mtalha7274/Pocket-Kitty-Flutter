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
  Color get toggleBackground;
  Color get toggleActive;

  ThemeData get themeData;
}
