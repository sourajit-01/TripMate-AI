import 'package:material_ui/material_ui.dart';
// The platform implementation is imported only to fake plugin storage.
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tripmateai/trips.dart';

void main() {
  test('INR accepts exact paise without rounding', () {
    expect(parseInrPaise('250.10'), 25010);
    expect(parseInrPaise(' 1.7 '), 170);
    expect(parseInrPaise('0.01'), 1);
    expect(parseInrPaise('0'), 0);
  });
  test('INR rejects invalid or ambiguous amounts', () {
    for (final input in ['-1', '1.001', '1e2', '1,200', '₹50', '']) {
      expect(parseInrPaise(input), isNull, reason: input);
    }
  });
  test('INR display groups lakh and crore digits', () {
    expect(formatInrPaise(12500097), '₹1,25,000.97');
    expect(formatInrPaise(-51), '-₹0.51');
    expect(formatInrPaise(0), '₹0.00');
  });

  testWidgets(
    'trip planner groups fields, blurs the background and dismisses',
    (tester) async {
      tester.view.physicalSize = const Size(390, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () =>
                    TripsPage.createTrip(context, destination: 'Puri'),
                child: const Text('Open planner'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open planner'));
      await tester.pumpAndSettle();
      expect(find.byType(BackdropFilter), findsOneWidget);
      expect(tester.getSize(find.byType(BackdropFilter)), const Size(390, 720));
      expect(find.text('Origin'), findsOneWidget);
      expect(find.text('Dates & budget'), findsOneWidget);
      expect(find.text('Route stops'), findsOneWidget);
      expect(find.text('Save trip'), findsOneWidget);
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      expect(find.byType(BackdropFilter), findsNothing);
      expect(find.text('Open planner'), findsOneWidget);
    },
  );

  testWidgets('trip planner saves preset destination and a second stop', (
    tester,
  ) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: const TripsPage(),
          floatingActionButton: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  TripsPage.createTrip(context, destination: 'Puri'),
              child: const Text('Create from Explore'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create from Explore'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Starting city'),
      'Bhubaneswar',
    );
    final addStop = find.text('Add another city');
    await tester.ensureVisible(addStop);
    await tester.tap(addStop);
    await tester.pumpAndSettle();
    final next = find.widgetWithText(TextFormField, 'Destination').last;
    await tester.ensureVisible(next);
    await tester.enterText(next, 'Konark');
    await tester.tap(find.text('Save trip'));
    await tester.pumpAndSettle();
    expect(find.text('Trip to Puri'), findsOneWidget);
    expect(find.textContaining('3 nights'), findsOneWidget);
  });
}
