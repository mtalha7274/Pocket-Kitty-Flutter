import 'package:easy_localization/easy_localization.dart';
import 'package:easy_localization_loader/easy_localization_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pet_assistant/config/languages/language_config.dart';
import 'package:pet_assistant/core/constants/app_assets.dart';
import 'package:pet_assistant/data/managers/local/local_storage.dart';
import 'package:pet_assistant/data/repositories/local/theme.dart';
import 'package:pet_assistant/features/fundraiser/screens/create_fundraiser_screen.dart';
import 'package:pet_assistant/main.dart';
import 'package:pet_assistant/viewmodels/providers/theme_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets('CreateFundraiserScreen shows validation for missing inputs',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 1400);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      EasyLocalization(
        assetLoader: CsvAssetLoader(),
        path: AppAssets.translations,
        fallbackLocale: LanguageConfig.defaultLanguage.locale,
        supportedLocales: LanguageConfig.locales,
        child: ChangeNotifierProvider<ThemeProvider>(
          create: (_) => ThemeProvider(ThemeRepo(_FakeLocalStorageManager())),
          child: Builder(
            builder: (context) {
              return MaterialApp(
                navigatorKey: navigatorKey,
                localizationsDelegates: context.localizationDelegates,
                supportedLocales: context.supportedLocales,
                locale: context.locale,
                home: const CreateFundraiserScreen(),
              );
            },
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Post Fundraiser'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Post Fundraiser'));
    await tester.pump();

    expect(find.text('Fundraiser title is required'), findsOneWidget);
    expect(find.text('Pet name is required'), findsOneWidget);
    expect(find.text('Description is required'), findsOneWidget);
    expect(find.text('Amount is required'), findsOneWidget);
    expect(find.text('Add at least one pet image'), findsOneWidget);
    expect(find.text('Vet appointment proof is required'), findsOneWidget);
  });
}

class _FakeLocalStorageManager implements LocalStorageManager {
  final Map<String, String> _values = {};

  @override
  Future<void> delete({required String key}) async {
    _values.remove(key);
  }

  @override
  Future<void> deleteAll() async {
    _values.clear();
  }

  @override
  String? getString({required String key}) => _values[key];

  @override
  Future<void> setString({required String key, required String value}) async {
    _values[key] = value;
  }
}
