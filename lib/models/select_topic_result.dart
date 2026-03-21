import 'package:pet_assistant/models/post_topic_model.dart';

sealed class SelectTopicResult {}

final class SelectTopicResultTopic extends SelectTopicResult {
  SelectTopicResultTopic(this.topic);
  final PostTopicModel topic;
}

final class SelectTopicResultAll extends SelectTopicResult {}
