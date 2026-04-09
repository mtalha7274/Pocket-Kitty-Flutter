import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:pet_assistant/config/router/app_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/view_constants.dart';
import '../../core/extensions/double.dart';
import '../../core/extensions/int.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/translated_text.dart';

class ReportSuccessScreen extends StatelessWidget {
  final String title;

  const ReportSuccessScreen({
    super.key,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.read<ThemeProvider>().baseTheme;

    return Scaffold(
      backgroundColor: theme.surface,
      body: SafeArea(
        child: Column(
          children: [
            CustomAppBar(
              title: title,
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  Image.asset(
                    AppAssets.petProfileSuccessIllustration,
                  ),
                  Gap(AppConstants.gap24Px.h),
                  TranslatedText(
                    title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: AppConstants.font24Px.f,
                      fontWeight: FontWeight.w800,
                      color: theme.primaryText,
                    ),
                  ),
                  Gap(AppConstants.gap8Px.h),
                  SizedBox(
                    width: 320.w,
                    child: TranslatedText(
                      ViewConstants.reportSubmittedDescription,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: AppConstants.font14Px.f,
                        color: theme.subText,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppConstants.gap16Px.w,
                AppConstants.gap8Px.h,
                AppConstants.gap16Px.w,
                AppConstants.gap16Px.h,
              ),
              child: CustomButton(
                text: ViewConstants.done,
                onPressed: () => AppRouter.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
