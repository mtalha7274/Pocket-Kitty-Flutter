import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/constants/app_assets.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:pet_assistant/widgets/translated_text.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/config.dart';
import '../../viewmodels/auth_view_model.dart';
import '../../viewmodels/providers/theme_provider.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  late final theme = context.read<ThemeProvider>().baseTheme;

  @override
  Widget build(BuildContext context) {
    final authViewModel = context.watch<AuthViewModel>();

    return Scaffold(
      backgroundColor: theme.background,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: AppConstants.gap24Px.w),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      Gap(AppConstants.gap24Px.h),
                      ClipRRect(
                        borderRadius:
                            BorderRadius.circular(AppConstants.radius12Px),
                        child: Image.asset(
                          AppAssets.welcomeImage,
                          width: double.infinity,
                          fit: BoxFit.contain,
                        ),
                      ),
                      Gap(AppConstants.gap16Px.h),
                      TranslatedText(
                        ViewConstants.appTitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 30.f,
                          fontWeight: FontWeight.bold,
                          color: theme.primaryText,
                        ),
                      ),
                      Gap(AppConstants.gap8Px.h),
                      TranslatedText(
                        "${ViewConstants.welcomeSubtitle1.tr()}, ${ViewConstants.welcomeSubtitle2.tr()}",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: AppConstants.font16Px.f,
                          fontWeight: FontWeight.normal,
                          color: theme.subText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Column(
                children: [
                  _buildGoogleButton(authViewModel),
                  Gap(AppConstants.gap16Px.h),
                  _buildAppleButton(),
                  Gap(AppConstants.gap32Px.h),
                  _buildTermsText(),
                  Gap(AppConstants.gap16Px.h),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGoogleButton(AuthViewModel authViewModel) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () async {
          await authViewModel.signInWithGoogle();
          if (authViewModel.errorMessage != null && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(authViewModel.errorMessage!)),
            );
          }
        },
        borderRadius: BorderRadius.circular(12.0),
        child: Container(
          width: double.infinity,
          height: 56.h,
          padding: EdgeInsets.symmetric(horizontal: AppConstants.gap24Px.w),
          decoration: BoxDecoration(
            color: theme.surface,
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(
              color: theme.inputBorder,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(13),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildGoogleIcon(),
              Gap(AppConstants.gap12Px.w),
              TranslatedText(
                ViewConstants.continueWithGoogle,
                style: TextStyle(
                  fontSize: AppConstants.font16Px.f,
                  fontWeight: FontWeight.w600,
                  color: theme.primaryText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppleButton() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Apple Sign In coming soon"),
            ),
          );
        },
        borderRadius: BorderRadius.circular(12.0),
        child: Container(
          width: double.infinity,
          height: 56.h,
          padding: EdgeInsets.symmetric(horizontal: 24.w),
          decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.circular(12.0),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(13),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildAppleIcon(),
              Gap(AppConstants.gap12Px.w),
              TranslatedText(
                ViewConstants.continueWithApple,
                style: TextStyle(
                  fontSize: AppConstants.font16Px.f,
                  fontWeight: FontWeight.w600,
                  color: theme.onPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGoogleIcon() {
    return SizedBox(
      width: 20.w,
      height: 20.h,
      child: CustomPaint(
        painter: _GoogleIconPainter(),
      ),
    );
  }

  Widget _buildAppleIcon() {
    return Icon(
      Icons.apple,
      size: 20.w,
      color: Colors.white,
    );
  }

  Widget _buildTermsText() {
    final youAgreeText = ViewConstants.youAgreeToOur.tr();
    final parts = youAgreeText.split('{}');

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: "${ViewConstants.termsAgreement.tr()} ",
              style: TextStyle(
                fontSize: 12.f,
                color: theme.subText,
                height: 1.5,
              ),
            ),
            if (parts.isNotEmpty)
              TextSpan(
                text: parts[0],
                style: TextStyle(
                  fontSize: 12.f,
                  color: theme.subText,
                  height: 1.5,
                ),
              ),
            TextSpan(
              text: ViewConstants.termsAndConditions.tr(),
              style: TextStyle(
                fontSize: 12.f,
                color: theme.subText,
                height: 1.5,
                decoration: TextDecoration.underline,
                fontWeight: FontWeight.w500,
              ),
              recognizer: TapGestureRecognizer()
                ..onTap = () {
                  if (Config.termsOfUseUrl.isNotEmpty) {
                    launchUrl(Uri.parse(Config.termsOfUseUrl));
                  }
                },
            ),
            if (parts.length > 1)
              TextSpan(
                text: " ${parts[1]}",
                style: TextStyle(
                  fontSize: 12.f,
                  color: theme.subText,
                  height: 1.5,
                ),
              ),
            TextSpan(
              text: " ${ViewConstants.privacyPolicy.tr()}",
              style: TextStyle(
                fontSize: 12.f,
                color: theme.subText,
                height: 1.5,
                decoration: TextDecoration.underline,
                fontWeight: FontWeight.w500,
              ),
              recognizer: TapGestureRecognizer()
                ..onTap = () {
                  if (Config.privacyPolicyUrl.isNotEmpty) {
                    launchUrl(Uri.parse(Config.privacyPolicyUrl));
                  }
                },
            ),
          ],
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _GoogleIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    paint.color = const Color(0xFF4285F4);
    canvas.drawArc(
      Rect.fromLTWH(0, 0, size.width, size.height),
      -1.57,
      1.57,
      false,
      paint,
    );

    paint.color = const Color(0xFF34A853);
    canvas.drawArc(
      Rect.fromLTWH(0, 0, size.width, size.height),
      0,
      1.57,
      false,
      paint,
    );

    paint.color = const Color(0xFFFBBC05);
    canvas.drawArc(
      Rect.fromLTWH(0, 0, size.width, size.height),
      1.57,
      1.57,
      false,
      paint,
    );

    paint.color = const Color(0xFFEA4335);
    canvas.drawArc(
      Rect.fromLTWH(0, 0, size.width, size.height),
      3.14,
      1.57,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
