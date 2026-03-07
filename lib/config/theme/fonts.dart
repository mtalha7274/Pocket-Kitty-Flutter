import 'package:flutter/material.dart';
import 'package:pet_assistant/main.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/extensions/double.dart';
import '../../viewmodels/providers/theme_provider.dart';
import 'base.dart';

class AppFonts {
  static final BaseTheme? _theme =
      navigatorKey.currentContext?.read<ThemeProvider>().baseTheme;

  static TextStyle title = TextStyle(
    fontSize: AppConstants.font24Px.f,
    fontWeight: FontWeight.bold,
    color: _theme?.primaryText,
  );

  static TextStyle subtitle = TextStyle(
    fontSize: AppConstants.font16Px.f,
    fontWeight: FontWeight.normal,
    color: _theme?.subText,
  );

  static TextStyle boldText = TextStyle(
    fontSize: AppConstants.font16Px.f,
    fontWeight: FontWeight.bold,
    color: _theme?.primaryText,
  );

  static TextStyle inputHint = TextStyle(
    color: _theme?.inputHint,
    fontSize: AppConstants.font16Px.f,
    fontWeight: FontWeight.normal,
  );

  static TextStyle sectionTitle = TextStyle(
    fontSize: AppConstants.font16Px.f,
    fontWeight: FontWeight.bold,
    color: _theme?.primaryText,
  );

  static TextStyle text = TextStyle(
    fontSize: AppConstants.font16Px.f,
    fontWeight: FontWeight.normal,
    color: _theme?.primaryText,
    height: 1.3,
  );

  static TextStyle textSmall = TextStyle(
    fontSize: AppConstants.font12Px.f,
    fontWeight: FontWeight.normal,
    color: _theme?.subText,
  );
}
