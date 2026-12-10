import 'package:flutter_test/flutter_test.dart';
import 'package:tripmateai/explore.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const places = [
    IndiaDestination(name: 'Munnar', region: 'Kerala', category: 'Hills'),
    IndiaDestination(
      name: 'Darjeeling',
      region: 'West Bengal',
      category: 'Hills',
    ),
    IndiaDestination(name: 'Palolem Beach', region: 'Goa', category: 'Beach'),
    IndiaDestination(
      name: 'Golden Temple',
      region: 'Punjab',
      category: 'Pilgrimage',
    ),
  ];

  test('search and filters work together', () {
    final result = filterIndiaDestinations(
      places,
      region: 'Goa',
      category: 'Beach',
      search: 'beach GOA',
    );
    expect(result.map((place) => place.name), ['Palolem Beach']);
    expect(filterIndiaDestinations(places, search: 'Munnar Goa'), isEmpty);
  });

  test('saved filter only shows bookmarked places', () {
    expect(
      filterIndiaDestinations(places, saved: {'Munnar', 'Golden Temple'}),
      [places.first, places.last],
    );
    expect(filterIndiaDestinations(places, saved: <String>{}), isEmpty);
  });

  test('transport sections use sourced, destination-specific gateways', () {
    final munnar = transportFor(places.first);
    expect(munnar?.rail, contains('Aluva'));
    expect(munnar?.air, contains('Cochin'));
    expect(Uri.parse(munnar!.source).scheme, 'https');
    final palolem = transportFor(places[2]);
    expect(palolem?.rail, contains('Madgaon'));
    expect(palolem?.air, contains('Dabolim'));
    expect(
      transportFor(
        const IndiaDestination(
          name: 'Unlisted',
          region: 'Goa',
          category: 'Beach',
        ),
      ),
      isNull,
    );
  });

  test('map action passes place and region instead of guessed coordinates', () {
    final uri = places.last.mapSearch;
    expect(uri.scheme, 'https');
    expect(uri.queryParameters['query'], 'Golden Temple, Punjab, India');
  });

  test(
    'bundles a curated India guide in the four selected trip types',
    () async {
      final catalog = await loadIndiaDestinations();
      expect(catalog, hasLength(14));
      for (final place in catalog) {
        final attractions = placesToVisitFor(place);
        expect(attractions, hasLength(4), reason: place.name);
        expect(attractions.toSet(), hasLength(4), reason: place.name);
      }
      expect(
        placesToVisitFor(
          catalog.singleWhere((place) => place.name == 'Varanasi'),
        ),
        [
          'Shri Kashi Vishwanath Temple',
          'Dashashwamedh Ghat',
          'Assi Ghat',
          'Ganga River',
        ],
      );

      expect(catalog.where((place) => transportFor(place) == null), isEmpty);
      expect(catalog.map((place) => place.category).toSet(), {
        'Hills',
        'Beach',
        'Heritage',
        'Pilgrimage',
      });
    },
  );
}
