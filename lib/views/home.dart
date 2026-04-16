import 'package:flutter/material.dart';
import 'package:pet_assistant/core/services/firebase_messaging_service.dart';
import 'package:pet_assistant/core/services/force_update.dart';
import 'community/community_feed_screen.dart';

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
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
    return const CommunityFeedScreen();
  }
}
