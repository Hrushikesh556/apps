import 'package:flutter_test/flutter_test.dart';

import 'package:micro_habit_tracker/main.dart';

void main() {
  testWidgets('App starts and shows splash screen', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MicroHabitTrackerApp());

    // Verify that the splash screen is displayed
    expect(find.text('Habit Spark'), findsOneWidget);
    expect(find.text('One habit, endless progress.'), findsOneWidget);
    expect(find.text('Set Your Habit'), findsOneWidget);
  });
}