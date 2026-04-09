import 'dart:io';

import 'package:firebase_remote_config/firebase_remote_config.dart';
import '../utils/helpers.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../config/app_config.dart';
import '../../injection_container.dart';
import '../constants/app_constants.dart';

class FirebaseRemoteConfigService {
  static final FirebaseRemoteConfig _remoteConfig =
      FirebaseRemoteConfig.instance;

  Future<FirebaseRemoteConfigService?> init() async {
    try {
      await _remoteConfig.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 30),
          minimumFetchInterval: const Duration(seconds: 1),
        ),
      );

      final packageInfo = sl<PackageInfo>();
      await _remoteConfig.setDefaults(AppConfig.debug
          ? {
              AppConstants.requiredMinimumVersionDebug: packageInfo.version,
              AppConstants.recommendedMinimumVersionDebug: packageInfo.version,
            }
          : Platform.isIOS
              ? {
                  AppConstants.requiredMinimumVersion: packageInfo.version,
                  AppConstants.recommendedMinimumVersion: packageInfo.version,
                }
              : {
                  AppConstants.requiredMinimumVersionAndroid:
                      packageInfo.version,
                  AppConstants.recommendedMinimumVersionAndroid:
                      packageInfo.version,
                });

      await _remoteConfig.fetchAndActivate();
    } catch (e) {
      printLog("Error in FirebaseRemoteConfigService: $e");
    }

    return this;
  }

  String getRequiredMinimumVersion() => _remoteConfig.getString(AppConfig.debug
      ? AppConstants.requiredMinimumVersionDebug
      : Platform.isIOS
          ? AppConstants.requiredMinimumVersion
          : AppConstants.requiredMinimumVersionAndroid);

  String getRecommendedMinimumVersion() =>
      _remoteConfig.getString(AppConfig.debug
          ? AppConstants.recommendedMinimumVersionDebug
          : Platform.isIOS
              ? AppConstants.recommendedMinimumVersion
              : AppConstants.recommendedMinimumVersionAndroid);
}
