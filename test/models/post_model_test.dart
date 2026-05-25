import 'package:flutter_test/flutter_test.dart';
import 'package:pet_assistant/models/post_models.dart';

void main() {
  group('Post location parsing', () {
    test('parses direct posts_feed location fields', () {
      final post = Post.fromJson({
        'id': 1,
        'author_id': 2,
        'content': 'Found a friendly cat.',
        'created_at': '2026-01-01T12:00:00Z',
        'updated_at': '2026-01-01T12:00:00Z',
        'location_id': 5,
        'country_id': 10,
        'location_city': 'Karachi',
        'location_country': 'Pakistan',
        'location_country_code': 'PK',
      });

      expect(post.locationId, 5);
      expect(post.countryId, 10);
      expect(post.locationCity, 'Karachi');
      expect(post.locationCountry, 'Pakistan');
      expect(post.locationCountryCode, 'PK');
      expect(post.locationLabel, 'Karachi, Pakistan');
    });

    test('parses nested location relation fields', () {
      final post = Post.fromJson({
        'id': 1,
        'author_id': 2,
        'content': 'Found a friendly cat.',
        'created_at': '2026-01-01T12:00:00Z',
        'updated_at': '2026-01-01T12:00:00Z',
        'location_id': 5,
        'locations': {
          'city': 'Lahore',
          'country_id': 10,
          'countries': {
            'country': 'Pakistan',
            'iso2': 'PK',
          },
        },
      });

      expect(post.countryId, 10);
      expect(post.locationCity, 'Lahore');
      expect(post.locationCountry, 'Pakistan');
      expect(post.locationCountryCode, 'PK');
      expect(post.locationLabel, 'Lahore, Pakistan');
    });

    test('uses available country or city when only one exists', () {
      final countryOnlyPost = Post(
        authorId: 1,
        content: '',
        updatedAt: DateTime.utc(2026),
        locationCountry: 'Pakistan',
      );
      final cityOnlyPost = Post(
        authorId: 1,
        content: '',
        updatedAt: DateTime.utc(2026),
        locationCity: 'Karachi',
      );

      expect(countryOnlyPost.locationLabel, 'Pakistan');
      expect(cityOnlyPost.locationLabel, 'Karachi');
    });
  });
}
