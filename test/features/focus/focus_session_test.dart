import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/features/focus/domain/focus_session.dart';

void main() {
  final t0 = DateTime.utc(2026, 11, 29, 9);

  FocusSession fresh({int minutes = 10}) => FocusSession(
    id: 's1',
    plannedSeconds: minutes * 60,
    startedAt: t0,
    state: SessionState.running,
    runningSince: t0,
    lastSeenAt: t0,
  );

  test('running time counts, paused time does not', () {
    final s = fresh();
    expect(s.activeSecondsAt(t0.add(const Duration(minutes: 3))), 180);
    final paused = s.pause(t0.add(const Duration(minutes: 3)));
    expect(paused.activeSecondsAt(t0.add(const Duration(minutes: 30))), 180);
    final resumed = paused.resume(t0.add(const Duration(minutes: 30)));
    expect(resumed.activeSecondsAt(t0.add(const Duration(minutes: 32))), 300);
  });

  test('time is capped at the planned length', () {
    final s = fresh();
    expect(s.activeSecondsAt(t0.add(const Duration(hours: 5))), 600);
    expect(s.remainingSecondsAt(t0.add(const Duration(hours: 5))), 0);
  });

  test('a clock moved backwards never subtracts or invents time', () {
    final s = fresh();
    expect(s.activeSecondsAt(t0.subtract(const Duration(minutes: 5))), 0);
    final paused = s.pause(t0.add(const Duration(minutes: 2)));
    expect(paused.actualSeconds, 120);
  });

  test('at most two pauses', () {
    var s = fresh();
    s = s.pause(t0).resume(t0).pause(t0).resume(t0);
    expect(s.pausesLeft, 0);
    expect(s.canPause, isFalse);
    expect(() => s.pause(t0), throwsStateError);
  });

  test(
    'complete banks the full planned time; end early keeps the real time',
    () {
      final done = fresh().complete(t0.add(const Duration(minutes: 10)));
      expect(done.state, SessionState.completed);
      expect(done.actualSeconds, 600);

      final early = fresh().endEarly(t0.add(const Duration(minutes: 4)));
      expect(early.state, SessionState.endedEarly);
      expect(early.actualSeconds, 240);
    },
  );

  test('invalid transitions throw', () {
    final done = fresh().complete(t0);
    expect(() => done.complete(t0), throwsStateError);
    expect(() => done.resume(t0), throwsStateError);
    expect(() => done.endEarly(t0), throwsStateError);
  });

  test(
    'closeSegmentAt banks time only up to the last time the app was seen',
    () {
      final s = fresh().closeSegmentAt(t0.add(const Duration(minutes: 2)));
      expect(s.state, SessionState.paused);
      expect(s.actualSeconds, 120);
      expect(s.pauseCount, 0);
    },
  );
}
