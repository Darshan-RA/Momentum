import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/features/onboarding/domain/profile.dart';

import '../../helpers/fakes.dart';

void main() {
  test('validates subject names', () async {
    final c = (await buildDeps()).onboarding;
    expect(c.addSubject('   '), isNotNull);
    expect(c.addSubject('Physics'), isNull);
    expect(c.addSubject('physics'), isNotNull); // duplicate, any case
    expect(c.subjectTitles, ['Physics']);
  });

  test('allows at most three subjects', () async {
    final c = (await buildDeps()).onboarding;
    expect(c.addSubject('A'), isNull);
    expect(c.addSubject('B'), isNull);
    expect(c.addSubject('C'), isNull);
    expect(c.addSubject('D'), isNotNull);
  });

  test('complete saves profile and subjects, and is safe to repeat', () async {
    final store = MemoryProfileStore();
    final deps = await buildDeps(store: store);
    final c = deps.onboarding;
    c.setGoal(StudyGoal.exam);
    c.setTarget(45);
    c.addSubject('Physics');

    expect(await c.complete(), isTrue);
    expect(await c.complete(), isTrue); // retry must not duplicate subjects

    expect(store.profile.onboardingComplete, isTrue);
    expect(store.profile.goal, StudyGoal.exam);
    expect(store.profile.dailyTargetMinutes, 45);
    expect(deps.tasks.subjects.map((s) => s.title), ['Physics']);
  });

  test('skipping everything still completes with defaults', () async {
    final deps = await buildDeps();
    expect(await deps.onboarding.complete(), isTrue);
    expect(deps.profile.profile.onboardingComplete, isTrue);
    expect(deps.profile.profile.dailyTargetMinutes, 30);
    expect(deps.profile.profile.goal, isNull);
  });
}
