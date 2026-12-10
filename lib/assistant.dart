import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'managed_ai.dart';
import 'supabase_travel_ai.dart';

class AssistantPage extends StatefulWidget {
  const AssistantPage({super.key});

  @override
  State<AssistantPage> createState() => _AssistantPageState();
}

class _AssistantPageState extends State<AssistantPage> {
  final _question = TextEditingController();
  final _client = http.Client();
  bool _loading = false;
  String? _answer;
  String? _error;
  String? _lastQuestion;
  String? _replyOwner;

  static final _supabase = travelAiEndpoint(tripMateAiOrigin);
  static const _region = 'asia-south1';
  static const _configured =
      useManagedAi || bool.fromEnvironment('TRIP_ASSISTANT_ENABLED');

  @override
  void dispose() {
    _client.close();
    _question.dispose();
    super.dispose();
  }

  Future<void> _ask(User user) async {
    final question = _question.text.trim();
    if (_loading || question.isEmpty || question.length > 600) return;
    final project = Firebase.app().options.projectId;
    final endpoint = Uri.https(
      '$_region-$project.cloudfunctions.net',
      '/travelAssistant',
    );
    setState(() {
      _loading = true;
      _error = null;
      _answer = null;
      _lastQuestion = question;
      _replyOwner = user.uid;
    });
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      if (_supabase == null && useManagedAi) {
        final answer = await askManagedTravelAi(question);
        if (answer == null || answer.isEmpty) {
          throw const _AssistantError(
            'No answer was returned. Try a different question.',
          );
        }
        if (mounted && FirebaseAuth.instance.currentUser?.uid == user.uid) {
          setState(() => _answer = answer);
        }
        return;
      }
      final token = await user
          .getIdToken(true)
          .timeout(const Duration(seconds: 15));
      if (token == null || token.isEmpty) {
        throw const _AssistantError('Sign in again to ask.');
      }
      final http.Response response;
      if (_supabase case final url?) {
        final payload = publicTravelRequest(question);
        if (payload == null) {
          throw const _AssistantError(
            'Try an India travel question about an itinerary, costs, transport or attractions.',
          );
        }
        response = await requestSupabaseTravelAi(
          _client,
          url,
          token,
          payload,
        ).timeout(const Duration(seconds: 50));
      } else {
        final request = http.Request('POST', endpoint)
          ..followRedirects = false
          ..headers.addAll({
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          })
          ..body = jsonEncode({'question': question});
        response = await (() async {
          final streamed = await _client.send(request);
          return http.Response.fromStream(streamed);
        })().timeout(const Duration(seconds: 35));
      }
      if (response.statusCode != 200) {
        throw _AssistantError(switch (response.statusCode) {
          400 =>
            'Try a public India travel question with a destination or topic.',
          401 => 'Sign in again to ask.',
          403 => 'Verify your email before using the assistant.',
          429 =>
            'The assistant has reached its request limit. Try again later.',
          _ => 'The assistant is unavailable right now. Try again later.',
        });
      }
      final payload = jsonDecode(response.body);
      final answer = payload is Map<String, dynamic> ? payload['answer'] : null;
      if (answer is! String || answer.trim().isEmpty) {
        throw const _AssistantError(
          'No answer was returned. Try a different question.',
        );
      }
      if (mounted && FirebaseAuth.instance.currentUser?.uid == user.uid) {
        setState(() => _answer = answer.trim());
      }
    } on DebugAppCheckUnavailable {
      if (mounted) {
        setState(
          () => _error = 'Firebase App Check could not verify this debug install. Use the signed release APK or register this install in your Firebase project.',
        );
      }
    } on TimeoutException {
      if (mounted) {
        setState(
          () => _error =
              'Request timed out. Try again when your connection is stable.',
        );
      }
    } on _AssistantError catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Could not reach the assistant. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if ((!_configured && _supabase == null) || Firebase.apps.isEmpty) {
      return _layout(context, [
        const Text(
          'The online assistant is not configured for this build. You can still explore destinations and plan trips offline.',
        ),
      ]);
    }
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.userChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _layout(context, [const LinearProgressIndicator()]);
        }
        final user = snapshot.data;
        if (user == null) {
          return _layout(context, [
            const Text('Sign in under Profile to use TripMate AI.'),
          ]);
        }
        if (!user.emailVerified) {
          return _layout(context, [
            const Text(
              'Verify your email, then refresh your sign-in under Profile.',
            ),
          ]);
        }
        final ownReply = _replyOwner == user.uid;
        return _layout(context, [
          Text(
            _supabase == null
                ? 'Ask about trip ideas, itinerary trade-offs or getting around India. Do not include contact details, booking references or other sensitive information. Questions are sent to Google Gemini.'
                : 'Ask about trip ideas, costs or getting around India. Only public destination and topic choices are sent to Google Gemini.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _question,
            enabled: !_loading,
            maxLength: 600,
            minLines: 2,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Your travel question',
              hintText: 'What can I do in Jaipur over a weekend?',
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _loading ? null : () => _ask(user),
            icon: const Icon(Icons.auto_awesome_outlined),
            label: const Text('Ask TripMate AI'),
          ),
          if (_loading) ...[
            const SizedBox(height: 16),
            const LinearProgressIndicator(),
          ],
          if (ownReply && _error != null) ...[
            const SizedBox(height: 14),
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          if (ownReply && _answer != null) ...[
            const SizedBox(height: 24),
            Text(_lastQuestion!, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            AssistantReply(text: _answer!),
            const SizedBox(height: 12),
            const Text(
              'AI planning suggestion, not live information. Check schedules, fares and restrictions with official sources.',
            ),
          ],
        ]);
      },
    );
  }

  Widget _layout(BuildContext context, List<Widget> items) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 720),
      child: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          Text(
            'Travel assistant',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 10),
          ...items,
        ],
      ),
    ),
  );
}

class _AssistantError implements Exception {
  const _AssistantError(this.message);
  final String message;
}

/// Displays simple bold formatting without interpreting model output as HTML.
class AssistantReply extends StatelessWidget {
  const AssistantReply({super.key, required this.text});

  final String text;

  static final _strong = RegExp(r'\*\*([^\s*](?:[^*\r\n]*[^\s*])?)\*\*');

  @override
  Widget build(BuildContext context) {
    final spans = <TextSpan>[];
    var start = 0;
    for (final match in _strong.allMatches(text)) {
      if (match.start > start) {
        spans.add(TextSpan(text: text.substring(start, match.start)));
      }
      spans.add(
        TextSpan(
          text: match.group(1),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      );
      start = match.end;
    }
    if (start < text.length) spans.add(TextSpan(text: text.substring(start)));
    return SelectableText.rich(TextSpan(children: spans));
  }
}
