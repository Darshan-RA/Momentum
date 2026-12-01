import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/app.dart';
import 'package:momentum/features/auth/domain/auth_gateway.dart';
import 'package:momentum/features/focus/domain/focus_session.dart';

import 'helpers/fakes.dart';

void tallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Finder navLabel(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

void main() {
  testWidgets('first run: onboarding leads to Home', (tester) async {
    tallScreen(tester);
    final deps = await buildDeps();
    await tester.pumpWidget(MomentumApp(deps: deps));

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exam preparation'));
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Physics');
    await tester.tap(find.text('Add'));
    await tester.pump();
    await tester.tap(find.text('Start using Momentum'));
    await tester.pumpAndSettle();

    expect(find.text('Start 10-minute focus'), findsOneWidget);
    expect(deps.profile.profile.onboardingComplete, isTrue);
  });

  testWidgets('Home empty state and five-tab navigation', (tester) async {
    tallScreen(tester);
    final deps = await buildDeps(onboarded: true);
    await tester.pumpWidget(MomentumApp(deps: deps));

    expect(find.text('No tasks yet'), findsOneWidget);
    expect(find.text('Good morning'), findsOneWidget);
    expect(navLabel('Progress'), findsOneWidget);
    expect(navLabel('Rooms'), findsOneWidget);
  });

  testWidgets('Focus Rooms offers solo focus until signed in with a backend', (
    tester,
  ) async {
    tallScreen(tester);
    final auth = FakeAuthGateway();
    final deps = await buildDeps(
      auth: auth,
      rooms: InMemoryRoomRepository(),
      onboarded: true,
    );
    await tester.pumpWidget(MomentumApp(deps: deps));
    await tester.tap(navLabel('Rooms'));
    await tester.pumpAndSettle();
    expect(find.text('Solo focus'), findsOneWidget);

    auth.setUser(const CloudUser(uid: 'u1', email: 'a@b.co'));
    await tester.pumpAndSettle();
    expect(find.text('Create a room'), findsOneWidget);
  });

  testWidgets('add a task from Home and see it listed', (tester) async {
    tallScreen(tester);
    final deps = await buildDeps(onboarded: true);
    await tester.pumpWidget(MomentumApp(deps: deps));

    await tester.tap(find.text('Add a task'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Physics problems');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Physics problems'), findsOneWidget);
    expect(deps.tasks.openTasks.length, 1);
  });

  testWidgets(
    'quick start, pause, resume, end leads to a kind recovery screen',
    (tester) async {
      tallScreen(tester);
      final deps = await buildDeps(onboarded: true);
      await tester.pumpWidget(MomentumApp(deps: deps));

      await tester.tap(find.text('Start 10-minute focus'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('10:00'), findsOneWidget);

      await tester.tap(find.text('Pause (2 left)'));
      await tester.pump();
      expect(find.text('Resume'), findsOneWidget);
      await tester.tap(find.text('Resume'));
      await tester.pump();
      expect(find.text('Pause (1 left)'), findsOneWidget);

      await tester.tap(find.text('End'));
      await tester.pumpAndSettle();
      expect(find.text('That\u2019s okay'), findsOneWidget);
      expect(find.text('Try a 5-minute session'), findsOneWidget);

      await tester.tap(find.text('Stop for today'));
      await tester.pumpAndSettle();
      expect(find.text('Start 10-minute focus'), findsOneWidget);
      expect(deps.focus.session, isNull);
    },
  );

  testWidgets(
    'a session that runs out shows the completion screen and progress',
    (tester) async {
      tallScreen(tester);
      final clock = FakeClock(DateTime(2026, 11, 29, 9));
      final deps = await buildDeps(clock: clock, onboarded: true);
      await tester.pumpWidget(MomentumApp(deps: deps));

      await tester.tap(find.text('Start 10-minute focus'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      clock.advance(const Duration(minutes: 11));
      await tester.pump(
        const Duration(seconds: 1),
      ); // ticker fires, session completes
      await tester.pumpAndSettle();

      expect(find.text('Session complete'), findsOneWidget);
      expect(find.text('+10 Momentum points'), findsOneWidget);
      expect(deps.progress.completedToday, 1);

      await tester.tap(find.text('Back to Home'));
      await tester.pumpAndSettle();
      expect(find.text('10 of 30 minutes of focus'), findsOneWidget);

      await tester.tap(navLabel('Progress'));
      await tester.pumpAndSettle();
      expect(find.textContaining('1 completed session and'), findsOneWidget);
    },
  );

  testWidgets('a restored paused session offers to return to it', (
    tester,
  ) async {
    tallScreen(tester);
    final clock = FakeClock(DateTime(2026, 11, 29, 9));
    final repo = InMemorySessionRepository();
    final first = await buildDeps(
      sessions: repo,
      clock: clock,
      onboarded: true,
    );
    await first.contract.quickStart(minutes: 25);
    clock.advance(const Duration(minutes: 3));
    await first.focus.tick();
    clock.advance(const Duration(hours: 1));

    final second = await buildDeps(
      sessions: repo,
      clock: clock,
      onboarded: true,
    );
    expect(second.focus.session!.state, SessionState.paused);
    await tester.pumpWidget(MomentumApp(deps: second));
    expect(find.text('Session in progress'), findsOneWidget);
    expect(find.text('Return to session'), findsOneWidget);

    await tester.tap(find.text('Return to session'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Paused'), findsOneWidget);
    expect(find.text('22:00'), findsOneWidget);
    await tester.tap(find.text('End'));
    await tester.pumpAndSettle();
  });

  testWidgets('custom contract screen starts a session of the chosen length', (
    tester,
  ) async {
    tallScreen(tester);
    final deps = await buildDeps(onboarded: true);
    await tester.pumpWidget(MomentumApp(deps: deps));

    await tester.tap(find.text('Plan a custom session'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('25 min'));
    await tester.pump();
    await tester.tap(find.text('Start session'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('25:00'), findsOneWidget);
    await tester.tap(find.text('End'));
    await tester.pumpAndSettle();
  });

  testWidgets('settings screens explain protection honestly', (tester) async {
    tallScreen(tester);
    final deps = await buildDeps(onboarded: true);
    await tester.pumpWidget(MomentumApp(deps: deps));

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Protection'));
    await tester.pumpAndSettle();
    expect(find.text('App limits'), findsOneWidget);
    expect(find.text('Gentle reminders only'), findsOneWidget);
  });

  testWidgets('Study starts a 25-minute Pomodoro', (tester) async {
    tallScreen(tester);
    final deps = await buildDeps(onboarded: true);
    await tester.pumpWidget(MomentumApp(deps: deps));
    await tester.tap(navLabel('Study'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start Pomodoro'));
    await tester.pumpAndSettle();
    expect(deps.focus.session?.plannedSeconds, 25 * 60);
    await tester.tap(find.text('End'));
    await tester.pumpAndSettle();
  });

  testWidgets('Progress shows the map with an empty history', (tester) async {
    tallScreen(tester);
    final deps = await buildDeps(onboarded: true);
    await tester.pumpWidget(MomentumApp(deps: deps));
    await tester.tap(navLabel('Progress'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(Tab, 'Dopamine Map'));
    await tester.pumpAndSettle();
    expect(find.text('0 min focused'), findsOneWidget);
    expect(find.text('What helped you focus?'), findsOneWidget);
  });

  testWidgets(
    'Focus Universe fits a narrow phone and keeps Control reachable',
    (tester) async {
      tester.view.physicalSize = const Size(360, 760);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final deps = await buildDeps(onboarded: true);
      await tester.pumpWidget(MomentumApp(deps: deps));
      await tester.pumpAndSettle();

      await tester.tap(navLabel('Control'));
      await tester.pumpAndSettle();
      expect(find.text('Manage app limits'), findsOneWidget);

      await tester.tap(navLabel('Study'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start Pomodoro'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('timer')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('empty title is rejected', (tester) async {
    tallScreen(tester);
    final deps = await buildDeps(onboarded: true);
    await tester.pumpWidget(MomentumApp(deps: deps));
    await tester.tap(find.text('Add a task'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a short title'), findsOneWidget);
  });
}
