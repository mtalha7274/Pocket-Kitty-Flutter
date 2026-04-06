import 'package:flutter_test/flutter_test.dart';
import 'package:pet_assistant/data/managers/local/local_storage.dart';
import 'package:pet_assistant/data/repositories/local/posts/topics_local_repo.dart';
import 'package:pet_assistant/models/post_topic_model.dart';

void main() {
  group('TopicsLocalRepo.saveTopics', () {
    test(
      'removes missing recent topics and refreshes stored topic details',
      () async {
        final storage = _FakeLocalStorageManager();
        final repo = TopicsLocalRepo(storage);

        final oldCats = _topic(
          id: 1,
          name: 'Cats',
          slug: 'cats',
          postCount: 2,
        );
        final oldBirds = _topic(
          id: 2,
          name: 'Birds',
          slug: 'birds',
          postCount: 1,
        );
        final deletedTopic = _topic(
          id: 3,
          name: 'Lizards',
          slug: 'lizards',
          postCount: 4,
        );

        await repo.saveRecentSelection(oldCats);
        await repo.saveRecentSelection(deletedTopic);
        await repo.saveRecentSelection(oldBirds);

        final refreshedCats = _topic(
          id: 1,
          name: 'Cats',
          slug: 'cats',
          postCount: 11,
        );
        final refreshedBirds = _topic(
          id: 2,
          name: 'Birds',
          slug: 'birds',
          postCount: 8,
        );

        await repo.saveTopics([
          refreshedCats,
          refreshedBirds,
        ]);

        final recentSelections = repo.getRecentSelections();

        expect(recentSelections, hasLength(2));
        expect(recentSelections[0].id, refreshedBirds.id);
        expect(recentSelections[0].postCount, refreshedBirds.postCount);
        expect(recentSelections[1].id, refreshedCats.id);
        expect(recentSelections[1].postCount, refreshedCats.postCount);
        expect(recentSelections.any((topic) => topic.slug == 'lizards'), false);
      },
    );

    test('keeps recent topics untouched when no recents are stored', () async {
      final storage = _FakeLocalStorageManager();
      final repo = TopicsLocalRepo(storage);

      await repo.saveTopics([
        _topic(
          id: 1,
          name: 'Cats',
          slug: 'cats',
          postCount: 11,
        ),
      ]);

      expect(repo.getRecentSelections(), isEmpty);
    });
  });
}

PostTopicModel _topic({
  required int id,
  required String name,
  required String slug,
  required int postCount,
}) {
  return PostTopicModel(
    id: id,
    name: name,
    slug: slug,
    postCount: postCount,
    createdAt: DateTime.utc(2025, 1, 1),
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
  String? getString({required String key}) {
    return _values[key];
  }

  @override
  Future<void> setString({required String key, required String value}) async {
    _values[key] = value;
  }
}
