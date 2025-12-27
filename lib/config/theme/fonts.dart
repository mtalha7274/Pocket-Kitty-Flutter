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

  static TextStyle labelSmall(BaseTheme theme) => TextStyle(
        fontSize: AppConstants.font12Px.f,
        fontWeight: FontWeight.bold,
        color: theme.subText,
      );

  // static TextStyle badgeSmall(BaseTheme theme) => TextStyle(
  //       fontSize: AppConstants.font10Px.f,
  //       fontWeight: FontWeight.bold,
  //       color: theme.purpleDark,
  //     );

  // static TextStyle statusLarge(BaseTheme theme) => TextStyle(
  //       fontSize: AppConstants.font24Px.f,
  //       fontWeight: FontWeight.bold,
  //       color: theme.primaryText,
  //     );

  static TextStyle sectionTitle(BaseTheme theme) => TextStyle(
        fontSize: AppConstants.font18Px.f,
        fontWeight: FontWeight.bold,
        color: theme.primaryText,
      );

  // static TextStyle taskItem(BaseTheme theme) => TextStyle(
  //       fontSize: AppConstants.font16Px.f,
  //       fontWeight: FontWeight.w600,
  //       color: theme.primaryText,
  //     );

  // static TextStyle timeText(BaseTheme theme) => TextStyle(
  //       fontSize: AppConstants.font14Px.f,
  //       fontWeight: FontWeight.normal,
  //       color: theme.subText,
  //     );

  // static TextStyle tipTitle(BaseTheme theme) => TextStyle(
  //       fontSize: AppConstants.font14Px.f,
  //       fontWeight: FontWeight.bold,
  //       color: theme.purple700,
  //     );

  // static TextStyle tipText(BaseTheme theme) => TextStyle(
  //       fontSize: AppConstants.font14Px.f,
  //       fontWeight: FontWeight.normal,
  //       color: theme.subText,
  //       height: 1.5,
  //     );

  // static TextStyle ratingLabel(BaseTheme theme) => TextStyle(
  //       fontSize: AppConstants.font11Px.f,
  //       fontWeight: FontWeight.w500,
  //       color: theme.ratingRed,
  //     );
}
