import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pet_assistant/data/managers/local/shared_preference.dart';
import 'package:pet_assistant/data/repositories/local/theme.dart';
import 'package:pet_assistant/main.dart';
import 'package:pet_assistant/widgets/custom_bottom_bar.dart';
import 'package:pet_assistant/widgets/profile_avatar.dart';
import 'package:pet_assistant/viewmodels/providers/theme_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('profile tab renders ProfileAvatar when avatar url is provided',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final themeProvider = ThemeProvider(
      ThemeRepo(SharedPreferenceManager(preferences)),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<ThemeProvider>.value(
        value: themeProvider,
        child: MaterialApp(
          navigatorKey: navigatorKey,
          home: Scaffold(
            bottomNavigationBar: CustomBottomBar(
              currentIndex: 2,
              profileAvatarUrl: 'https://example.com/avatar.jpg',
              onTap: (_) {},
            ),
          ),
        ),
      ),
    );

    expect(find.byType(ProfileAvatar), findsOneWidget);
  });
}
