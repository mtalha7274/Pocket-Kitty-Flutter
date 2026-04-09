import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:pet_assistant/config/theme/fonts.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:pet_assistant/viewmodels/providers/theme_provider.dart';
import 'package:provider/provider.dart';

class PetAppBar extends StatelessWidget {
  final String title;
  final String? subtitle;
  final ImageProvider? avatarImage;
  final String? avatarAssetPath;
  final double? toolbarHeight;
  final bool pinned;
  final bool floating;
  final List<Widget>? actions;
  final double? progress;

  const PetAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.avatarImage,
    this.avatarAssetPath,
    this.toolbarHeight,
    this.pinned = false,
    this.floating = true,
    this.actions,
    this.progress,
  }) : assert(
          avatarImage == null || avatarAssetPath == null,
          'Cannot provide both avatarImage and avatarAssetPath',
        );

  @override
  Widget build(BuildContext context) {
    final theme = context.read<ThemeProvider>().baseTheme;
    return SliverAppBar(
      pinned: pinned,
      floating: floating,
      backgroundColor: theme.background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      titleSpacing: AppConstants.gap20Px.w,
      toolbarHeight: toolbarHeight ?? 80.h,
      flexibleSpace: Container(
        decoration: BoxDecoration(
            color: theme.surface,
            border: Border(bottom: BorderSide(color: theme.dividerColor))),
        child: Column(
          children: [
            SafeArea(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppConstants.gap20Px.w,
                  vertical: AppConstants.gap8Px.h,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 4.w,
                                height: 20.h,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(2.w),
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      theme.primary,
                                      theme.primary.withAlpha(180),
                                    ],
                                  ),
                                ),
                              ),
                              Gap(AppConstants.gap8Px.w),
                              Flexible(
                                child: Text(
                                  title,
                                  style: AppFonts.sectionTitle,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          if (subtitle != null) ...[
                            Gap(AppConstants.gap6Px.h),
                            Padding(
                              padding: EdgeInsets.only(left: 12.w),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.pets,
                                    size: 14.f,
                                    color: theme.subText.withAlpha(180),
                                  ),
                                  Gap(AppConstants.gap4Px.w),
                                  Flexible(
                                    child: Text(
                                      subtitle!,
                                      style: AppFonts.subtitle,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (avatarImage != null || avatarAssetPath != null) ...[
                      Gap(AppConstants.gap12Px.w),
                      Container(
                        width: 48.w,
                        height: 48.w,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              theme.primary.withAlpha(25),
                              theme.primary.withAlpha(10),
                            ],
                          ),
                          border: Border.all(
                            color: theme.primary.withAlpha(51),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: theme.primary.withAlpha(25),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Container(
                          margin: EdgeInsets.all(3.w),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: theme.surface,
                              width: 2,
                            ),
                            image: avatarImage != null
                                ? DecorationImage(
                                    image: avatarImage!,
                                    fit: BoxFit.cover,
                                  )
                                : avatarAssetPath != null
                                    ? DecorationImage(
                                        image: AssetImage(avatarAssetPath!),
                                        fit: BoxFit.cover,
                                      )
                                    : null,
                          ),
                        ),
                      ),
                    ],
                    if (actions != null) ...[
                      Gap(AppConstants.gap8Px.w),
                      ...actions!,
                    ],
                  ],
                ),
              ),
            ),
            if (progress != null && progress! > 0)
              LinearProgressIndicator(
                value: progress,
                backgroundColor: Colors.transparent,
                minHeight: 2.h,
                valueColor: AlwaysStoppedAnimation<Color>(theme.primary),
              ),
          ],
        ),
      ),
    );
  }
}
