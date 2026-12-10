import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:tripmateai/main.dart';
import 'package:tripmateai/splash_screen.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets('compass renders while startup loads and holds for 1500 ms', (
    tester,
  ) async {
    final startup = Completer<List<String>>();
    var started = false;
    await tester.pumpWidget(
      TripMateApp(
        showSplash: true,
        loadStartup: () {
          started = true;
          return startup.future;
        },
      ),
    );
    expect(started, isTrue);
    expect(find.byType(TripMateSplash), findsOneWidget);
    expect(find.text('Plan my trip'), findsNothing);
    final compass = find.byWidgetPredicate(
      (widget) => widget is CustomPaint && widget.painter is CompassPainter,
    );
    expect(tester.getSize(compass), const Size(150, 150));
    expect(tester.widget<Text>(find.text('TripMate AI')).style?.fontSize, 34);
    final tagline = tester.widget<Text>(find.text('Plan. Travel. Discover.'));
    expect(tagline.style?.fontSize, 22);
    expect(tagline.style?.fontFamily, 'Inter');
    final fade = find.descendant(
      of: find.byType(TripMateSplash),
      matching: find.byType(TweenAnimationBuilder<double>),
    );
    expect(
      tester.widget<TweenAnimationBuilder<double>>(fade).duration,
      const Duration(milliseconds: 250),
    );
    startup.complete(['Munnar']);
    await tester.pump(const Duration(milliseconds: 1499));
    expect(find.byType(TripMateSplash), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pumpAndSettle();
    expect(find.byType(TripMateSplash), findsNothing);
    expect(find.text('Plan my trip'), findsOneWidget);
  });

  testWidgets('slow startup stays on the same compass without a second wait', (
    tester,
  ) async {
    final startup = Completer<List<String>>();
    await tester.pumpWidget(
      TripMateApp(showSplash: true, loadStartup: () => startup.future),
    );
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(TripMateSplash), findsOneWidget);
    startup.complete([]);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.byType(TripMateSplash), findsNothing);
    expect(find.text('Plan my trip'), findsOneWidget);
  });
}
