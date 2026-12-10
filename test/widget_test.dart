import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tripmateai/main.dart';

void main() {
  testWidgets('Home opens the India explorer', (tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    await tester.pumpWidget(const TripMateApp());
    await tester.pumpAndSettle();
    expect(find.text('Plan my trip'), findsOneWidget);
    final context = tester.element(find.text('Plan my trip'));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(Theme.of(context).colorScheme.surface, const Color(0xff08152a));
    expect(Theme.of(context).textTheme.displaySmall?.fontFamily, 'Inter');
    expect(find.byTooltip('Light theme'), findsNothing);
    expect(find.byTooltip('Dark theme'), findsNothing);
    await tester.tap(find.byIcon(Icons.explore_outlined).last);
    await tester.pumpAndSettle();
    expect(find.textContaining('Explore'), findsWidgets);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Dark theme'), findsNothing);
  });
}
