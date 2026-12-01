import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/features/contract/domain/focus_contract.dart';
import 'package:momentum/features/psychology/domain/recommendation_engine.dart';
import 'package:momentum/features/psychology/domain/session_context.dart';

import '../../helpers/fakes.dart';

void main() {
  test('quick start needs no typing and uses the default length', () async {
    final deps = await buildDeps(onboarded: true);
    expect(await deps.contract.quickStart(), isTrue);
    expect(deps.focus.session!.plannedSeconds, 600);
  });

  test('draft survives, validates, starts once, then resets', () async {
    final deps = await buildDeps(onboarded: true);
    final c = deps.contract;
    c.setIntention('Physics problems');
    c.setMinutes(25);
    c.setPlan('If I scroll, I breathe');
    expect(c.intention, 'Physics problems'); // still there after "going back"

    c.setMinutes(0);
    expect(await c.start(), isNotNull); // invalid length

    c.setMinutes(25);
    expect(await c.start(), isNull);
    expect(deps.focus.session!.plannedSeconds, 1500);
    expect(c.intention, isEmpty);

    c.setMinutes(10);
    expect(await c.start(), isNotNull); // a session is already running
  });

  test('contract validation and cleaning', () {
    expect(FocusContract.validateMinutes(0), isNotNull);
    expect(FocusContract.validateMinutes(180), isNull);
    expect(const FocusContract(intention: '   ').intentionClean, isNull);
  });

  test('recommendation can be applied or kept', () async {
    final deps = await buildDeps(onboarded: true);
    final r = RecommendationEngine.recommend(
      const SessionContext(feeling: FeelingState.ready),
    );
    deps.contract.applyRecommendation(r, useAlternate: true);
    expect(deps.contract.minutes, 50);
  });
}
