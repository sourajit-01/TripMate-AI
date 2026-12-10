import 'package:flutter_test/flutter_test.dart';
import 'package:tripmateai/supabase_travel_ai.dart';

void main() {
  test('routes Firebase bearer only to HTTPS project origin', () {
    expect(
      travelAiEndpoint('https://abc123.supabase.co').toString(),
      'https://abc123.supabase.co/functions/v1/tripmate-ai',
    );
    expect(travelAiEndpoint('https://abc.supabase.co.evil.test'), isNull);
    expect(travelAiEndpoint('http://abc.supabase.co'), isNull);
  });
  test('exports only public travel facts rather than question text', () {
    expect(
      publicTravelRequest('Cost of 3 days in Jaipur? email x@example.test'),
      {
        'app': 'tripmate',
        'topic': 'budget',
        'places': ['Jaipur'],
        'days': 3,
      },
    );
    expect(publicTravelRequest('hello there'), isNull);
  });
}
