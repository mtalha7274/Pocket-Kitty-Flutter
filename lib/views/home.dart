import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pet_assistant/core/services/firebase_messaging_service.dart';
import 'package:pet_assistant/views/tasks_screen.dart';
import 'package:pet_assistant/widgets/custom_bottom_bar.dart';
import 'package:pet_assistant/injection_container.dart';
import 'package:pet_assistant/viewmodels/community_feed_view_model.dart';
import 'community/community_feed_screen.dart';
import 'health.dart';

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int _currentIndex = 0;
  late final CommunityFeedViewModel _communityFeedViewModel;

  @override
  void initState() {
    super.initState();
    _communityFeedViewModel = sl<CommunityFeedViewModel>();
    FirebaseMessagingService().requestPermission();
  }

  List<Widget> get _pages => [
        ChangeNotifierProvider.value(
          value: _communityFeedViewModel,
          child: const CommunityFeedScreen(),
        ),
        const HealthScreen(),
        const TasksScreen(),
        const Placeholder(),
        const Placeholder(),
      ];

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _communityFeedViewModel,
      child: const CommunityFeedScreen(),
    );
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: CustomBottomBar(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
      ),
    );
  }
}
