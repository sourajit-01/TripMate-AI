import 'dart:convert';

import 'package:http/http.dart' as http;

// The production build sets this public origin after verified deployment.
// No Gemini or Supabase service keys are needed in Flutter.
const tripMateAiOrigin = String.fromEnvironment(
  'ANDROID_AI_SUPABASE_URL',
  defaultValue: 'https://gfsttmsfduhlmzxnsqka.supabase.co',
);

Uri? travelAiEndpoint(String origin) {
  final uri = Uri.tryParse(origin);
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.hasPort ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment ||
      (uri.path.isNotEmpty && uri.path != '/') ||
      !RegExp(r'^[a-z0-9]+\.supabase\.co$').hasMatch(uri.host)) {
    return null;
  }
  return uri.replace(path: '/functions/v1/tripmate-ai');
}

const _places = [
  'Agra',
  'Ahmedabad',
  'Amritsar',
  'Bengaluru',
  'Bhopal',
  'Bhubaneswar',
  'Chandigarh',
  'Chennai',
  'Darjeeling',
  'Dehradun',
  'Delhi',
  'Gangtok',
  'Goa',
  'Gulmarg',
  'Hampi',
  'Hyderabad',
  'Jaipur',
  'Jaisalmer',
  'Jodhpur',
  'Kochi',
  'Kolkata',
  'Konark',
  'Leh',
  'Lucknow',
  'Manali',
  'Mumbai',
  'Munnar',
  'Mysuru',
  'Nainital',
  'Ooty',
  'Palolem',
  'Pune',
  'Puri',
  'Rameswaram',
  'Rishikesh',
  'Shillong',
  'Shimla',
  'Srinagar',
  'Udaipur',
  'Varanasi',
  'Varkala',
];
final _aliases = {
  for (final city in _places) city.toLowerCase(): city,
  'bangalore': 'Bengaluru',
  'bombay': 'Mumbai',
  'calcutta': 'Kolkata',
  'cochin': 'Kochi',
  'rameshwaram': 'Rameswaram',
  'banaras': 'Varanasi',
  'benares': 'Varanasi',
  'mysore': 'Mysuru',
};
const _intents = {
  'budget': r'\b(cost|budget|expense|cheap|price|afford|kharcha)\w*\b',
  'food': r'\b(food|eat|restaurant|cuisine|snack|khana)\w*\b',
  'seasons': r'\b(weather|season|monsoon|best time|kab|month)\w*\b',
  'stays': r'\b(stay|hotel|hostel|accommodation|resort)\w*\b',
  'transport': r'\b(route|station|train|flight|bus|reach|travel from|kaise|transport)\w*\b',
  'itinerary': r'\b(itinerary|trip|plan|weekend|days?|nights?)\w*\b',
  'sights': r'\b(visit|see|do|attraction|tour|sight|ghum)\w*\b',
};

/// Converts local free text to public categories. Raw questions are never sent.
Map<String, Object>? publicTravelRequest(String question) {
  final text = question.toLowerCase();
  final cityPattern = RegExp('\\b(?:${_aliases.keys.join('|')})\\b');
  final cities = cityPattern
      .allMatches(text)
      .map((m) => _aliases[m.group(0)]!)
      .toSet()
      .take(2)
      .toList();
  String? intent;
  for (final entry in _intents.entries) {
    if (RegExp(entry.value).hasMatch(text)) {
      intent = entry.key;
      break;
    }
  }
  if (intent == null && cities.isEmpty) return null;
  final match = RegExp(r'\b(\d{1,2})[ -]?(?:days?|nights?)\b').firstMatch(text);
  final count = int.tryParse(match?.group(1) ?? '');
  final days = count != null && count >= 1 && count <= 14
      ? count
      : RegExp(r'\bweekend\b').hasMatch(text)
      ? 2
      : null;
  return {
    'app': 'tripmate',
    'topic': intent ?? 'sights',
    'places': cities,
    'days': ?days,
  };
}

Future<http.Response> requestSupabaseTravelAi(
  http.Client client,
  Uri endpoint,
  String firebaseToken,
  Map<String, Object> payload,
) async {
  final request = http.Request('POST', endpoint)
    ..followRedirects = false
    ..headers.addAll({
      'Authorization': 'Bearer $firebaseToken',
      'Content-Type': 'application/json',
    })
    ..body = jsonEncode(payload);
  return http.Response.fromStream(await client.send(request));
}
