import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tripmateai/assistant.dart';

void main() {
  testWidgets('renders Gemini bold markers as selectable bold text', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AssistantReply(
            text: '1. **Amber Fort**\n2. **Hawa Mahal**\nTravel tip: **Go early**.',
          ),
        ),
      ),
    );
    final reply = tester.widget<SelectableText>(find.byType(SelectableText));
    final span = reply.textSpan!;
    expect(
      span.toPlainText(),
      '1. Amber Fort\n2. Hawa Mahal\nTravel tip: Go early.',
    );
    final bold = span.children!.whereType<TextSpan>().where(
      (part) => part.style?.fontWeight == FontWeight.w700,
    );
    expect(bold.map((part) => part.text), [
      'Amber Fort',
      'Hawa Mahal',
      'Go early',
    ]);
  });

  testWidgets('preserves plain text and unmatched asterisks', (tester) async {
    const text = 'Take the 7 * 2 example.\n**Not closed';
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: AssistantReply(text: text)),
      ),
    );
    final reply = tester.widget<SelectableText>(find.byType(SelectableText));
    expect(reply.textSpan!.toPlainText(), text);
  });
}
