import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import '../../config/router/app_router.dart';
import '../../config/theme/base.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/view_constants.dart';
import '../../core/extensions/double.dart';
import '../../core/extensions/int.dart';
import '../../core/utils/enums.dart';
import '../../injection_container.dart';
import '../../models/auth_models.dart';
import '../../viewmodels/auth_view_model.dart';
import '../../viewmodels/community_feed_view_model.dart';
import '../../viewmodels/location_search_view_model.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/translated_text.dart';
import 'package:provider/provider.dart';

class LocationSearchScreen extends StatefulWidget {
  final CommunityFeedViewModel? communityFeedViewModel;

  const LocationSearchScreen({
    super.key,
    this.communityFeedViewModel,
  });

  @override
  State<LocationSearchScreen> createState() => _LocationSearchScreenState();
}

class _LocationSearchScreenState extends State<LocationSearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  late final LocationSearchViewModel _viewModel;
  late final AuthViewModel authViewModel;
  late final CommunityFeedViewModel communityFeedViewModel;
  Timer? _searchDebounce;
  static const Duration _searchDebounceDuration = Duration(milliseconds: 300);

  @override
  void initState() {
    super.initState();
    _viewModel = sl<LocationSearchViewModel>();
    authViewModel = context.read<AuthViewModel>();
    communityFeedViewModel =
        widget.communityFeedViewModel ?? context.read<CommunityFeedViewModel>();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text;
    _searchDebounce?.cancel();
    _viewModel.cancelOngoingSearch();

    if (query.isEmpty) {
      _viewModel.clearSearch();
    } else {
      _searchDebounce = Timer(_searchDebounceDuration, () {
        _viewModel.searchLocations(query);
      });
    }
  }

  void _selectLocation(AppUserLocation location) {
    _viewModel.addToRecentSearches(location);
    authViewModel
        .updateAppUser(authViewModel.appUser!.copyWith(location: location));
    communityFeedViewModel.setLocationType(LocationType.city);
    AppRouter.pop(context, location);
  }

  void _removeRecentSearch(AppUserLocation location) {
    _viewModel.removeRecentSearch(location);
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.read<ThemeProvider>().baseTheme;

    return ChangeNotifierProvider.value(
      value: _viewModel,
      child: Scaffold(
        backgroundColor: theme.surface,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              CustomAppBar(
                title: ViewConstants.searchLocation,
              ),
              _buildSearchBar(theme),
              Expanded(
                child: Consumer<LocationSearchViewModel>(
                  builder: (context, viewModel, child) {
                    return SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (viewModel.isLoading)
                            Center(
                              child: Padding(
                                padding: EdgeInsets.all(AppConstants.gap24Px.w),
                                child: CircularProgressIndicator(
                                  color: theme.primary,
                                ),
                              ),
                            )
                          else if (!viewModel.isSearching) ...[
                            _buildRecentSearches(theme, viewModel),
                          ] else
                            _buildSearchResults(theme, viewModel),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar(BaseTheme theme) {
    return Container(
      padding: EdgeInsets.only(
        left: AppConstants.gap16Px.w,
        right: AppConstants.gap16Px.w,
        top: AppConstants.gap16Px.h,
      ),
      child: TextField(
        controller: _searchController,
        focusNode: _searchFocusNode,
        autofocus: false,
        onTapOutside: (event) {
          FocusScope.of(context).unfocus();
        },
        decoration: InputDecoration(
          hintText: ViewConstants.searchLocationHint.tr(),
          hintStyle: TextStyle(
            color: theme.inputHint,
            fontSize: AppConstants.font14Px.f,
            fontWeight: FontWeight.w500,
          ),
          prefixIcon: Icon(
            Icons.search,
            color: theme.subText,
            size: 20.d,
          ),
          suffixIcon: Consumer<LocationSearchViewModel>(
            builder: (context, viewModel, child) {
              if (_searchController.text.isEmpty) {
                return const SizedBox.shrink();
              }
              return IconButton(
                icon: Icon(
                  Icons.clear,
                  color: theme.iconColor,
                  size: 18.d,
                ),
                onPressed: () {
                  _searchController.clear();
                  _searchFocusNode.unfocus();
                  viewModel.clearSearch();
                },
              );
            },
          ),
          filled: true,
          fillColor: theme.inputBackground,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppConstants.radius16Px),
            borderSide: BorderSide(
              color: theme.dividerColor,
              width: 1,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppConstants.radius16Px),
            borderSide: BorderSide(
              color: theme.dividerColor,
              width: 1,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppConstants.radius16Px),
            borderSide: BorderSide(
              color: theme.primary,
              width: 1,
            ),
          ),
          contentPadding: EdgeInsets.symmetric(
            horizontal: AppConstants.gap16Px.w,
            vertical: AppConstants.gap12Px.h,
          ),
          isDense: true,
        ),
        style: TextStyle(
          color: theme.primaryText,
          fontSize: AppConstants.font14Px.f,
        ),
      ),
    );
  }

  Widget _buildRecentSearches(
      BaseTheme theme, LocationSearchViewModel viewModel) {
    if (viewModel.recentSearches.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: AppConstants.gap16Px.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Gap(AppConstants.gap24Px.h),
          TranslatedText(
            ViewConstants.recentSearches,
            style: TextStyle(
              color: theme.subText,
              fontSize: AppConstants.font12Px.f,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          Gap(AppConstants.gap8Px.h),
          Column(
            spacing: AppConstants.gap4Px.h,
            children: List.generate(viewModel.recentSearches.length, (index) {
              final location = viewModel.recentSearches[index];
              return _buildRecentSearchItem(theme, location);
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchResults(
      BaseTheme theme, LocationSearchViewModel viewModel) {
    return Padding(
      padding: EdgeInsets.symmetric(
          horizontal: AppConstants.gap16Px.w, vertical: AppConstants.gap24Px.h),
      child: Column(
        children: List.generate(viewModel.filteredLocations.length, (index) {
          final location = viewModel.filteredLocations[index];
          return _buildLocationItem(theme, location);
        }),
      ),
    );
  }

  Widget _buildLocationItem(
    BaseTheme theme,
    AppUserLocation location, {
    String? distance,
    bool showDistance = false,
  }) {
    return InkWell(
      onTap: () => _selectLocation(location),
      borderRadius: BorderRadius.circular(AppConstants.radius16Px),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: AppConstants.gap12Px.w,
          vertical: AppConstants.gap12Px.h,
        ),
        child: Row(
          children: [
            Icon(
              Icons.location_on_outlined,
              color: theme.subText.withAlpha(153),
              size: 20.d,
            ),
            Gap(AppConstants.gap12Px.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "${location.city}, ${location.country}",
                    style: TextStyle(
                      color: theme.primaryText,
                      fontSize: AppConstants.font14Px.f,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (showDistance && distance != null) ...[
                    Gap(AppConstants.gap2Px.h),
                    Text(
                      tr(ViewConstants.milesAway, args: [distance]),
                      style: TextStyle(
                        color: theme.subText,
                        fontSize: AppConstants.font12Px.f,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentSearchItem(BaseTheme theme, AppUserLocation location) {
    return InkWell(
      onTap: () => _selectLocation(location),
      borderRadius: BorderRadius.circular(AppConstants.radius16Px),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: AppConstants.gap12Px.w,
        ),
        child: Row(
          children: [
            Icon(
              Icons.history,
              color: theme.subText.withAlpha(153),
              size: 20.d,
            ),
            Gap(AppConstants.gap12Px.w),
            Expanded(
              child: Text(
                "${location.city}, ${location.country}",
                style: TextStyle(
                  color: theme.primaryText,
                  fontSize: AppConstants.font14Px.f,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            IconButton(
              icon: Icon(
                Icons.close,
                color: theme.subText.withAlpha(153),
                size: 18.d,
              ),
              onPressed: () => _removeRecentSearch(location),
            ),
          ],
        ),
      ),
    );
  }
}
