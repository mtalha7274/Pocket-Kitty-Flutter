import 'package:flutter_test/flutter_test.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/models/message_model.dart';

void main() {
  group('MessageMedia.fromDatabaseValue', () {
    test('parses legacy object media payload', () {
      final media = MessageMedia.fromDatabaseValue({
        'url': '2/123.jpg',
        'height': 360,
        'width': 540,
      });

      expect(media, isNotNull);
      expect(media!.url, '2/123.jpg');
      expect(media.height, 360);
      expect(media.width, 540);
      expect(media.type, AppConstants.mediaTypeImage);
    });

    test('parses list-based media payload', () {
      final media = MessageMedia.fromDatabaseValue([
        {
          'url': '2/123.jpg',
          'height': 360,
          'width': 540,
          'type': 'image',
        }
      ]);

      expect(media, isNotNull);
      expect(media!.url, '2/123.jpg');
      expect(media.height, 360);
      expect(media.width, 540);
      expect(media.type, AppConstants.mediaTypeImage);
    });

    test('parses raw string and full URL payloads', () {
      final relativeMedia =
          MessageMedia.fromDatabaseValue('2/1775756237946.jpg');
      final remoteMedia = MessageMedia.fromDatabaseValue(
        'https://example.com/community/posts/5/10/1.webp',
      );

      expect(relativeMedia, isNotNull);
      expect(relativeMedia!.url, '2/1775756237946.jpg');
      expect(relativeMedia.type, AppConstants.mediaTypeImage);

      expect(remoteMedia, isNotNull);
      expect(
        remoteMedia!.url,
        'https://example.com/community/posts/5/10/1.webp',
      );
      expect(remoteMedia.type, AppConstants.mediaTypeImage);
    });
  });

  test('serializes message media to list-based database shape', () {
    final media = MessageMedia(
      url: '2/123.jpg',
      height: 360,
      width: 540,
    );

    expect(
      media.toDatabaseValue(),
      [
        {
          'url': '2/123.jpg',
          'height': 360,
          'width': 540,
          'type': 'image',
        }
      ],
    );
  });
}
