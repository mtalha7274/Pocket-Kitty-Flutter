import 'dart:io';

import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../config/app_config.dart';
import '../../injection_container.dart';
import '../constants/app_constants.dart';
import '../utils/helpers.dart';

class FirebaseRemoteConfigService {
  FirebaseRemoteConfigService._();

  static final FirebaseRemoteConfigService instance =
      FirebaseRemoteConfigService._();

  static final FirebaseRemoteConfig _remoteConfig =
      FirebaseRemoteConfig.instance;

  Future<void> init() async {
    try {
      await _remoteConfig.setConfigSettings(_remoteConfigSettings);

      final packageInfo = sl<PackageInfo>();
      final version = packageInfo.version;

      await _remoteConfig.setDefaults({
        _requiredVersionKey: version,
        _recommendedVersionKey: version,
      });

      await _remoteConfig.fetchAndActivate();
    } catch (e) {
      printLog('Error in FirebaseRemoteConfigService: $e');
    }
  }

  String getRequiredMinimumVersion() {
    return _remoteConfig.getString(_requiredVersionKey);
  }

  String getRecommendedMinimumVersion() {
    return _remoteConfig.getString(_recommendedVersionKey);
  }

  static String get _requiredVersionKey {
    if (AppConfig.debug) {
      return AppConstants.requiredMinimumVersionDebug;
    }

    if (Platform.isIOS) {
      return AppConstants.requiredMinimumVersioniOS;
    }

    return AppConstants.requiredMinimumVersionAndroid;
  }

  static String get _recommendedVersionKey {
    if (AppConfig.debug) {
      return AppConstants.recommendedMinimumVersionDebug;
    }

    if (Platform.isIOS) {
      return AppConstants.recommendedMinimumVersioniOS;
    }

    return AppConstants.recommendedMinimumVersionAndroid;
  }

  static RemoteConfigSettings get _remoteConfigSettings {
    if (AppConfig.debug) {
      return RemoteConfigSettings(
        fetchTimeout: Duration(seconds: 60),
        minimumFetchInterval: Duration(seconds: 60),
      );
    }

    return RemoteConfigSettings(
      fetchTimeout: Duration(seconds: 60),
      minimumFetchInterval: Duration(hours: 1),
    );
  }
}
