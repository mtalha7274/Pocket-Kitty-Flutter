import 'package:flutter/material.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:pet_assistant/core/services/firebase_messaging_service.dart';
import 'package:pet_assistant/core/services/force_update.dart';
import 'package:pet_assistant/viewmodels/auth_view_model.dart';
import 'package:pet_assistant/views/health.dart';
import 'package:pet_assistant/views/settings_screen.dart';
import 'package:pet_assistant/widgets/custom_bottom_bar.dart';
import 'package:provider/provider.dart';
import 'community/community_feed_screen.dart';

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int _currentIndex = 0;
  late final List<Widget> _tabs = const [
    CommunityFeedScreen(),
    HealthScreen(),
    SettingsScreen(
      showBackButton: false,
      titleKey: ViewConstants.profile,
    ),
  ];

  @override
  void initState() {
    super.initState();
    FirebaseMessagingService().requestPermission();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      checkForcedUpdates();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _tabs,
      ),
      bottomNavigationBar: CustomBottomBar(
        currentIndex: _currentIndex,
        profileAvatarUrl: context.watch<AuthViewModel>().appUser?.photoUrl,
        onTap: (index) {
          if (_currentIndex == index) return;
          setState(() => _currentIndex = index);
        },
      ),
    );
  }
}
