// Runs the REAL app (real SQLite + shared_preferences) on a device/emulator:
//   flutter test integration_test/study_flow_test.dart
// Add to pubspec.yaml: dev_dependencies: integration_test: {sdk: flutter}
// Uses a fresh install state. Run it on an emulator with Airplane mode ON to
// prove the whole flow works offline.
import 'package:flutter/material.dart' show TextFormField;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:momentum/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('first launch to first finished session, offline', (tester) async {
    await app.main();
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // Onboarding.
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daily study habit'));
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start using Momentum'));
    await tester.pumpAndSettle();

    // Add a task.
    await tester.tap(find.text('Add a task'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Read chapter 1');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Read chapter 1'), findsWidgets);

    // Quick start, then end early and take the smaller restart.
    await tester.tap(find.text('Start 10-minute focus'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Pause (2 left)'), findsOneWidget);
    await tester.tap(find.text('End'));
    await tester.pumpAndSettle();
    expect(find.text('That\u2019s okay'), findsOneWidget);
    await tester.tap(find.text('Stop for today'));
    await tester.pumpAndSettle();
    expect(find.text('Start 10-minute focus'), findsOneWidget);
  });
}
