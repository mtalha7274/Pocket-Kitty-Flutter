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

import '../../config/app_config.dart';
import '../../config/router/app_router.dart';
import '../../core/utils/helpers.dart';
import '../../core/utils/ui_utils.dart';
import '../../viewmodels/auth_view_model.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../../widgets/popups/native_popup.dart';
import 'personal_detail_screen.dart';

import '../home.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  late final theme = context.read<ThemeProvider>().baseTheme;
  late final AuthViewModel _authViewModel;
  bool _hasAcceptedLegalTerms = false;

  @override
  void initState() {
    super.initState();
    _authViewModel = context.read<AuthViewModel>();
    _authViewModel.addListener(_onAuthStateChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _onAuthStateChanged();
      }
    });
  }

  @override
  void dispose() {
    _authViewModel.removeListener(_onAuthStateChanged);
    super.dispose();
  }

  void _onAuthStateChanged() {
    if (_authViewModel.deletedAccountPopupPending && mounted) {
      _authViewModel.clearDeletedAccountPopupPending();
      showNativePopup(
        context,
        title: ViewConstants.accountDeletedTitle,
        description:
            "${ViewConstants.accountDeletedDescriptionPart1.tr()}, ${ViewConstants.accountDeletedDescriptionPart2.tr()}",
        secondaryActionTitle: ViewConstants.cancel,
        primaryActionTitle: ViewConstants.contactUs,
        secondaryAction: () => AppRouter.pop(context),
        primaryAction: () {
          contactUs();
          AppRouter.pop(context);
        },
      );
      return;
    }
    if (_authViewModel.appUser != null && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        AppRouter.pushAndRemoveUntil(
          context,
          _authViewModel.shouldCompletePersonalDetails
              ? const PersonalDetailScreen()
              : const Home(),
          predicate: (route) => false,
        );
      });
    }
  }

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
                      Text(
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
                  _buildAgreementRow(),
                  Gap(AppConstants.gap24Px.h),
                  _buildGoogleButton(authViewModel),
                  Gap(AppConstants.gap16Px.h),
                  _buildAppleButton(authViewModel),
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
    final isEnabled = _isSignInEnabled(authViewModel);
    final isLoading = authViewModel.isGoogleSignInLoading;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: authViewModel.isLoading
            ? null
            : () {
                if (!_hasAcceptedLegalTerms) {
                  setState(() => _hasAcceptedLegalTerms = true);
                  return;
                }
                _onGoogleButtonTap(authViewModel);
              },
        borderRadius: BorderRadius.circular(12.0),
        child: Container(
          width: double.infinity,
          height: 56.h,
          padding: EdgeInsets.symmetric(horizontal: AppConstants.gap24Px.w),
          decoration: BoxDecoration(
            color: isEnabled ? theme.surface : theme.surface.withAlpha(170),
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
              if (isLoading)
                SizedBox(
                  width: 20.d,
                  height: 20.d,
                  child: CircularProgressIndicator(
                    strokeWidth: 1,
                    valueColor:
                        AlwaysStoppedAnimation<Color>(theme.primaryText),
                  ),
                )
              else
                _buildGoogleIcon(),
              Gap(AppConstants.gap12Px.w),
              TranslatedText(
                ViewConstants.continueWithGoogle,
                style: TextStyle(
                  fontSize: AppConstants.font16Px.f,
                  fontWeight: FontWeight.w600,
                  color: isEnabled
                      ? theme.primaryText
                      : theme.primaryText.withAlpha(150),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppleButton(AuthViewModel authViewModel) {
    final isEnabled = _isSignInEnabled(authViewModel);
    final isLoading = authViewModel.isAppleSignInLoading;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: authViewModel.isLoading
            ? null
            : () {
                if (!_hasAcceptedLegalTerms) {
                  setState(() => _hasAcceptedLegalTerms = true);
                  return;
                }
                _onAppleButtonTap(authViewModel);
              },
        borderRadius: BorderRadius.circular(12.0),
        child: Container(
          width: double.infinity,
          height: 56.h,
          padding: EdgeInsets.symmetric(horizontal: 24.w),
          decoration: BoxDecoration(
            color: isEnabled ? Colors.black : Colors.black.withAlpha(150),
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
              if (isLoading)
                SizedBox(
                  width: 20.d,
                  height: 20.d,
                  child: const CircularProgressIndicator(
                    strokeWidth: 1,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              else
                _buildAppleIcon(),
              Gap(AppConstants.gap12Px.w),
              TranslatedText(
                ViewConstants.continueWithApple,
                style: TextStyle(
                  fontSize: AppConstants.font16Px.f,
                  fontWeight: FontWeight.w600,
                  color: isEnabled
                      ? theme.onPrimary
                      : theme.onPrimary.withAlpha(170),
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
      width: 20.d,
      height: 20.d,
      child: Image.asset(AppAssets.google),
    );
  }

  Widget _buildAppleIcon() {
    return SizedBox(
      width: 20.d,
      height: 20.d,
      child: Image.asset(AppAssets.apple, color: Colors.white),
    );
  }

  Widget _buildAgreementRow() {
    final agreementText = ViewConstants.agreementCheckboxLabel.tr();
    final parts = agreementText.split('{}');
    final linkStyle = TextStyle(
      fontSize: AppConstants.font14Px.f,
      color: theme.primaryText,
      decoration: TextDecoration.underline,
      fontWeight: FontWeight.w600,
    );
    final bodyStyle = TextStyle(
      fontSize: AppConstants.font14Px.f,
      color: theme.primaryText,
      height: 1.4,
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 20.d,
          height: 20.d,
          child: Checkbox(
            value: _hasAcceptedLegalTerms,
            activeColor: theme.primary,
            side: BorderSide(color: theme.inputBorder),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
            onChanged: _onAgreementChanged,
          ),
        ),
        Gap(AppConstants.gap8Px.w),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                if (parts.isNotEmpty)
                  TextSpan(
                    text: parts[0],
                    style: bodyStyle,
                    recognizer: TapGestureRecognizer()
                      ..onTap = _toggleAgreement,
                  ),
                TextSpan(
                  text: ViewConstants.termsOfUse.tr(),
                  style: linkStyle,
                  recognizer: TapGestureRecognizer()
                    ..onTap = () {
                      if (AppConfig.termsOfUseUrl.isNotEmpty) {
                        openUrl(AppConfig.termsOfUseUrl);
                      }
                    },
                ),
                if (parts.length > 1)
                  TextSpan(
                    text: parts[1],
                    style: bodyStyle,
                    recognizer: TapGestureRecognizer()
                      ..onTap = _toggleAgreement,
                  ),
                TextSpan(
                  text: ViewConstants.privacyPolicy.tr(),
                  style: linkStyle,
                  recognizer: TapGestureRecognizer()
                    ..onTap = () {
                      if (AppConfig.privacyPolicyUrl.isNotEmpty) {
                        openUrl(AppConfig.privacyPolicyUrl);
                      }
                    },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  bool _isSignInEnabled(AuthViewModel authViewModel) =>
      _hasAcceptedLegalTerms && !authViewModel.isLoading;

  void _onAgreementChanged(bool? value) {
    setState(() {
      _hasAcceptedLegalTerms = value ?? false;
    });
  }

  void _toggleAgreement() {
    setState(() {
      _hasAcceptedLegalTerms = !_hasAcceptedLegalTerms;
    });
  }

  void _onGoogleButtonTap(AuthViewModel authViewModel) async {
    await authViewModel.signInWithGoogle();
    if (authViewModel.errorMessage != null && mounted) {
      showToast(authViewModel.errorMessage!);
    }
  }

  void _onAppleButtonTap(AuthViewModel authViewModel) async {
    await authViewModel.signInWithApple();
    if (authViewModel.errorMessage != null && mounted) {
      showToast(authViewModel.errorMessage!);
    }
  }
}
