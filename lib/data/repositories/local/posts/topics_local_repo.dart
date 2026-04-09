import 'dart:convert';

import '../../../../core/constants/app_constants.dart';
import '../../../../models/post_topic_model.dart';
import '../../../managers/local/local_storage.dart';

class TopicsLocalRepo {
  final LocalStorageManager _manager;

  TopicsLocalRepo(this._manager);

  final String _topicsCacheKey = 'topics_cache';
  final String _topicsLastUpdatedKey = 'topics_last_updated';

  Future<void> saveTopics(List<PostTopicModel> topics) async {
    await _saveTopicList(
      key: _topicsCacheKey,
      topics: topics,
    );
    await _manager.setString(
      key: _topicsLastUpdatedKey,
      value: DateTime.now().toUtc().toIso8601String(),
    );
    await _syncRecentSelectionsWithTopics(topics);
  }

  List<PostTopicModel>? getTopics() {
    final topicsJson = _manager.getString(key: _topicsCacheKey);
    if (topicsJson == null) {
      return null;
    }

    return _decodeTopics(topicsJson);
  }

  Future<void> saveTrendingTopics(List<PostTopicModel> topics) async {
    await _saveTopicList(
      key: AppConstants.trendingTopicsCache,
      topics: topics,
    );
  }

  List<PostTopicModel> getTrendingTopics() {
    final topicsJson =
        _manager.getString(key: AppConstants.trendingTopicsCache);
    if (topicsJson == null) {
      return [];
    }

    return _decodeTopics(topicsJson);
  }

  int getTrendingTopicsVisitCount() {
    final rawValue = _manager.getString(
      key: AppConstants.trendingTopicsVisitCount,
    );
    return int.tryParse(rawValue ?? '') ?? 0;
  }

  Future<void> setTrendingTopicsVisitCount(int count) async {
    await _manager.setString(
      key: AppConstants.trendingTopicsVisitCount,
      value: count.toString(),
    );
  }

  Future<void> incrementTrendingTopicsVisitCount() async {
    await setTrendingTopicsVisitCount(getTrendingTopicsVisitCount() + 1);
  }

  Future<void> saveRecentSelection(PostTopicModel topic) async {
    final selections = getRecentSelections();
    selections.removeWhere((item) => _isSameTopic(item, topic));
    selections.insert(0, topic);

    if (selections.length > 20) {
      selections.removeRange(20, selections.length);
    }

    await _saveTopicList(
      key: AppConstants.recentTopicSelections,
      topics: selections,
    );
  }

  List<PostTopicModel> getRecentSelections() {
    final topicsJson =
        _manager.getString(key: AppConstants.recentTopicSelections);
    if (topicsJson == null) {
      return [];
    }

    return _decodeTopics(topicsJson);
  }

  Future<void> clear() async {
    await _manager.delete(key: _topicsCacheKey);
    await _manager.delete(key: _topicsLastUpdatedKey);
  }

  Future<void> _saveTopicList({
    required String key,
    required List<PostTopicModel> topics,
  }) async {
    await _manager.setString(
      key: key,
      value: jsonEncode(
        topics.map((topic) => topic.toStorageJson()).toList(),
      ),
    );
  }

  List<PostTopicModel> _decodeTopics(String topicsJson) {
    try {
      return (jsonDecode(topicsJson) as List)
          .map(
            (json) => PostTopicModel.fromJson(json as Map<String, dynamic>),
          )
          .toList();
    } catch (_) {
      return [];
    }
  }

  bool _isSameTopic(PostTopicModel lhs, PostTopicModel rhs) {
    final lhsId = lhs.id;
    final rhsId = rhs.id;
    if (lhsId != null && rhsId != null) {
      return lhsId == rhsId;
    }

    return lhs.slug == rhs.slug;
  }

  Future<void> _syncRecentSelectionsWithTopics(
    List<PostTopicModel> topics,
  ) async {
    final recentSelections = getRecentSelections();
    if (recentSelections.isEmpty) {
      return;
    }

    final topicsById = <int, PostTopicModel>{};
    final topicsBySlug = <String, PostTopicModel>{};

    for (final topic in topics) {
      final id = topic.id;
      if (id != null) {
        topicsById[id] = topic;
      }
      topicsBySlug[topic.slug] = topic;
    }

    final syncedSelections = <PostTopicModel>[];
    for (final selection in recentSelections) {
      final matchedTopic = _findTopicMatch(
        selection,
        topicsById: topicsById,
        topicsBySlug: topicsBySlug,
      );
      if (matchedTopic != null) {
        syncedSelections.add(matchedTopic);
      }
    }

    if (_topicListsMatch(recentSelections, syncedSelections)) {
      return;
    }

    await _saveTopicList(
      key: AppConstants.recentTopicSelections,
      topics: syncedSelections,
    );
  }

  PostTopicModel? _findTopicMatch(
    PostTopicModel selection, {
    required Map<int, PostTopicModel> topicsById,
    required Map<String, PostTopicModel> topicsBySlug,
  }) {
    final id = selection.id;
    if (id != null) {
      final topicById = topicsById[id];
      if (topicById != null) {
        return topicById;
      }
    }

    return topicsBySlug[selection.slug];
  }

  bool _topicListsMatch(
    List<PostTopicModel> lhs,
    List<PostTopicModel> rhs,
  ) {
    if (lhs.length != rhs.length) {
      return false;
    }

    for (var index = 0; index < lhs.length; index++) {
      if (!_topicsMatchExactly(lhs[index], rhs[index])) {
        return false;
      }
    }

    return true;
  }

  bool _topicsMatchExactly(PostTopicModel lhs, PostTopicModel rhs) {
    return lhs.id == rhs.id &&
        lhs.name == rhs.name &&
        lhs.slug == rhs.slug &&
        lhs.description == rhs.description &&
        lhs.postCount == rhs.postCount &&
        lhs.isOfficial == rhs.isOfficial &&
        lhs.createdBy == rhs.createdBy &&
        _datesMatch(lhs.createdAt, rhs.createdAt);
  }

  bool _datesMatch(DateTime? lhs, DateTime? rhs) {
    if (lhs == null || rhs == null) {
      return lhs == rhs;
    }

    return lhs.isAtSameMomentAs(rhs);
  }
}
