import '../../../../core/utils/enums.dart';
import '../../../managers/local/local_storage.dart';

class LocationRepoLocal {
  final LocalStorageManager _manager;
  LocationRepoLocal(this._manager);

  final String _locationTypeKey = 'locationType';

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

  Future<void> deleteLocationType() async {
    await _manager.delete(key: _locationTypeKey);
  }
}
