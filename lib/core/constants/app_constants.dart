import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConstants {
  // Firebase
  static const String requiredMinimumVersion = 'requiredMinimumVersion';
  static const String recommendedMinimumVersion = 'recommendedMinimumVersion';
  static const String requiredMinimumVersionAndroid =
      'requiredMinimumVersionAndroid';
  static const String recommendedMinimumVersionAndroid =
      'recommendedMinimumVersionAndroid';
  static const String requiredMinimumVersionDebug =
      'requiredMinimumVersionDebug';
  static const String recommendedMinimumVersionDebug =
      'recommendedMinimumVersionDebug';

  // FontSize
  static const double font2Px = 2.0;
  static const double font4Px = 4.0;
  static const double font6Px = 6.0;
  static const double font8Px = 8.0;
  static const double font10Px = 10.0;
  static const double font12Px = 12.0;
  static const double font14Px = 14.0;
  static const double font16Px = 16.0;
  static const double font18Px = 18.0;
  static const double font20Px = 20.0;
  static const double font22Px = 22.0;
  static const double font24Px = 24.0;
  static const double font32Px = 32.0;
  static const double font72Px = 72.0;

  // Gap
  static const double gap0Px = 0.0;
  static const double gap2Px = 2.0;
  static const double gap4Px = 4.0;
  static const double gap6Px = 6.0;
  static const double gap8Px = 8.0;
  static const double gap10Px = 10.0;
  static const double gap12Px = 12.0;
  static const double gap14Px = 14.0;
  static const double gap16Px = 16.0;
  static const double gap18Px = 18.0;
  static const double gap20Px = 20.0;
  static const double gap22Px = 22.0;
  static const double gap24Px = 24.0;
  static const double gap32Px = 32.0;

  // Local Storage keys
  static const String theme = 'theme';
  static const String language = 'language';
  static const String skippedVersion = 'skippedVersion';
  static const String recentLocationSearches = 'recentLocationSearches';

  // App Links
  static const String countryUrl = "http://ip-api.com";
  static const String emailScheme = 'mailto';

  // .env
  static final bool debug = dotenv.env['DEBUG'] == 'true';
  static final String? supabaseUrl = dotenv.env['SUPABASE_URL'];
  static final String? supabaseAnonKey = dotenv.env['SUPABASE_ANON_KEY'];

  // Border Radius
  static const double radius10Px = 10.0;
  static const double radius12Px = 12.0;
  static const double radius16Px = 16.0;
  static const double radius24Px = 24.0;
  static const double radiusMax = 999.0;

  // Supabase Tables
  static const String usersTable = 'users';
  static const String postsTable = 'posts';
  static const String postCommentsTable = 'post_comments';
  static const String postLikesTable = 'post_likes';
  static const String commentLikesTable = 'comment_likes';
  static const String locationsTable = 'locations';
  static const String notificationsTable = 'notifications';
  static const String devicesTable = 'devices';

  // Supabase Views
  static const String postsFeedView = 'posts_feed';
  static const String postCommentsView = 'comments_view';
  static const String notificationsView = 'notifications_view';

  // Supabase Storage
  static const String communityStorageBucket = 'community';

  // Other Constants
}
