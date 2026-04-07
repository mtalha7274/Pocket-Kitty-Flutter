import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:pet_assistant/widgets/custom_drag_handle.dart';
import '../../config/router/app_router.dart';
import '../../config/theme/base.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/view_constants.dart';
import '../../core/extensions/double.dart';
import '../../core/extensions/int.dart';
import '../../core/utils/enums.dart';
import '../../models/auth_models.dart';
import '../../viewmodels/community_feed_view_model.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../../widgets/translated_text.dart';
import 'package:provider/provider.dart';
import '../community/location_search_screen.dart';

class LocationTypeSelectionSheet extends StatelessWidget {
  final CommunityFeedViewModel? communityFeedViewModel;

  const LocationTypeSelectionSheet({
    super.key,
    this.communityFeedViewModel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.read<ThemeProvider>().baseTheme;
    final viewModel =
        communityFeedViewModel ?? Provider.of<CommunityFeedViewModel>(context);

    return AnimatedBuilder(
      animation: viewModel,
      builder: (context, child) {
        final location = viewModel.selectedCommunityLocation;

        return Container(
          decoration: BoxDecoration(
            color: theme.surface,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(AppConstants.radius24Px),
              topRight: Radius.circular(AppConstants.radius24Px),
            ),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CustomDragHandle(),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppConstants.gap24Px.w,
                    vertical: AppConstants.gap16Px.h,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TranslatedText(
                        ViewConstants.searchLocation,
                        style: TextStyle(
                          fontSize: AppConstants.font20Px.f,
                          fontWeight: FontWeight.bold,
                          color: theme.primaryText,
                        ),
                      ),
                      Gap(AppConstants.gap4Px.h),
                      TranslatedText(
                        ViewConstants.selectLocationSubtitle,
                        style: TextStyle(
                          fontSize: AppConstants.font14Px.f,
                          color: theme.subText,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding:
                      EdgeInsets.symmetric(horizontal: AppConstants.gap8Px.w),
                  child: Column(
                    children: [
                      if (location != null) ...[
                        _buildLocationOption(
                          context: context,
                          theme: theme,
                          icon: Icons.location_on,
                          title: location.city,
                          subtitle: ViewConstants.currentCity,
                          isSelected:
                              viewModel.locationType == LocationType.city,
                          onTap: () {
                            if (viewModel.locationType != LocationType.city) {
                              viewModel.setLocationType(LocationType.city);
                            }
                            AppRouter.pop(context);
                          },
                        ),
                        _buildLocationOption(
                          context: context,
                          theme: theme,
                          icon: Icons.public,
                          title: location.country,
                          subtitle: ViewConstants.currentCountry,
                          isSelected:
                              viewModel.locationType == LocationType.country,
                          onTap: () {
                            if (viewModel.locationType !=
                                LocationType.country) {
                              viewModel.setLocationType(LocationType.country);
                            }
                            AppRouter.pop(context);
                          },
                        ),
                      ],
                      _buildLocationOption(
                        context: context,
                        theme: theme,
                        icon: Icons.language,
                        title: ViewConstants.worldwide,
                        subtitle: ViewConstants.allPetStories,
                        isSelected:
                            viewModel.locationType == LocationType.worldwide ||
                                location == null,
                        onTap: () {
                          if (viewModel.locationType !=
                              LocationType.worldwide) {
                            viewModel.setLocationType(LocationType.worldwide);
                          }
                          AppRouter.pop(context);
                        },
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: AppConstants.gap16Px.h,
                        ),
                        child: Divider(
                          height: 1,
                          thickness: 1,
                          color: theme.dividerColor.withAlpha(102),
                          indent: AppConstants.gap16Px.w,
                          endIndent: AppConstants.gap16Px.w,
                        ),
                      ),
                      _buildLocationOption(
                        context: context,
                        theme: theme,
                        icon: Icons.search,
                        title: ViewConstants.changeLocation,
                        subtitle: ViewConstants.searchForNewCity,
                        isSelected: false,
                        showChevron: true,
                        onTap: () async {
                          final result = await AppRouter.push<AppUserLocation>(
                            context,
                            LocationSearchScreen(
                              communityFeedViewModel: viewModel,
                              mode: LocationSearchMode.filter,
                            ),
                            transition: RouteTransition.bottomUp,
                          );
                          if (result != null && context.mounted) {
                            AppRouter.pop(context);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildLocationOption({
    required BuildContext context,
    required BaseTheme theme,
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isSelected,
    required VoidCallback onTap,
    bool showChevron = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppConstants.radius16Px),
      child: Container(
        padding: EdgeInsets.symmetric(
            horizontal: AppConstants.gap16Px.w,
            vertical: AppConstants.gap16Px.h),
        child: Row(
          children: [
            Container(
              width: 40.w,
              height: 40.h,
              decoration: BoxDecoration(
                color: isSelected
                    ? theme.primary.withAlpha(26)
                    : theme.dividerColor.withAlpha(77),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: isSelected ? theme.primary : theme.subText,
                size: 20.d,
              ),
            ),
            Gap(AppConstants.gap16Px.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TranslatedText(
                    title,
                    style: TextStyle(
                      fontSize: AppConstants.font14Px.f,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.w600,
                      color: isSelected ? theme.primary : theme.primaryText,
                    ),
                  ),
                  Gap(AppConstants.gap2Px.h),
                  TranslatedText(
                    subtitle,
                    style: TextStyle(
                      fontSize: AppConstants.font12Px.f,
                      fontWeight: FontWeight.w500,
                      color: isSelected ? theme.primary : theme.subText,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(
                Icons.check,
                color: theme.primary,
                size: 24.d,
              )
            else if (showChevron)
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
}
