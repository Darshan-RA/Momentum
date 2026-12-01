import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/momentum_button.dart';
import '../../../core/widgets/momentum_card.dart';
import '../domain/profile.dart';
import 'subject_setup_screen.dart';

class GoalScreen extends StatelessWidget {
  const GoalScreen({super.key});

  void _next(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const SubjectSetupScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context).onboarding;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Step 1 of 2')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            return Padding(
              padding: const EdgeInsets.all(Spacing.screen),
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      children: [
                        Text(
                          'What are you studying for?',
                          style: text.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: Spacing.md),
                        for (final goal in StudyGoal.values)
                          Padding(
                            padding: const EdgeInsets.only(bottom: Spacing.sm),
                            child: MomentumCard(
                              padding: const EdgeInsets.all(Spacing.md),
                              onTap: () => controller.setGoal(goal),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      goal.label,
                                      style: text.titleMedium,
                                    ),
                                  ),
                                  Icon(
                                    controller.goal == goal
                                        ? Icons.check_circle
                                        : Icons.circle_outlined,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        const LinearProgressIndicator(value: .5),
                        const SizedBox(height: 12),
                        Text(
                          'What tends to interrupt you?',
                          style: text.titleMedium,
                        ),
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final name in [
                              'Social media',
                              'Overwhelm',
                              'Unclear tasks',
                              'Notifications',
                              'Low motivation',
                            ])
                              ChoiceChip(
                                label: Text(name),
                                selected: controller.barrier == name,
                                onSelected: (_) =>
                                    controller.setPreferences(barrier: name),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  MomentumButton(
                    label: 'Continue',
                    onPressed: controller.goal == null
                        ? null
                        : () => _next(context),
                  ),
                  TextButton(
                    onPressed: () => _next(context),
                    child: const Text('Skip'),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
