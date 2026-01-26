import 'package:flutter/cupertino.dart';
import 'package:camera/camera.dart';
import 'app_routes.dart';
import '../../views/splash.dart';
import '../../views/home.dart';
import '../../views/tasks_screen.dart';
import '../../views/search.dart';
import '../../views/settings.dart';
import '../../views/camera.dart';
import '../../views/create_pet_profile/pet_name.dart';
import '../../views/create_pet_profile/pet_health_conditions.dart';

import '../../views/create_pet_profile/pet_species.dart';
import '../../views/create_pet_profile/pet_breed.dart';
import '../../views/create_pet_profile/pet_age.dart';
import '../../views/create_pet_profile/pet_weight.dart';
import '../../views/create_pet_profile/pet_profile_created.dart';
import '../../views/auth/auth_screen.dart';
import '../../views/health.dart';
import '../../views/log_pet_weight_screen.dart';
import '../../views/community/community_feed_screen.dart';
import '../../views/community/create_post_screen.dart';
import '../../views/community/comments_screen.dart';

class AppRouter {
  static Route<dynamic> generateRoute(RouteSettings settings) {
    final routeName = settings.name;

    if (routeName == AppRoutes.splash.path) {
      return CupertinoPageRoute(
        builder: (_) => const Splash(),
        settings: settings,
      );
    } else if (routeName == AppRoutes.home.path) {
      return CupertinoPageRoute(
        builder: (_) => const Home(),
        settings: settings,
      );
    } else if (routeName == AppRoutes.tasksScreen.path) {
      return CupertinoPageRoute(
        builder: (_) => const TasksScreen(),
        settings: settings,
      );
    } else if (routeName == AppRoutes.search.path) {
      return CupertinoPageRoute(
        builder: (_) => const Search(),
        settings: settings,
      );
    } else if (routeName == AppRoutes.settings.path) {
      return CupertinoPageRoute(
        builder: (_) => const Settings(),
        settings: settings,
      );
    } else if (routeName == AppRoutes.camera.path) {
      final args = settings.arguments as Map<String, dynamic>?;
      final onImageCaptured = args?['onImageCaptured'] as Function(XFile)?;
      return CupertinoPageRoute(
        builder: (_) => CameraView(onImageCaptured: onImageCaptured),
        settings: settings,
      );
    } else if (routeName == AppRoutes.createPetProfile.path) {
      return CupertinoPageRoute(
        builder: (_) => const CreatePetProfile(),
        settings: settings,
      );
    } else if (routeName == AppRoutes.createPetProfileStep2.path) {
      return CupertinoPageRoute(
        builder: (_) => const CreatePetProfileSpecies(),
        settings: settings,
      );
    } else if (routeName == AppRoutes.createPetProfileStep3.path) {
      return CupertinoPageRoute(
        builder: (_) => const CreatePetProfileBreed(),
        settings: settings,
      );
    } else if (routeName == AppRoutes.createPetProfileStep4.path) {
      return CupertinoPageRoute(
        builder: (_) => const CreatePetProfileAge(),
        settings: settings,
      );
    } else if (routeName == AppRoutes.createPetProfileStep5.path) {
      return CupertinoPageRoute(
        builder: (_) => const CreatePetProfileWeight(),
        settings: settings,
      );
    } else if (routeName == AppRoutes.createPetProfileStep6.path) {
      return CupertinoPageRoute(
        builder: (_) => const CreatePetProfileHealthConditions(),
        settings: settings,
      );
    } else if (routeName == AppRoutes.createPetProfileStep7.path) {
      return CupertinoPageRoute(
        builder: (_) => const PetProfileCreated(),
        settings: settings,
      );
    } else if (routeName == AppRoutes.welcome.path) {
      return CupertinoPageRoute(
        builder: (_) => const AuthScreen(),
        settings: settings,
      );
    } else if (routeName == AppRoutes.health.path) {
      return CupertinoPageRoute(
        builder: (_) => const HealthScreen(),
        settings: settings,
      );
    } else if (routeName == AppRoutes.logPetWeight.path) {
      return CupertinoPageRoute(
        builder: (_) => const LogPetWeightScreen(),
        settings: settings,
      );
    } else if (routeName == AppRoutes.communityFeed.path) {
      return CupertinoPageRoute(
        builder: (_) => const CommunityFeedScreen(),
        settings: settings,
      );
    } else if (routeName == AppRoutes.createPost.path) {
      return CupertinoPageRoute(
        builder: (_) => const CreatePostScreen(),
        settings: settings,
      );
    } else if (routeName == AppRoutes.comments.path) {
      final args = settings.arguments as Map<String, dynamic>?;
      final postId = args?['postId'] as int;
      return CupertinoPageRoute(
        builder: (_) => CommentsScreen(postId: postId),
        settings: settings,
      );
    } else {
      return CupertinoPageRoute(
        builder: (_) => const Splash(),
        settings: settings,
      );
    }
  }

  static Future<T?> pushNamed<T extends Object?>(
    BuildContext context,
    String routeName, {
    Object? arguments,
  }) async {
    return await Navigator.pushNamed(
      context,
      routeName,
      arguments: arguments,
    );
  }

  static Future<T?> pushReplacementNamed<T extends Object?, TO extends Object?>(
    BuildContext context,
    String routeName, {
    Object? arguments,
    TO? result,
  }) async {
    return await Navigator.pushReplacementNamed(
      context,
      routeName,
      arguments: arguments,
      result: result,
    );
  }

  static Future<T?> pushNamedAndRemoveUntil<T extends Object?>(
    BuildContext context,
    String routeName, {
    Object? arguments,
    bool Function(Route<dynamic>)? predicate,
  }) async {
    return await Navigator.pushNamedAndRemoveUntil(
      context,
      routeName,
      predicate ?? (route) => false,
      arguments: arguments,
    );
  }

  static Future<T?> pushReplacementNamedAndRemoveUntil<T extends Object?>(
    BuildContext context,
    String routeName, {
    Object? arguments,
    bool Function(Route<dynamic>)? predicate,
  }) async {
    return await Navigator.pushNamedAndRemoveUntil(
      context,
      routeName,
      predicate ?? (route) => false,
      arguments: arguments,
    );
  }

  static void pop<T extends Object?>(BuildContext context, [T? result]) {
    Navigator.pop(context, result);
  }
}
