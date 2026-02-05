import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import '../../config/router/app_router.dart';
import '../../config/theme/base.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/view_constants.dart';
import '../../core/extensions/double.dart';
import '../../core/extensions/int.dart';
import '../../models/auth_models.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/translated_text.dart';
import 'package:provider/provider.dart';

class LocationSearchScreen extends StatefulWidget {
  const LocationSearchScreen({super.key});

  @override
  State<LocationSearchScreen> createState() => _LocationSearchScreenState();
}

class _LocationSearchScreenState extends State<LocationSearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  List<AppUserLocation> _filteredLocations = [];
  List<AppUserLocation> _nearbyCities = [];
  List<AppUserLocation> _recentSearches = [];
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _loadInitialData();
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {
      final query = _searchController.text.toLowerCase().trim();
      _isSearching = query.isNotEmpty;
      if (query.isEmpty) {
        _filteredLocations = [];
      } else {
        _filteredLocations = _allLocations
            .where((location) =>
                location.city.toLowerCase().contains(query) ||
                location.country.toLowerCase().contains(query))
            .toList();
      }
    });
  }

  List<AppUserLocation> _allLocations = [];

  Future<void> _loadInitialData() async {
    _allLocations = [
      AppUserLocation(
        id: 1,
        city: 'New York',
        country: 'United States',
        countryCode: 'US',
        lat: 40.7128,
        lng: -74.0060,
      ),
      AppUserLocation(
        id: 2,
        city: 'London',
        country: 'United Kingdom',
        countryCode: 'GB',
        lat: 51.5074,
        lng: -0.1278,
      ),
      AppUserLocation(
        id: 3,
        city: 'Tokyo',
        country: 'Japan',
        countryCode: 'JP',
        lat: 35.6762,
        lng: 139.6503,
      ),
      AppUserLocation(
        id: 4,
        city: 'Paris',
        country: 'France',
        countryCode: 'FR',
        lat: 48.8566,
        lng: 2.3522,
      ),
      AppUserLocation(
        id: 5,
        city: 'Sydney',
        country: 'Australia',
        countryCode: 'AU',
        lat: -33.8688,
        lng: 151.2093,
      ),
      AppUserLocation(
        id: 6,
        city: 'Toronto',
        country: 'Canada',
        countryCode: 'CA',
        lat: 43.6532,
        lng: -79.3832,
      ),
      AppUserLocation(
        id: 7,
        city: 'Berlin',
        country: 'Germany',
        countryCode: 'DE',
        lat: 52.5200,
        lng: 13.4050,
      ),
      AppUserLocation(
        id: 8,
        city: 'Mumbai',
        country: 'India',
        countryCode: 'IN',
        lat: 19.0760,
        lng: 72.8777,
      ),
      AppUserLocation(
        id: 9,
        city: 'São Paulo',
        country: 'Brazil',
        countryCode: 'BR',
        lat: -23.5505,
        lng: -46.6333,
      ),
      AppUserLocation(
        id: 10,
        city: 'Dubai',
        country: 'United Arab Emirates',
        countryCode: 'AE',
        lat: 25.2048,
        lng: 55.2708,
      ),
      AppUserLocation(
        id: 11,
        city: 'Los Angeles',
        country: 'United States',
        countryCode: 'US',
        lat: 34.0522,
        lng: -118.2437,
      ),
      AppUserLocation(
        id: 12,
        city: 'Santa Monica',
        country: 'United States',
        countryCode: 'US',
        lat: 34.0195,
        lng: -118.4912,
      ),
      AppUserLocation(
        id: 13,
        city: 'Pasadena',
        country: 'United States',
        countryCode: 'US',
        lat: 34.1478,
        lng: -118.1445,
      ),
      AppUserLocation(
        id: 14,
        city: 'Austin',
        country: 'United States',
        countryCode: 'US',
        lat: 30.2672,
        lng: -97.7431,
      ),
      AppUserLocation(
        id: 15,
        city: 'Portland',
        country: 'United States',
        countryCode: 'US',
        lat: 45.5152,
        lng: -122.6784,
      ),
    ];

    setState(() {
      _nearbyCities = [
        _allLocations[10],
        _allLocations[11],
        _allLocations[12],
      ];
      _recentSearches = [
        _allLocations[0],
        _allLocations[13],
        _allLocations[14],
      ];
    });
  }

  void _selectLocation(AppUserLocation location) {
    if (!_recentSearches.contains(location)) {
      setState(() {
        _recentSearches.insert(0, location);
        if (_recentSearches.length > 10) {
          _recentSearches.removeLast();
        }
      });
    }
    AppRouter.pop(context, location);
  }

  void _removeRecentSearch(AppUserLocation location) {
    setState(() {
      _recentSearches.remove(location);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;

    return Scaffold(
      backgroundColor: theme.surface,
      body: SafeArea(
        child: Column(
          children: [
            CustomAppBar(
              title: ViewConstants.searchLocation,
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.paddingOf(context).bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSearchBar(theme),
                    if (!_isSearching) ...[
                      Gap(AppConstants.gap24Px.h),
                      _buildNearbyCities(theme),
                      Gap(AppConstants.gap32Px.h),
                      _buildRecentSearches(theme),
                    ] else
                      _buildSearchResults(theme),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar(BaseTheme theme) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppConstants.gap16Px.w,
        vertical: AppConstants.gap16Px.h,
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
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: Icon(
                    Icons.clear,
                    color: theme.iconColor,
                    size: 18.d,
                  ),
                  onPressed: () {
                    _searchController.clear();
                    _searchFocusNode.unfocus();
                  },
                )
              : null,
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

  Widget _buildNearbyCities(BaseTheme theme) {
    if (_nearbyCities.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: AppConstants.gap16Px.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TranslatedText(
            ViewConstants.nearbyCities,
            style: TextStyle(
              color: theme.subText,
              fontSize: AppConstants.font12Px.f,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          Gap(AppConstants.gap16Px.h),
          Column(
            spacing: AppConstants.gap24Px.h,
            children: List.generate(_nearbyCities.length, (index) {
              final location = _nearbyCities[index];
              final distances = ['2.4', '5.8', '12.1'];
              return _buildLocationItem(
                theme,
                location,
                distance: distances[index],
                showDistance: true,
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentSearches(BaseTheme theme) {
    if (_recentSearches.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: AppConstants.gap16Px.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
            spacing: AppConstants.gap8Px.h,
            children: List.generate(_recentSearches.length, (index) {
              final location = _recentSearches[index];
              return _buildRecentSearchItem(theme, location);
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchResults(BaseTheme theme) {
    if (_filteredLocations.isEmpty) {
      return Padding(
        padding: EdgeInsets.all(AppConstants.gap16Px.w),
        child: Center(
          child: TranslatedText(
            ViewConstants.noLocationsFound,
            style: TextStyle(
              color: theme.subText,
              fontSize: AppConstants.font16Px.f,
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: AppConstants.gap16Px.w),
      child: Column(
        children: List.generate(_filteredLocations.length, (index) {
          final location = _filteredLocations[index];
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
                    location.city,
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
                        fontSize: AppConstants.font11Px.f,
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
                location.city,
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
