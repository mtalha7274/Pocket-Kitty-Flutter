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
}
