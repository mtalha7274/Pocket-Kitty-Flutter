import 'dart:convert';

import '../../../../models/post_topic_model.dart';
import '../../../managers/local/local_storage.dart';

class TopicsLocalRepo {
  final LocalStorageManager _manager;

  TopicsLocalRepo(this._manager);

  final String _topicsCacheKey = 'topics_cache';
  final String _topicsLastUpdatedKey = 'topics_last_updated';

  Future<void> saveTopics(List<PostTopicModel> topics) async {
    await _manager.setString(
      key: _topicsCacheKey,
      value: jsonEncode(
        topics.map((topic) => topic.toStorageJson()).toList(),
      ),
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

    return (jsonDecode(topicsJson) as List)
        .map((json) => PostTopicModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<void> clear() async {
    await _manager.delete(key: _topicsCacheKey);
    await _manager.delete(key: _topicsLastUpdatedKey);
  }
}
