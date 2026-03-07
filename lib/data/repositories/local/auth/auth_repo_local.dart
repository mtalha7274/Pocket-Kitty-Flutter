import 'dart:convert';

import '../../../../models/auth_models.dart';
import '../../../managers/local/local_storage.dart';

class AuthRepoLocal {
  final LocalStorageManager _manager;
  AuthRepoLocal(this._manager);

  final String _userKey = 'app_user';

  Future<void> saveUser(AppUser user) async {
    await _manager.setString(
        key: _userKey, value: jsonEncode(user.toStorageJson()));
  }

  AppUser? getUser() {
    final userJson = _manager.getString(key: _userKey);
    if (userJson == null) {
      return null;
    }
    return AppUser.fromJson(
        jsonDecode(userJson) as Map<String, dynamic>);
  }

  Future<void> deleteUser() async {
    await _manager.delete(key: _userKey);
  }
}
