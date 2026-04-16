import 'package:flutter_test/flutter_test.dart';
import 'package:pet_assistant/data/repositories/remote/location/location_repository.dart';
import 'package:pet_assistant/models/auth_models.dart';

void main() {
  group('mergeLocationSearchResults', () {
    test('keeps direct city matches when the query matches a city name', () {
      final karachi = _location(
        id: 1,
        city: 'Karachi',
        country: 'Pakistan',
        countryId: 10,
      );
      final lahore = _location(
        id: 2,
        city: 'Lahore',
        country: 'Pakistan',
        countryId: 10,
      );

      final merged = mergeLocationSearchResults(
        cityMatches: [karachi, lahore],
        countryMatches: const [],
        limit: 50,
      );

      expect(
        merged.map((location) => location.city).toList(),
        ['Karachi', 'Lahore'],
      );
    });

    test('returns city-backed rows when the query matches a country name', () {
      final karachi = _location(
        id: 1,
        city: 'Karachi',
        country: 'Pakistan',
        countryId: 10,
      );
      final lahore = _location(
        id: 2,
        city: 'Lahore',
        country: 'Pakistan',
        countryId: 10,
      );

      final merged = mergeLocationSearchResults(
        cityMatches: const [],
        countryMatches: [karachi, lahore],
        limit: 50,
      );

      expect(
        merged.map((location) => '${location.city}, ${location.country}'),
        ['Karachi, Pakistan', 'Lahore, Pakistan'],
      );
    });

    test('removes duplicate locations when city and country matches overlap',
        () {
      final karachi = _location(
        id: 1,
        city: 'Karachi',
        country: 'Pakistan',
        countryId: 10,
      );
      final lahore = _location(
        id: 2,
        city: 'Lahore',
        country: 'Pakistan',
        countryId: 10,
      );

      final merged = mergeLocationSearchResults(
        cityMatches: [karachi],
        countryMatches: [karachi, lahore],
        limit: 50,
      );

      expect(
        merged.map((location) => location.id).toList(),
        [1, 2],
      );
    });

    test('uses the fallback key when a location id is missing', () {
      final karachiFromCityMatch = _location(
        city: 'Karachi',
        country: 'Pakistan',
        countryId: 10,
      );
      final karachiFromCountryMatch = _location(
        city: 'Karachi',
        country: 'Pakistan',
        countryId: 10,
      );

      final merged = mergeLocationSearchResults(
        cityMatches: [karachiFromCityMatch],
        countryMatches: [karachiFromCountryMatch],
        limit: 50,
      );

      expect(merged, hasLength(1));
      expect(locationSearchResultKey(merged.single), '10:karachi');
    });

    test('applies the limit after merging and deduplicating', () {
      final cityMatches = [
        _location(id: 1, city: 'Karachi', country: 'Pakistan', countryId: 10),
        _location(id: 2, city: 'Lahore', country: 'Pakistan', countryId: 10),
      ];
      final countryMatches = [
        _location(id: 2, city: 'Lahore', country: 'Pakistan', countryId: 10),
        _location(id: 3, city: 'Islamabad', country: 'Pakistan', countryId: 10),
      ];

      final merged = mergeLocationSearchResults(
        cityMatches: cityMatches,
        countryMatches: countryMatches,
        limit: 2,
      );

      expect(
        merged.map((location) => location.city).toList(),
        ['Karachi', 'Lahore'],
      );
    });
  });
}

AppUserLocation _location({
  int? id,
  required String city,
  required String country,
  required int countryId,
}) {
  return AppUserLocation(
    id: id,
    city: city,
    country: country,
    countryCode: 'PK',
    countryId: countryId,
  );
}
