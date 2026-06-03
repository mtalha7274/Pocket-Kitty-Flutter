import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pet_assistant/data/managers/local/local_storage.dart';
import 'package:pet_assistant/data/repositories/local/theme.dart';
import 'package:pet_assistant/features/fundraiser/models/fundraiser_model.dart';
import 'package:pet_assistant/features/fundraiser/widgets/fundraiser_card.dart';
import 'package:pet_assistant/features/fundraiser/widgets/fundraiser_media_image.dart';
import 'package:pet_assistant/main.dart';
import 'package:pet_assistant/viewmodels/providers/theme_provider.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('FundraiserCard renders details and opens donate sheet',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ChangeNotifierProvider<ThemeProvider>(
        create: (_) => ThemeProvider(ThemeRepo(_FakeLocalStorageManager())),
        child: MaterialApp(
          navigatorKey: navigatorKey,
          home: Scaffold(
            body: FundraiserCard(
              fundraiser: _fundraiser(),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Help Milo recover'), findsAtLeastNWidgets(1));
    expect(find.text('Ahmed Raza'), findsOneWidget);
    expect(find.text('Milo - May 20, 2026'), findsOneWidget);
    expect(find.text('Goal Rs. 10,000'), findsOneWidget);
    expect(find.text('Rs. 2,500'), findsOneWidget);
    expect(find.byType(FundraiserMediaImage), findsAtLeastNWidgets(1));
    expect(find.text('Donate Now'), findsOneWidget);

    await tester.tap(find.text('Donate Now'));
    await tester.pumpAndSettle();

    expect(find.text('Meezan Bank'), findsOneWidget);
    expect(find.text('Pocket Kitty Fundraiser'), findsOneWidget);
    expect(find.text('I Have Donated'), findsOneWidget);
  });
}

FundraiserModel _fundraiser() {
  return FundraiserModel(
    id: 'test',
    title: 'Help Milo recover',
    petName: 'Milo',
    postedBy: 'Ahmed Raza',
    description: 'Needs surgery.',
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
