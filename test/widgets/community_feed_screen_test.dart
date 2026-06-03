import 'package:easy_localization/easy_localization.dart';
import 'package:easy_localization_loader/easy_localization_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pet_assistant/config/languages/language_config.dart';
import 'package:pet_assistant/core/constants/app_assets.dart';
import 'package:pet_assistant/core/resources/data_state.dart';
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
import 'package:pet_assistant/models/post_topic_model.dart';
import 'package:pet_assistant/viewmodels/auth_view_model.dart';
import 'package:pet_assistant/viewmodels/community_feed_view_model.dart';
import 'package:pet_assistant/viewmodels/conversations_view_model.dart';
import 'package:pet_assistant/viewmodels/feed_video_controller.dart';
import 'package:pet_assistant/viewmodels/notifications_view_model.dart';
import 'package:pet_assistant/viewmodels/providers/theme_provider.dart';
import 'package:pet_assistant/views/community/community_feed_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets('CommunityFeedScreen header pumps without render overflow',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(402, 874);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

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
            ChangeNotifierProvider<FeedVideoController>.value(
              value: _FakeFeedVideoController(),
            ),
            ChangeNotifierProvider<AuthViewModel>.value(
              value: _FakeAuthViewModel(),
            ),
            ChangeNotifierProvider<NotificationsViewModel>.value(
              value: _FakeNotificationsViewModel(),
            ),
            ChangeNotifierProvider<ConversationsViewModel>.value(
              value: _FakeConversationsViewModel(),
            ),
            ChangeNotifierProvider<CommunityFeedViewModel>(
              create: (_) => CommunityFeedViewModel(
                _FakePostRepository(),
                _FakeUserRepository(),
                _FakeLocationRepoLocal(),
                _FakeTopicsLocalRepo(),
                _FakeTopicsRemoteRepo(),
                hydrateTopicsOnInit: false,
              ),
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
                  pages: const [
                    MaterialPage<void>(
                      key: ValueKey<String>('community_feed_test_page'),
                      child: CommunityFeedScreen(),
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

    expect(tester.takeException(), isNull);
    expect(find.byType(CommunityFeedScreen), findsOneWidget);
    expect(find.text('Feed'), findsOneWidget);
    expect(find.text('Fundraiser'), findsOneWidget);

    await tester.tap(find.text('Fundraiser'));
    await tester.pumpAndSettle();

    expect(
      find.text('Help Milo walk again after emergency surgery'),
      findsAtLeastNWidgets(1),
    );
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

class _FakeAuthViewModel extends ChangeNotifier implements AuthViewModel {
  @override
  AppUser? get appUser => null;

  @override
  LoadingState get authLoadingState => LoadingState.idle;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeNotificationsViewModel extends ChangeNotifier
    implements NotificationsViewModel {
  @override
  bool get hasUnreadBadge => false;

  @override
  String get unreadBadgeLabel => '0';

  @override
  Future<void> startUnreadBadgeWorker() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeFeedVideoController extends ChangeNotifier
    implements FeedVideoController {
  @override
  void pauseAll() {}

  @override
  void resumeEvaluation() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeConversationsViewModel extends ChangeNotifier
    implements ConversationsViewModel {
  @override
  bool get hasUnreadMessages => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakePostRepository implements PostRepository {
  @override
  Future<DataState<List<Post>>> getPosts({
    required int limit,
    DateTime? lastCreatedAt,
    int? topicId,
    String? topicSlug,
    int? authorId,
    int? cityId,
    int? countryId,
  }) async {
    return const DataSuccess<List<Post>>([]);
  }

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
  List<PostTopicModel>? getTopics() => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeTopicsRemoteRepo implements TopicsRemoteRepo {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
