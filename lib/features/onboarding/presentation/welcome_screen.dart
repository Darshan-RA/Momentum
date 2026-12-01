import 'package:flutter/material.dart';

import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/momentum_button.dart';
import '../../../core/widgets/momentum_logo.dart';
import 'goal_screen.dart';
import '../../../core/widgets/focus_atmosphere.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: FocusAtmosphere(
        aurora: true,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(Spacing.screen),
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    children: [
                      const SizedBox(height: Spacing.lg),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: .7, end: 1),
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 560),
                          curve: Curves.easeOutCubic,
                          child: const MomentumLogo(size: 72),
                          builder: (_, value, child) =>
                              Transform.scale(scale: value, child: child),
                        ),
                      ),
                      const SizedBox(height: Spacing.lg),
                      Text(
                        'Momentum',
                        style: text.titleMedium?.copyWith(letterSpacing: 3),
                      ),
                      const SizedBox(height: Spacing.xs),
                      Text(
                        'Build focus.\nProtect your future self.',
                        style: text.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: Spacing.lg),
                      const _Benefit(
                        icon: Icons.timer_outlined,
                        text: 'Begin small with 10-minute sessions',
                      ),
                      const _Benefit(
                        icon: Icons.tune,
                        text: 'Choose your own goals and pace',
                      ),
                      const _Benefit(
                        icon: Icons.lock_outline,
                        text: 'Works offline. No account needed.',
                      ),
                    ],
                  ),
                ),
                MomentumButton(
                  label: 'Continue',
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const GoalScreen()),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Spacing.md),
      child: Row(
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: Spacing.sm),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
