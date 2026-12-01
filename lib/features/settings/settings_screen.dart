import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../services/android_notification_service.dart';
import '../../core/theme/design_tokens.dart';
import '../../core/widgets/momentum_card.dart';
import '../auth/presentation/sign_in_screen.dart';
import '../onboarding/application/onboarding_controller.dart';
import '../onboarding/domain/profile.dart';
import '../protection/presentation/browser_preferences_screen.dart';
import '../protection/presentation/protection_settings_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _save(BuildContext context, Profile next) async {
    final ok = await AppScope.of(context).profile.update(next);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save that change.')),
      );
    }
  }

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context).profile;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final p = controller.profile;
            return ListView(
              padding: const EdgeInsets.all(Spacing.screen),
              children: [
                Text('Daily focus target', style: text.titleMedium),
                const SizedBox(height: Spacing.xs),
                Wrap(
                  spacing: Spacing.xs,
                  runSpacing: Spacing.xs,
                  children: [
                    for (final m in OnboardingController.targetOptions)
                      ChoiceChip(
                        label: Text('$m min'),
                        selected: p.dailyTargetMinutes == m,
                        onSelected: (_) =>
                            _save(context, p.copyWith(dailyTargetMinutes: m)),
                      ),
                  ],
                ),
                const SizedBox(height: Spacing.lg),
                Text('Sessions per day', style: text.titleMedium),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final count in [1, 2, 4, 6])
                      ChoiceChip(
                        label: Text('$count'),
                        selected: p.targetSessions == count,
                        onSelected: (_) =>
                            _save(context, p.copyWith(targetSessions: count)),
                      ),
                  ],
                ),
                const SizedBox(height: Spacing.lg),
                Text('Goal', style: text.titleMedium),
                const SizedBox(height: Spacing.xs),
                Wrap(
                  spacing: Spacing.xs,
                  runSpacing: Spacing.xs,
                  children: [
                    for (final g in StudyGoal.values)
                      ChoiceChip(
                        label: Text(g.label),
                        selected: p.goal == g,
                        onSelected: (_) => _save(context, p.copyWith(goal: g)),
                      ),
                  ],
                ),
                const SizedBox(height: Spacing.lg),
                Text('Appearance', style: text.titleMedium),
                const SizedBox(height: Spacing.xs),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final theme in {...featuredThemes, p.themeChoice})
                      ChoiceChip(
                        label: Text(theme.label),
                        selected: p.themeChoice == theme,
                        onSelected: (_) =>
                            _save(context, p.copyWith(themeChoice: theme)),
                      ),
                  ],
                ),
                const SizedBox(height: Spacing.lg),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Reduce motion'),
                  value: p.reduceMotion,
                  onChanged: (value) =>
                      _save(context, p.copyWith(reduceMotion: value)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Sound effects'),
                  value: p.soundEffects,
                  onChanged: (value) =>
                      _save(context, p.copyWith(soundEffects: value)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Haptics'),
                  value: p.haptics,
                  onChanged: (value) =>
                      _save(context, p.copyWith(haptics: value)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Compare weeks'),
                  value: p.compareWeeks,
                  onChanged: (value) =>
                      _save(context, p.copyWith(compareWeeks: value)),
                ),
                Text('Motivation', style: text.titleMedium),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Points and milestones'),
                  subtitle: const Text('Optional. Turn off any time.'),
                  value: p.rewardsEnabled,
                  onChanged: (v) =>
                      _save(context, p.copyWith(rewardsEnabled: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Show my daily run'),
                  subtitle: const Text(
                    'Off by default. Missing a day never resets anything you earned.',
                  ),
                  value: p.streaksEnabled,
                  onChanged: (v) =>
                      _save(context, p.copyWith(streaksEnabled: v)),
                ),
                const SizedBox(height: Spacing.md),
                Text('Focus and privacy', style: text.titleMedium),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Session completion notifications'),
                  subtitle: const Text(
                    'Android may ask for permission. Background reminders can arrive late.',
                  ),
                  value: p.remindersEnabled,
                  onChanged: (value) async {
                    if (value) {
                      await AndroidNotificationService.requestPermission();
                    }
                    if (!context.mounted) return;
                    await _save(context, p.copyWith(remindersEnabled: value));
                    if (!value) {
                      await AndroidNotificationService(() => false).cancel();
                    }
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Protection'),
                  subtitle: const Text('Reminders and what is available'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _open(context, const ProtectionSettingsScreen()),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Browser focus'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _open(context, const BrowserPreferencesScreen()),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Account and data'),
                  subtitle: const Text('Optional sync, export and deletion'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _open(context, const SignInScreen()),
                ),
                const SizedBox(height: Spacing.md),
                const MomentumCard(
                  child: Text(
                    'Your tasks, sessions and settings are stored on this device. Momentum collects no analytics and never reads your browsing or other apps.',
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
