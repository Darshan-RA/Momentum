import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/momentum_button.dart';
import '../application/onboarding_controller.dart';

class SubjectSetupScreen extends StatefulWidget {
  const SubjectSetupScreen({super.key});

  @override
  State<SubjectSetupScreen> createState() => _SubjectSetupScreenState();
}

class _SubjectSetupScreenState extends State<SubjectSetupScreen> {
  final TextEditingController _input = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _add(OnboardingController controller) {
    final error = controller.addSubject(_input.text);
    setState(() => _error = error);
    if (error == null) {
      _input.clear();
    }
  }

  Future<void> _finish(OnboardingController controller) async {
    final ok = await controller.complete();
    if (!mounted) {
      return;
    }
    if (ok) {
      // The app root swaps to Home; remove the onboarding screens above it.
      Navigator.of(context).popUntil((route) => route.isFirst);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save. Please try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context).onboarding;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Step 2 of 2')),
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
                        const LinearProgressIndicator(value: 1),
                        const SizedBox(height: 12),
                        Text(
                          'What will you study?',
                          style: text.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: Spacing.xs),
                        const Text(
                          'Add up to 3 subjects. You can skip this and add them later.',
                        ),
                        const SizedBox(height: Spacing.md),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _input,
                                textInputAction: TextInputAction.done,
                                onSubmitted: (_) => _add(controller),
                                decoration: InputDecoration(
                                  labelText: 'Subject name',
                                  errorText: _error,
                                ),
                              ),
                            ),
                            const SizedBox(width: Spacing.sm),
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: MomentumButton(
                                label: 'Add',
                                expand: false,
                                onPressed: () => _add(controller),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: Spacing.sm),
                        Wrap(
                          spacing: 6,
                          children: [
                            for (final name in [
                              'Physics',
                              'Maths',
                              'English',
                              'Chemistry',
                            ])
                              if (!controller.subjectTitles.contains(name) &&
                                  controller.subjectTitles.length < 3)
                                ActionChip(
                                  label: Text(name),
                                  onPressed: () => setState(
                                    () => _error = controller.addSubject(name),
                                  ),
                                ),
                          ],
                        ),
                        Wrap(
                          spacing: Spacing.xs,
                          runSpacing: Spacing.xs,
                          children: [
                            for (final title in controller.subjectTitles)
                              InputChip(
                                label: Text(title),
                                deleteButtonTooltipMessage: 'Remove $title',
                                onDeleted: () =>
                                    controller.removeSubject(title),
                              ),
                          ],
                        ),
                        const SizedBox(height: Spacing.lg),
                        Text('Daily focus target', style: text.titleMedium),
                        const SizedBox(height: Spacing.xs),
                        const Text(
                          'Pick something realistic. You can change it later.',
                        ),
                        const SizedBox(height: Spacing.sm),
                        Wrap(
                          spacing: Spacing.xs,
                          runSpacing: Spacing.xs,
                          children: [
                            for (final minutes
                                in OnboardingController.targetOptions)
                              ChoiceChip(
                                label: Text('$minutes min'),
                                selected:
                                    controller.dailyTargetMinutes == minutes,
                                onSelected: (_) =>
                                    controller.setTarget(minutes),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text('Sessions per day', style: text.titleMedium),
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final count in [1, 2, 4, 6])
                              ChoiceChip(
                                label: Text('$count'),
                                selected: controller.targetSessions == count,
                                onSelected: (_) =>
                                    controller.setPreferences(sessions: count),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text('Preferred focus time', style: text.titleMedium),
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final window in [
                              'Any time',
                              'Morning',
                              'Afternoon',
                              'Evening',
                            ])
                              ChoiceChip(
                                label: Text(window),
                                selected: controller.focusWindow == window,
                                onSelected: (_) =>
                                    controller.setPreferences(window: window),
                              ),
                            ActionChip(
                              label: const Text('Custom time'),
                              onPressed: () async {
                                final time = await showTimePicker(
                                  context: context,
                                  initialTime: const TimeOfDay(
                                    hour: 18,
                                    minute: 0,
                                  ),
                                );
                                if (time != null && context.mounted) {
                                  controller.setPreferences(
                                    window: time.format(context),
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                        Text('Selected window: ${controller.focusWindow}'),
                        const SizedBox(height: 14),
                        const Text(
                          'App limits are optional. Control explains Android’s permissions before you choose to enable them.',
                        ),
                      ],
                    ),
                  ),
                  MomentumButton(
                    label: 'Start using Momentum',
                    busy: controller.isBusy,
                    onPressed: () => _finish(controller),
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
