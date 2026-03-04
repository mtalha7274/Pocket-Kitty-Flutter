import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:pet_assistant/config/config.dart';
import 'package:pet_assistant/config/router/app_router.dart';
import 'package:pet_assistant/core/utils/helpers.dart';
import 'package:pet_assistant/views/auth/auth_screen.dart';
import 'package:pet_assistant/views/auth/personal_detail_screen.dart';
import 'package:pet_assistant/widgets/popups/native_popup.dart';
import 'package:pet_assistant/config/theme/base.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:pet_assistant/viewmodels/auth_view_model.dart';
import 'package:pet_assistant/viewmodels/notifications_view_model.dart';
import 'package:pet_assistant/viewmodels/providers/theme_provider.dart';
import 'package:pet_assistant/widgets/custom_app_bar.dart';
import 'package:pet_assistant/widgets/translated_text.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;
    final authViewModel = context.watch<AuthViewModel>();
    return Scaffold(
      backgroundColor: theme.background,
      body: SafeArea(
        child: Column(
          children: [
            const CustomAppBar(
              title: ViewConstants.settings,
              showBottomBorder: false,
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: AppConstants.gap16Px.w,
                  vertical: AppConstants.gap16Px.h,
                ),
                child: Column(
                  children: [
                    _buildProfileSection(context, theme, authViewModel),
                    SizedBox(height: AppConstants.gap16Px.h),
                    _buildLegalSection(context, theme),
                    SizedBox(height: AppConstants.gap16Px.h),
                    _buildDangerSection(context, theme, authViewModel),
                  ],
                ),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildProfileSection(
      BuildContext context, BaseTheme theme, AuthViewModel authViewModel) {
    final appUser = authViewModel.appUser;
    final name = appUser?.name ?? ViewConstants.unknown.tr();
    final subtext = appUser?.email ?? '';
    final photoUrl = appUser?.photoUrl;
    final initials = name
        .split(' ')
        .map((n) => n.isNotEmpty ? n[0].toUpperCase() : '')
        .take(2)
        .join();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16.w),
        onTap: () => AppRouter.push(
          context,
          const PersonalDetailScreen(isEditMode: true),
        ),
        child: Container(
          padding: EdgeInsets.all(AppConstants.gap16Px.w),
          decoration: BoxDecoration(
            color: theme.surface,
            borderRadius: BorderRadius.circular(16.w),
            boxShadow: [
              BoxShadow(
                color: theme.overlay.withAlpha(10),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              ClipOval(
                child: photoUrl != null && photoUrl.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: photoUrl,
                        width: 64.w,
                        height: 64.w,
                        fit: BoxFit.cover,
                        filterQuality: FilterQuality.none,
                        placeholder: (context, url) => Container(
                          width: 64.w,
                          height: 64.w,
                          color: theme.dividerColor,
                          child: Center(
                            child: Text(
                              initials,
                              style: TextStyle(
                                color: theme.primaryText,
                                fontWeight: FontWeight.bold,
                                fontSize: AppConstants.font18Px.f,
                              ),
                            ),
                          ),
                        ),
                        errorWidget: (context, url, error) => Container(
                          width: 64.w,
                          height: 64.w,
                          color: theme.dividerColor,
                          child: Center(
                            child: Text(
                              initials,
                              style: TextStyle(
                                color: theme.primaryText,
                                fontWeight: FontWeight.bold,
                                fontSize: AppConstants.font18Px.f,
                              ),
                            ),
                          ),
                        ),
                      )
                    : Container(
                        width: 64.w,
                        height: 64.w,
                        decoration: BoxDecoration(
                          color: theme.dividerColor,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            initials,
                            style: TextStyle(
                              color: theme.primaryText,
                              fontWeight: FontWeight.bold,
                              fontSize: AppConstants.font18Px.f,
                            ),
                          ),
                        ),
                      ),
              ),
              SizedBox(width: AppConstants.gap16Px.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        fontSize: AppConstants.font18Px.f,
                        fontWeight: FontWeight.bold,
                        color: theme.primaryText,
                      ),
                    ),
                    if (subtext.isNotEmpty)
                      Text(
                        subtext,
                        style: TextStyle(
                          fontSize: AppConstants.font14Px.f,
                          color: theme.subText,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                  ],
                ),
              ),
              Container(
                width: 36.w,
                height: 36.w,
                decoration: BoxDecoration(
                  color: theme.inputBackground,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.edit_outlined,
                  size: 18.d,
                  color: theme.primaryText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLegalSection(BuildContext context, BaseTheme theme) {
    return Container(
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(16.w),
        boxShadow: [
          BoxShadow(
            color: theme.overlay.withAlpha(10),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildSettingsItem(
            theme,
            icon: Icons.policy_outlined,
            titleKey: ViewConstants.privacyPolicy,
            showBorder: true,
            onTap: () => openUrl(Config.privacyPolicyUrl),
          ),
          _buildSettingsItem(
            theme,
            icon: Icons.gavel_outlined,
            titleKey: ViewConstants.termsAndConditions,
            showBorder: true,
            onTap: () => openUrl(Config.termsOfUseUrl),
          ),
          _buildSettingsItem(
            theme,
            icon: Icons.support_agent_outlined,
            titleKey: ViewConstants.contactUs,
            showBorder: true,
            onTap: contactUs,
          ),
          _buildSettingsItem(
            theme,
            icon: Icons.share_outlined,
            titleKey: ViewConstants.shareApp,
            showBorder: true,
            onTap: () => _shareApp(context),
          ),
          _buildSettingsItem(
            theme,
            icon: Icons.star_border_outlined,
            titleKey: ViewConstants.rateApp,
            showBorder: false,
            onTap: _rateApp,
          ),
        ],
      ),
    );
  }

  void _shareApp(BuildContext context) async {
    final url =
        Platform.isAndroid ? Config.appPlaystoreUrl : Config.appAppstoreUrl;
    Share.shareUri(
      Uri.parse(url),
      sharePositionOrigin: Rect.fromLTWH(0, 0, MediaQuery.sizeOf(context).width,
          MediaQuery.sizeOf(context).height / 2),
    );
  }

  void _rateApp() async {
    try {
      final inAppReview = InAppReview.instance;
      inAppReview.openStoreListing(appStoreId: Config.appleId);
    } catch (e) {
      printLog(e.toString());
    }
  }

  Widget _buildDangerSection(
      BuildContext context, BaseTheme theme, AuthViewModel authViewModel) {
    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            color: theme.surface,
            borderRadius: BorderRadius.circular(16.w),
            boxShadow: [
              BoxShadow(
                color: theme.overlay.withAlpha(10),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              _buildActionItem(
                theme,
                icon: Icons.logout_outlined,
                titleKey: ViewConstants.logout,
                color: theme.primary,
                onTap: () => _showLogoutConfirmation(context, authViewModel),
              ),
              Container(
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: theme.dividerColor, width: 1.0),
                  ),
                ),
                child: _buildActionItem(
                  theme,
                  icon: Icons.delete_outline,
                  titleKey: ViewConstants.deleteAccount,
                  color: theme.critical,
                  onTap: () =>
                      _showDeleteAccountConfirmation(context, authViewModel),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showDeleteAccountConfirmation(
      BuildContext context, AuthViewModel authViewModel) {
    showNativePopup(
      context,
      title: ViewConstants.deleteAccount,
      description: ViewConstants.deleteAccountConfirmDescription,
      secondaryActionTitle: ViewConstants.cancel,
      primaryActionTitle: ViewConstants.deleteAccount,
      secondaryAction: () {},
      primaryAction: () {
        if (context.mounted) {
          context.read<NotificationsViewModel>().stopUnreadBadgeWorker();
          AppRouter.pushAndRemoveUntil(context, const AuthScreen(),
              predicate: (route) => false);
        }
        authViewModel.deleteAccount();
      },
    );
  }

  void _showLogoutConfirmation(
      BuildContext context, AuthViewModel authViewModel) {
    showNativePopup(
      context,
      title: ViewConstants.logout,
      description: ViewConstants.logoutConfirmDescription,
      secondaryActionTitle: ViewConstants.cancel,
      primaryActionTitle: ViewConstants.logout,
      secondaryAction: () {},
      primaryAction: () {
        if (context.mounted) {
          context.read<NotificationsViewModel>().stopUnreadBadgeWorker();
          AppRouter.pushAndRemoveUntil(context, const AuthScreen(),
              predicate: (route) => false);
        }
        authViewModel.signOut();
      },
    );
  }

  Widget _buildSettingsItem(
    BaseTheme theme, {
    required IconData icon,
    required String titleKey,
    required bool showBorder,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(AppConstants.gap16Px.w),
        decoration: BoxDecoration(
          border: showBorder
              ? Border(
                  bottom: BorderSide(
                    color: theme.dividerColor,
                    width: 1.0,
                  ),
                )
              : null,
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: theme.subText,
              size: 24.d,
            ),
            SizedBox(width: AppConstants.gap16Px.w),
            Expanded(
              child: TranslatedText(
                titleKey,
                style: TextStyle(
                  fontSize: AppConstants.font16Px.f,
                  color: theme.primaryText,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: theme.subText,
              size: 24.d,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionItem(
    BaseTheme theme, {
    required IconData icon,
    required String titleKey,
    required Color color,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(AppConstants.gap16Px.w),
        child: Row(
          children: [
            Icon(
              icon,
              color: color,
              size: 24.d,
            ),
            SizedBox(width: AppConstants.gap16Px.w),
            Expanded(
              child: TranslatedText(
                titleKey,
                style: TextStyle(
                  fontSize: AppConstants.font16Px.f,
                  color: color,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
