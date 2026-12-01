import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/features/focus/domain/focus_session.dart';
import 'package:momentum/features/progress/domain/progress_summary.dart';
import 'package:momentum/features/progress/domain/reward_policy.dart';

import '../../helpers/fakes.dart';

FocusSession done(
  String id,
  DateTime localEnd, {
  int minutes = 25,
  SessionState state = SessionState.completed,
  int? actual,
}) {
  final end = localEnd.toUtc();
  return FocusSession(
    id: id,
    plannedSeconds: minutes * 60,
    actualSeconds: actual ?? minutes * 60,
    startedAt: end.subtract(Duration(minutes: minutes)),
    endedAt: end,
    state: state,
  );
}

void main() {
  final today = DateTime(2026, 11, 29, 12);

  test('daily totals respect local midnight', () {
    final summary = ProgressSummary.build([
      done('a', DateTime(2026, 11, 28, 23, 59)),
      done('b', DateTime(2026, 11, 29, 0, 1)),
    ], today);
    expect(summary.days[5].completedCount, 1); // 28 Nov
    expect(summary.today.completedCount, 1); // 29 Nov
    expect(summary.today.focusMinutes, 25);
  });

  test('duplicate completion records count once', () {
    final s = done('same', DateTime(2026, 11, 29, 10));
    final summary = ProgressSummary.build([s, s, s], today);
    expect(summary.today.completedCount, 1);
    expect(RewardPolicy.points([s, s]), RewardPolicy.pointsPerSession);
  });

  test('ended-early time is real focus time but not a completed session', () {
    final early = done(
      'e',
      DateTime(2026, 11, 29, 10),
      state: SessionState.endedEarly,
      actual: 7 * 60,
    );
    final summary = ProgressSummary.build([early], today);
    expect(summary.today.completedCount, 0);
    expect(summary.today.focusMinutes, 7);
    expect(RewardPolicy.points([early]), 0);
  });

  test('streak: counts consecutive days, survives until the day is over', () {
    final sessions = [
      done('1', DateTime(2026, 11, 27, 10)),
      done('2', DateTime(2026, 11, 28, 10)),
    ];
    expect(RewardPolicy.currentStreak(sessions, today), 2); // not yet today
    sessions.add(done('3', DateTime(2026, 11, 29, 9)));
    expect(RewardPolicy.currentStreak(sessions, today), 3);
    expect(
      RewardPolicy.currentStreak([done('x', DateTime(2026, 11, 20, 9))], today),
      0,
    );
  });

  test('milestones', () {
    final all = [
      done('1', DateTime(2026, 11, 20, 10)),
      done('2', DateTime(2026, 11, 27, 10), minutes: 50),
      done('3', DateTime(2026, 11, 28, 10)),
      done('4', DateTime(2026, 11, 29, 10)),
    ];
    final m = RewardPolicy.earned(all, today);
    expect(
      m,
      containsAll([
        Milestone.firstStep,
        Milestone.consistencyBuilder,
        Milestone.deepFocus,
        Milestone.comeback, // 20 Nov -> 27 Nov
      ]),
    );
    expect(RewardPolicy.earned([], today), isEmpty);
  });

  test(
    'controller: refresh after a finished session, fresh start gap',
    () async {
      final clock = FakeClock(DateTime(2026, 11, 29, 12));
      final repo = InMemorySessionRepository();
      await repo.save(done('old', DateTime(2026, 11, 24, 10)));
      final deps = await buildDeps(
        sessions: repo,
        clock: clock,
        onboarded: true,
      );

      expect(deps.progress.daysSinceLastSession, 5);
      expect(deps.progress.completedToday, 0);

      await deps.contract.quickStart(minutes: 1);
      clock.advance(const Duration(minutes: 2));
      await deps.focus.tick();
      expect(deps.progress.completedToday, 1);
      expect(deps.progress.daysSinceLastSession, 0);
      expect(deps.progress.points, 20);
    },
  );

  test(
    'long break is due after every fourth completed session today',
    () async {
      final clock = FakeClock(DateTime(2026, 11, 29, 20));
      final repo = InMemorySessionRepository();
      for (var i = 0; i < 4; i++) {
        await repo.save(done('s$i', DateTime(2026, 11, 29, 9 + i)));
      }
      final deps = await buildDeps(
        sessions: repo,
        clock: clock,
        onboarded: true,
      );
      expect(deps.progress.longBreakDue, isTrue);
    },
  );

  test('day index ignores daylight-saving hour changes', () {
    expect(dayIndex(DateTime(2026, 3, 9)) - dayIndex(DateTime(2026, 3, 8)), 1);
  });
}
