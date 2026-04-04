import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:pet_assistant/config/app_config.dart';
import 'package:pet_assistant/config/router/app_router.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/viewmodels/providers/theme_provider.dart';
import 'package:pet_assistant/widgets/custom_app_bar.dart';
import 'package:pet_assistant/widgets/custom_button.dart';
import 'package:pet_assistant/widgets/translated_text.dart';
import 'package:provider/provider.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../core/extensions/int.dart';

class TermsPermissionScreen extends StatefulWidget {
  final VoidCallback? onAccept;
  final VoidCallback? onDecline;
  final String titleKey;
  final String descriptionKey;

  const TermsPermissionScreen({
    super.key,
    this.onAccept,
    this.onDecline,
    this.titleKey = ViewConstants.beforeYouContinue,
    this.descriptionKey = ViewConstants.termsPermissionDescription,
  });

  @override
  State<TermsPermissionScreen> createState() => _TermsPermissionScreenState();
}

class _TermsPermissionScreenState extends State<TermsPermissionScreen> {
  late final WebViewController _webViewController;
  bool _webViewLoading = true;

  @override
  void initState() {
    super.initState();
    _webViewController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (String url) {
            if (!mounted) return;
            setState(() {
              _webViewLoading = true;
            });
          },
          onPageFinished: (String url) {
            if (!mounted) return;
            setState(() {
              _webViewLoading = false;
            });
          },
          onWebResourceError: (WebResourceError error) {
            if (!mounted) return;
            setState(() {
              _webViewLoading = false;
            });
          },
        ),
      )
      ..loadRequest(Uri.parse(AppConfig.termsOfUseUrl));
  }

  void _handleAccept() {
    if (widget.onAccept != null) {
      widget.onAccept!();
      return;
    }

    AppRouter.pop(context, true);
  }

  void _handleDecline() {
    if (widget.onDecline != null) {
      widget.onDecline!();
      return;
    }

    AppRouter.pop(context, false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.read<ThemeProvider>().baseTheme;

    return Scaffold(
      backgroundColor: theme.background,
      body: SafeArea(
        child: Column(
          children: [
            CustomAppBar(
              title: ViewConstants.termsAndConditions,
              showBottomBorder: false,
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppConstants.gap16Px.w,
                vertical: AppConstants.gap16Px.h,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TranslatedText(
                    widget.titleKey,
                    style: TextStyle(
                      fontSize: AppConstants.font24Px.f,
                      fontWeight: FontWeight.w800,
                      color: theme.primaryText,
                    ),
                  ),
                  SizedBox(height: AppConstants.gap8Px.h),
                  TranslatedText(
                    widget.descriptionKey,
                    style: TextStyle(
                      fontSize: AppConstants.font14Px.f,
                      color: theme.subText,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppConstants.gap16Px.w,
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: theme.surface,
                    borderRadius: BorderRadius.circular(
                      AppConstants.radius16Px,
                    ),
                    border: Border.all(color: theme.border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      WebViewWidget(
                        controller: _webViewController,
                      ),
                      if (_webViewLoading)
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          child: LinearProgressIndicator(
                            minHeight: 3.h,
                            backgroundColor: theme.border,
                            color: theme.primary,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Gap(32.h),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppConstants.gap16Px.w,
              ),
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 160),
                opacity: _webViewLoading ? 0 : 1,
                child: IgnorePointer(
                  ignoring: _webViewLoading,
                  child: Row(
                    children: [
                      Expanded(
                        child: CustomButton(
                          text: ViewConstants.decline,
                          isSecondary: true,
                          enabled: !_webViewLoading,
                          onPressed: _handleDecline,
                        ),
                      ),
                      SizedBox(width: AppConstants.gap8Px.w),
                      Expanded(
                        child: CustomButton(
                          text: ViewConstants.accept,
                          enabled: !_webViewLoading,
                          onPressed: _handleAccept,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
