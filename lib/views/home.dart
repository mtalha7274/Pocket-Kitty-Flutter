import 'package:flutter/material.dart';
import 'package:pet_assistant/views/tasks_screen.dart';
import 'package:pet_assistant/widgets/custom_bottom_bar.dart';
import '../config/config.dart';
import '../core/services/force_update.dart';
import 'community/community_feed_screen.dart';
import 'health.dart';
import '../core/utils/ui.dart';
import '../widgets/sheets/quick_actions_sheet.dart';

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int _currentIndex = 0;

  final List<Widget> _pages = const [
    CommunityFeedScreen(),
    HealthScreen(),
    TasksScreen(),
    Placeholder(),
  ];

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((timestamp) {
      if (Config.firebaseEnabled) {
        checkForcedUpdates();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: CustomBottomBar(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
        onFabTap: () {
          showModalSheet(
            context: context,
            content: const QuickActionsSheet(),
          );
        },
      ),
    );
  }
}
