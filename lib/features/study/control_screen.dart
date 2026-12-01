import 'package:flutter/material.dart';

import '../../core/theme/design_tokens.dart';
import '../../core/widgets/focus_atmosphere.dart';
import '../../core/widgets/momentum_card.dart';
import '../protection/presentation/browser_preferences_screen.dart';
import '../settings/settings_screen.dart';
import 'app_limits_screen.dart';

class ControlScreen extends StatelessWidget {
  const ControlScreen({super.key});

  @override
  Widget build(BuildContext context) {
    void open(Widget page) => Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => page));
    return Scaffold(
      appBar: AppBar(title: const Text('Distraction Control')),
      body: FocusAtmosphere(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            MomentumCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Choose what can interrupt you',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Protect your focus with rules you choose and can change.',
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => open(const AppLimitsScreen()),
                    icon: const Icon(Icons.shield_outlined),
                    label: const Text('Manage app limits'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Protection tools',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            _ControlTile(
              color: DesignTokens.focus,
              icon: Icons.auto_awesome_rounded,
              title: 'Auto Detect',
              subtitle:
                  'See frequently used apps after you allow Usage Access.',
              onTap: () => open(const AppLimitsScreen()),
            ),
            _ControlTile(
              color: DesignTokens.primary,
              icon: Icons.timer_rounded,
              title: 'App timers & Focus Lock',
              subtitle:
                  'Set daily allowances or block selected apps while studying.',
              onTap: () => open(const AppLimitsScreen()),
            ),
            _ControlTile(
              color: DesignTokens.dopamine,
              icon: Icons.public_off_rounded,
              title: 'Private Browsing Shield',
              subtitle:
                  'Shield the browser app during focus when private tabs cannot be detected.',
              onTap: () => open(const BrowserPreferencesScreen()),
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(Icons.public),
              title: const Text('Browser focus'),
              subtitle: const Text(
                'You can limit the whole browser app. Private tabs are not detected.',
              ),
              onTap: () => open(const BrowserPreferencesScreen()),
            ),
            ListTile(
              leading: const Icon(Icons.tune),
              title: const Text('Appearance, reminders, sound and haptics'),
              onTap: () => open(const SettingsScreen()),
            ),
            const MomentumCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.timelapse_rounded, color: DesignTokens.motivation),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Two hours of scrolling a day adds up to about 30 full days a year. Taking back 10 minutes today is a strong start.',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }
}

class _ControlTile extends StatelessWidget {
  const _ControlTile({
    required this.color,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final Color color;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: MomentumCard(
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color.withValues(alpha: .13),
            foregroundColor: color,
            child: Icon(icon),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                Text(subtitle),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    ),
  );
}
