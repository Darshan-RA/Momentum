import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/data/local/profile_store.dart';
import 'package:momentum/features/onboarding/domain/profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('profile survives save and load', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SharedPreferencesProfileStore();
    await store.save(
      const Profile(
        goal: StudyGoal.habit,
        dailyTargetMinutes: 60,
        themeChoice: ThemeChoice.dark,
        onboardingComplete: true,
      ),
    );
    final loaded = await store.load();
    expect(loaded.goal, StudyGoal.habit);
    expect(loaded.dailyTargetMinutes, 60);
    expect(loaded.themeChoice, ThemeChoice.dark);
    expect(loaded.onboardingComplete, isTrue);
  });

  test('first run and corrupt data both start onboarding', () async {
    SharedPreferences.setMockInitialValues({});
    expect(
      (await SharedPreferencesProfileStore().load()).onboardingComplete,
      isFalse,
    );

    SharedPreferences.setMockInitialValues({'profile_v1': 'not json'});
    expect(
      (await SharedPreferencesProfileStore().load()).onboardingComplete,
      isFalse,
    );
  });
}
