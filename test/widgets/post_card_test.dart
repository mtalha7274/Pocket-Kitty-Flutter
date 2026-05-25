import 'package:easy_localization/easy_localization.dart';
import 'package:easy_localization_loader/easy_localization_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pet_assistant/config/languages/language_config.dart';
import 'package:pet_assistant/core/constants/app_assets.dart';
import 'package:pet_assistant/core/utils/enums.dart';
import 'package:pet_assistant/data/managers/local/local_storage.dart';
import 'package:pet_assistant/data/repositories/local/location/location_repo_local.dart';
import 'package:pet_assistant/data/repositories/local/posts/topics_local_repo.dart';
import 'package:pet_assistant/data/repositories/local/theme.dart';
import 'package:pet_assistant/data/repositories/remote/post_topic/post_topics_repo.dart';
import 'package:pet_assistant/data/repositories/remote/posts/post_repository.dart';
import 'package:pet_assistant/data/repositories/remote/posts/user_repository.dart';
import 'package:pet_assistant/main.dart';
import 'package:pet_assistant/models/auth_models.dart';
import 'package:pet_assistant/models/post_models.dart';
import 'package:pet_assistant/viewmodels/community_feed_view_model.dart';
import 'package:pet_assistant/viewmodels/feed_video_controller.dart';
import 'package:pet_assistant/viewmodels/providers/theme_provider.dart';
import 'package:pet_assistant/widgets/community_feed_widgets/post_card.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets('PostCard renders the expected origin chips', (tester) async {
    await _pumpPostCards(
      tester,
      [
        _post(id: 1, locationCity: 'Karachi', locationCountry: 'Pakistan'),
        _post(id: 2),
        _post(id: 3, locationId: 5),
      ],
    );

    expect(
      find.byKey(const ValueKey('post_location_chip_label')),
      findsNWidgets(2),
    );
    expect(find.text('Karachi, Pakistan'), findsOneWidget);
    expect(find.text('Worldwide'), findsOneWidget);
  });
}

Future<void> _pumpPostCards(WidgetTester tester, List<Post> posts) async {
  await tester.pumpWidget(
    EasyLocalization(
      assetLoader: CsvAssetLoader(),
      path: AppAssets.translations,
      fallbackLocale: LanguageConfig.defaultLanguage.locale,
      supportedLocales: LanguageConfig.locales,
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider<ThemeProvider>(
            create: (_) => ThemeProvider(
              ThemeRepo(_FakeLocalStorageManager()),
            ),
          ),
          ChangeNotifierProvider<FeedVideoController>(
            create: (_) => FeedVideoController(),
          ),
        ],
        child: Builder(
          builder: (context) {
            return MaterialApp(
              localizationsDelegates: context.localizationDelegates,
              supportedLocales: context.supportedLocales,
              locale: context.locale,
              home: Navigator(
                key: navigatorKey,
                pages: [
                  MaterialPage<void>(
                    key: const ValueKey<String>('post_card_test_page'),
                    child: Scaffold(
                      body: Column(
                        children: [
                          for (final post in posts)
                            PostCard(
                              post: post,
                              viewModel: _communityFeedViewModel(),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
                onDidRemovePage: (page) {},
              ),
            );
          },
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Post _post({
  required int id,
  int? locationId,
  String? locationCity,
  String? locationCountry,
}) {
  final now = DateTime.now();
  return Post(
    id: id,
    authorId: 2,
    authorName: 'Alex',
    authorTier: UserTier.free,
    content: 'Found near the park.',
    createdAt: now,
    updatedAt: now,
    locationId: locationId ??
        (locationCity == null && locationCountry == null ? null : 5),
    locationCity: locationCity,
    locationCountry: locationCountry,
  );
}

CommunityFeedViewModel _communityFeedViewModel() {
  return CommunityFeedViewModel(
    _FakePostRepository(),
    _FakeUserRepository(),
    _FakeLocationRepoLocal(),
    _FakeTopicsLocalRepo(),
    _FakeTopicsRemoteRepo(),
    hydrateTopicsOnInit: false,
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

class _FakePostRepository implements PostRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeUserRepository implements UserRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeLocationRepoLocal implements LocationRepoLocal {
  @override
  AppUserLocation? getCommunityLocation() => null;

  @override
  LocationType? getLocationType() => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeTopicsLocalRepo implements TopicsLocalRepo {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeTopicsRemoteRepo implements TopicsRemoteRepo {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
