import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/resources/data_state.dart';
import '../../../../core/resources/error_handler.dart';
import '../../../../models/auth_models.dart';

@visibleForTesting
List<AppUserLocation> mergeLocationSearchResults({
  required Iterable<AppUserLocation> cityMatches,
  required Iterable<AppUserLocation> countryMatches,
  required int limit,
}) {
  final mergedLocations = <AppUserLocation>[];
  final seenKeys = <String>{};

  void addLocations(Iterable<AppUserLocation> locations) {
    for (final location in locations) {
      final locationKey = locationSearchResultKey(location);
      if (!seenKeys.add(locationKey)) {
        continue;
      }

      mergedLocations.add(location);
      if (mergedLocations.length == limit) {
        break;
      }
    }
  }

  addLocations(cityMatches);

  if (mergedLocations.length < limit) {
    addLocations(countryMatches);
  }

  return mergedLocations;
}

@visibleForTesting
String locationSearchResultKey(AppUserLocation location) {
  if (location.id != null) {
    return 'id:${location.id}';
  }

  final countryKey =
      location.countryId?.toString() ?? location.country.trim().toLowerCase();
  return '$countryKey:${location.city.trim().toLowerCase()}';
}

class LocationRepository {
  final SupabaseClient _supabase;

  LocationRepository(this._supabase);

  Future<DataState<List<AppUserLocation>>> searchLocations({
    required String query,
    int limit = 50,
  }) async {
    return await ErrorHandler.onNetworkRequest<List<AppUserLocation>>(
      fetch: () async {
        final searchQuery = query.toLowerCase().trim();
        if (searchQuery.isEmpty) {
          return [];
        }

        final responses = await Future.wait<dynamic>([
          _supabase
              .from(AppConstants.locationsTable)
              .select('*, countries(*)')
              .ilike('city', '%$searchQuery%')
              .limit(limit),
          _supabase
              .from(AppConstants.countriesTable)
              .select('id')
              .ilike('country', '%$searchQuery%')
              .limit(limit),
        ]);

        final cityMatches = _mapLocations(responses[0] as List<dynamic>);
        final matchedCountryIds = _mapCountryIds(responses[1] as List<dynamic>);

        if (matchedCountryIds.isEmpty) {
          return cityMatches.take(limit).toList();
        }

        final countryLocationLimit = limit + cityMatches.length;
        final countryLocationResponse = await _supabase
            .from(AppConstants.locationsTable)
            .select('*, countries(*)')
            .inFilter('country_id', matchedCountryIds)
            .limit(countryLocationLimit);

        final countryMatches =
            _mapLocations(countryLocationResponse as List<dynamic>);

        return mergeLocationSearchResults(
          cityMatches: cityMatches,
          countryMatches: countryMatches,
          limit: limit,
        );
      },
    );
  }

  List<AppUserLocation> _mapLocations(List<dynamic> response) {
    return response
        .map((json) => AppUserLocation.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  List<int> _mapCountryIds(List<dynamic> response) {
    return response
        .map((json) => (json as Map<String, dynamic>)['id'] as int?)
        .whereType<int>()
        .toList();
  }
}
