import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/features/recovery/domain/recovery_policy.dart';

import '../../helpers/fakes.dart';

void main() {
  test('smaller restart is never longer than before', () {
    expect(RecoveryPolicy.smallerMinutes(50), 10);
    expect(RecoveryPolicy.smallerMinutes(25), 10);
    expect(RecoveryPolicy.smallerMinutes(10), 5);
    expect(RecoveryPolicy.smallerMinutes(5), 5);
  });

  test('fresh start only after several missed days', () {
    expect(RecoveryPolicy.needsFreshStart(null), isFalse);
    expect(RecoveryPolicy.needsFreshStart(0), isFalse);
    expect(RecoveryPolicy.needsFreshStart(2), isFalse);
    expect(RecoveryPolicy.needsFreshStart(3), isTrue);
  });

  test(
    'leaving early is a normal outcome and a smaller restart works',
    () async {
      final clock = FakeClock(DateTime(2026, 11, 29, 9));
      final deps = await buildDeps(clock: clock, onboarded: true);
      await deps.contract.quickStart(minutes: 25);
      clock.advance(const Duration(minutes: 3));
      final ended = await deps.focus.endEarly();
      expect(ended!.actualSeconds, 180);
      expect(deps.progress.completedToday, 0);
      expect(deps.progress.recentEarlyEnds, 1);

      expect(await deps.recovery.startSmaller(10), isTrue);
      expect(deps.focus.session!.plannedSeconds, 600);
    },
  );

  test('rewards can be disabled without affecting recovery', () async {
    final deps = await buildDeps(onboarded: true);
    await deps.profile.update(
      deps.profile.profile.copyWith(rewardsEnabled: false),
    );
    expect(deps.profile.profile.rewardsEnabled, isFalse);
    expect(await deps.contract.quickStart(minutes: 5), isTrue);
  });
}
