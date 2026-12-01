import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/features/contract/domain/focus_contract.dart';
import 'package:momentum/features/focus/application/focus_controller.dart';
import 'package:momentum/features/focus/domain/focus_session.dart';

import '../../helpers/fakes.dart';

void main() {
  late FakeClock clock;
  late InMemorySessionRepository repo;
  late FocusController focus;

  setUp(() {
    clock = FakeClock(DateTime.utc(2026, 11, 29, 9));
    repo = InMemorySessionRepository();
    focus = FocusController(repo: repo, clock: clock);
  });

  test('pause, resume and completion with a fake clock', () async {
    expect(await focus.start(const FocusContract(durationMinutes: 10)), isTrue);
    clock.advance(const Duration(minutes: 4));
    expect(await focus.pause(), isTrue);
    clock.advance(const Duration(minutes: 20)); // paused: not counted
    expect(focus.remainingSeconds, 360);
    expect(await focus.resume(), isTrue);
    clock.advance(const Duration(minutes: 6));
    await focus.tick();

    expect(focus.session, isNull);
    final done = focus.lastFinished!;
    expect(done.state, SessionState.completed);
    expect(done.actualSeconds, 600);
  });

  test('completion happens exactly once', () async {
    var finishedCalls = 0;
    focus.onFinished = (_) async => finishedCalls++;
    await focus.start(const FocusContract(durationMinutes: 1));
    clock.advance(const Duration(minutes: 2));

    final results = await Future.wait([
      focus.complete(),
      focus.complete(),
      focus.tick(),
    ]);
    expect(results.whereType<FocusSession>().length, 1);
    expect(finishedCalls, 1);
    expect((await repo.finishedSessions()).length, 1);
    expect(await focus.complete(), isNull);
  });

  test('cannot complete before time is up', () async {
    await focus.start(const FocusContract(durationMinutes: 10));
    clock.advance(const Duration(minutes: 5));
    expect(await focus.complete(), isNull);
    expect(focus.hasActive, isTrue);
  });

  test(
    'ending early keeps real minutes and is not counted as completed',
    () async {
      await focus.start(const FocusContract(durationMinutes: 25));
      clock.advance(const Duration(minutes: 7));
      final s = await focus.endEarly();
      expect(s!.state, SessionState.endedEarly);
      expect(s.actualSeconds, 420);
    },
  );

  test(
    'only one session at a time, and invalid lengths are rejected',
    () async {
      expect(
        await focus.start(const FocusContract(durationMinutes: 10)),
        isTrue,
      );
      expect(
        await focus.start(const FocusContract(durationMinutes: 10)),
        isFalse,
      );
      final other = FocusController(
        repo: InMemorySessionRepository(),
        clock: clock,
      );
      expect(
        await other.start(const FocusContract(durationMinutes: 0)),
        isFalse,
      );
      expect(
        await other.start(const FocusContract(durationMinutes: 181)),
        isFalse,
      );
    },
  );

  test('two pauses allowed, third refused', () async {
    await focus.start(const FocusContract(durationMinutes: 10));
    expect(await focus.pause(), isTrue);
    await focus.resume();
    expect(await focus.pause(), isTrue);
    await focus.resume();
    expect(await focus.pause(), isFalse);
  });

  test('wall clock moved backwards does not change remaining time', () async {
    await focus.start(const FocusContract(durationMinutes: 10));
    clock.advance(const Duration(minutes: 2));
    expect(focus.remainingSeconds, 480);
    clock.advance(const Duration(minutes: -30));
    expect(focus.remainingSeconds, 600);
  });

  test(
    'intention is shown live but saved only when the user opts in',
    () async {
      await focus.start(
        const FocusContract(durationMinutes: 10, intention: 'Chapter 4'),
      );
      expect(focus.intention, 'Chapter 4');
      expect(focus.session!.intention, isNull);
      await focus.endEarly();

      await focus.start(
        const FocusContract(
          durationMinutes: 10,
          intention: 'Chapter 5',
          saveIntention: true,
        ),
      );
      expect(focus.session!.intention, 'Chapter 5');
    },
  );

  test(
    'restart: a running session comes back paused, only counting time the app was seen',
    () async {
      await focus.start(const FocusContract(durationMinutes: 25));
      clock.advance(const Duration(minutes: 3));
      await focus.tick(); // heartbeat saved at 3 minutes
      clock.advance(const Duration(hours: 2)); // app is dead for two hours

      final reborn = FocusController(repo: repo, clock: clock);
      await reborn.restore();
      final s = reborn.session!;
      expect(s.state, SessionState.paused);
      expect(s.actualSeconds, 180);
      expect(await reborn.resume(), isTrue);
      clock.advance(const Duration(minutes: 22));
      await reborn.tick();
      expect(reborn.lastFinished!.state, SessionState.completed);
    },
  );

  test(
    'background and resume: time keeps counting while the app is alive',
    () async {
      await focus.start(const FocusContract(durationMinutes: 10));
      clock.advance(const Duration(minutes: 11)); // screen off, process alive
      await focus.tick(); // what the lifecycle observer does on resume
      expect(focus.lastFinished!.state, SessionState.completed);
    },
  );
}
