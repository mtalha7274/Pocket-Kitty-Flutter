import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/resources/data_state.dart';
import '../../../../core/resources/error_handler.dart';
import '../../../../models/auth_models.dart';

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

        final response = await _supabase
            .from(AppConstants.locationsTable)
            .select('*, countries(*)')
            .ilike('city', '%$searchQuery%')
            .limit(limit);

        final List<AppUserLocation> locations = (response as List)
            .map((json) =>
                AppUserLocation.fromJson(json as Map<String, dynamic>))
            .toList();
        return locations;
      },
    );
  }
}
