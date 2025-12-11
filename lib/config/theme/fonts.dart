import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../core/extensions/double.dart';
import 'base.dart';

class AppFonts {
  static TextStyle headerTitle(BaseTheme theme) => TextStyle(
        fontSize: AppConstants.font18Px.f,
        fontWeight: FontWeight.bold,
        color: theme.primaryText,
      );

  static TextStyle title(BaseTheme theme) => TextStyle(
        fontSize: AppConstants.font24Px.f,
        fontWeight: FontWeight.bold,
        color: theme.primaryText,
      );

  static TextStyle subtitle(BaseTheme theme) => TextStyle(
        fontSize: AppConstants.font16Px.f,
        fontWeight: FontWeight.normal,
        color: theme.subText,
      );

  static TextStyle buttonText() => TextStyle(
        fontSize: AppConstants.font16Px.f,
        fontWeight: FontWeight.bold,
      );

  static TextStyle inputText(BaseTheme theme) => TextStyle(
        color: theme.primaryText,
        fontSize: AppConstants.font16Px.f,
      );

  static TextStyle inputHint(BaseTheme theme) => TextStyle(
        color: theme.inputHint,
        fontSize: AppConstants.font16Px.f,
      );
}
