import 'package:easy_localization/easy_localization.dart';
import 'package:easy_localization_loader/easy_localization_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pet_assistant/config/languages/language_config.dart';
import 'package:pet_assistant/core/constants/app_assets.dart';
import 'package:pet_assistant/data/managers/local/local_storage.dart';
import 'package:pet_assistant/data/repositories/local/theme.dart';
import 'package:pet_assistant/features/fundraiser/models/fundraiser_model.dart';
import 'package:pet_assistant/features/fundraiser/screens/fundraiser_feed_screen.dart';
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

  testWidgets('FundraiserFeedScreen hides and blocks local dummy fundraisers',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 1200);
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
                home: Scaffold(
                  body: FundraiserFeedScreen(
                    fundraisers: [
                      _fundraiser(id: '1', title: 'Milo fundraiser'),
                      _fundraiser(id: '2', title: 'Bella fundraiser'),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Milo fundraiser'), findsAtLeastNWidgets(1));
    expect(find.text('Bella fundraiser'), findsAtLeastNWidgets(1));

    await tester.tap(find.byIcon(Icons.more_horiz).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hide Fundraiser'));
    await tester.pumpAndSettle();

    expect(find.text('Milo fundraiser'), findsNothing);
    expect(find.text('Bella fundraiser'), findsAtLeastNWidgets(1));

    await tester.tap(find.byIcon(Icons.more_horiz).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Block Owner'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Block Owner').last);
    await tester.pumpAndSettle();

    expect(find.text('Bella fundraiser'), findsNothing);
    expect(find.text('No fundraisers to show'), findsOneWidget);
  });
}

FundraiserModel _fundraiser({
  required String id,
  required String title,
}) {
  return FundraiserModel(
    id: id,
    title: title,
    petName: 'Milo',
    postedBy: 'Ahmed Raza',
    description:
        'Milo needs urgent care after an accident and the family needs help.',
    goalAmount: 10000,
    raisedAmount: 2500,
    donorCount: 3,
    petImages: const ['assets/images/cat_medical_illustration.png'],
    vetProofImage: 'solid://vet-proof-test',
    bankName: 'HBL',
    accountTitle: 'Ahmed Raza',
    accountNumber: '123456',
    postedAt: DateTime(2026, 5, 20),
  );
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
