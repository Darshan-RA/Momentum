import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/momentum_card.dart';
import '../../study/app_limits_screen.dart';
import 'browser_preferences_screen.dart';

/// Explains exactly what protection does and does not exist in this build.
class ProtectionSettingsScreen extends StatelessWidget {
  const ProtectionSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Protection')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([deps.profile, deps.protection]),
          builder: (context, _) {
            final p = deps.profile.profile;
            return ListView(
              padding: const EdgeInsets.all(Spacing.screen),
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Gentle return reminders'),
                  subtitle: const Text(
                    'A calm screen when you come back to Momentum during a session.',
                  ),
                  value: p.returnRemindersEnabled,
                  onChanged: (v) => deps.profile.update(
                    p.copyWith(returnRemindersEnabled: v),
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('App limits'),
                  subtitle: const Text(
                    'Set daily limits or temporarily block apps you choose.',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AppLimitsScreen(),
                    ),
                  ),
                ),
                const SizedBox(height: Spacing.sm),
                MomentumCard(
                  padding: const EdgeInsets.all(Spacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Focus session reminders', style: text.titleSmall),
                      const SizedBox(height: Spacing.xs),
                      Text(deps.protection.statusLabel),
                    ],
                  ),
                ),
                const SizedBox(height: Spacing.sm),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Browser focus'),
                  subtitle: const Text('See what Momentum can and cannot do'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const BrowserPreferencesScreen(),
                    ),
                  ),
                ),
                const SizedBox(height: Spacing.md),
                const Text(
                  'You can always end a session with the End button. App limits use app names and usage time. Momentum never reads screen contents or browsing history.',
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
