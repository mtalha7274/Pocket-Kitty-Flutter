import '../core/constants/app_constants.dart';

class AppConfig {
  static final bool debug = AppConstants.debug;

// Themes
  static const String light = 'light';
  static const String dark = 'dark';
  static const String defaultTheme = light;

  // Config
  static const String fontFamily = 'Inter';

  // TODO: Add your own bundle id and apple id
  // Example: bundleId = 'com.example.app';
  // Example: appleId = '1234567890';
  static const String bundleId = 'com.thepocketkitty.app';
  static const String appleId = '6760416862';
  static const String appPlaystoreUrl =
      'https://play.google.com/store/apps/details?id=$bundleId';
  static const String appAppstoreUrl = 'https://apps.apple.com/app/id$appleId';
  // TODO: Add your own privacy policy url and terms of use url and contact us email
  static const String privacyPolicyUrl = 'https://thepocketkitty.com/#privacy';
  static const String termsOfUseUrl = 'https://thepocketkitty.com/#terms';
  static const String contactUsEmail = 'support@pocketmicros.com';
  // TODO: Update this flag after firebase setup
  // TODO: Use flutterfire cli for firebase setup and override current implementations
  static const String logPrefix = '[DEV LOG]';
}
