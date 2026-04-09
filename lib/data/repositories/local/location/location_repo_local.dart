import 'dart:convert';

import '../../../../models/auth_models.dart';
import '../../../../core/utils/enums.dart';
import '../../../managers/local/local_storage.dart';

class LocationRepoLocal {
  final LocalStorageManager _manager;
  LocationRepoLocal(this._manager);

  final String _locationTypeKey = 'locationType';
  final String _communityLocationKey = 'communityFilterLocation';

  Future<void> saveLocationType(LocationType locationType) async {
    await _manager.setString(key: _locationTypeKey, value: locationType.name);
  }

  LocationType? getLocationType() {
    final locationType = _manager.getString(key: _locationTypeKey);
    if (locationType == null) {
      return null;
    }
    return LocationType.values.byName(locationType);
  }

  Future<void> saveCommunityLocation(AppUserLocation location) async {
    await _manager.setString(
      key: _communityLocationKey,
      value: jsonEncode(location.toStorageJson()),
    );
  }

  AppUserLocation? getCommunityLocation() {
    final rawLocation = _manager.getString(key: _communityLocationKey);
    if (rawLocation == null) {
      return null;
    }

    try {
      return AppUserLocation.fromJson(
        jsonDecode(rawLocation) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> deleteCommunityLocation() async {
    await _manager.delete(key: _communityLocationKey);
  }

  Future<void> deleteLocationType() async {
    await _manager.delete(key: _locationTypeKey);
  }
}
