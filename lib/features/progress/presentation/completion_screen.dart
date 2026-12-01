import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/momentum_button.dart';
import '../../../core/widgets/focus_atmosphere.dart';
import '../../focus/break_screen.dart';
import '../../focus/domain/focus_session.dart';
import '../domain/reward_policy.dart';

/// Shows actual focused time, optional points, and an optional reflection.
class CompletionScreen extends StatefulWidget {
  const CompletionScreen({super.key, required this.session});

  final FocusSession session;

  @override
  State<CompletionScreen> createState() => _CompletionScreenState();
}

class _CompletionScreenState extends State<CompletionScreen> {
  static const List<String> _options = [
    'Focused',
    'A bit distracted',
    'Too long',
    'Just right',
  ];

  final TextEditingController _note = TextEditingController();
  String? _feedback;
  bool _saved = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final ok = await AppScope.of(context).progress.saveReflection(
      sessionId: widget.session.id,
      feedback: _feedback,
      note: _note.text,
    );
    if (!mounted) {
      return;
    }
    if (ok) {
      setState(() => _saved = true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save your reflection.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final text = Theme.of(context).textTheme;
    final minutes = widget.session.actualSeconds ~/ 60;
    final profile = deps.profile.profile;
    final breakMinutes = deps.progress.longBreakDue ? 15 : 5;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Done'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Spacing.screen),
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  children: [
                    Center(
                      child: MomentumRing(
                        progress: 1,
                        size: 122,
                        child: Icon(
                          Icons.check_rounded,
                          size: 45,
                          color: Theme.of(context).colorScheme.tertiary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Session complete',
                      style: text.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: Spacing.xs),
                    Text('You focused for $minutes minutes. Nicely done.'),
                    if (profile.rewardsEnabled) ...[
                      const SizedBox(height: Spacing.xs),
                      Text('+${RewardPolicy.pointsPerSession} Momentum points'),
                    ],
                    const SizedBox(height: Spacing.lg),
                    Text('How did it go? (optional)', style: text.titleMedium),
                    const SizedBox(height: Spacing.xs),
                    Wrap(
                      spacing: Spacing.xs,
                      runSpacing: Spacing.xs,
                      children: [
                        for (final o in _options)
                          ChoiceChip(
                            label: Text(o),
                            selected: _feedback == o,
                            onSelected: (_) => setState(() {
                              _feedback = _feedback == o ? null : o;
                              _saved = false;
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: Spacing.sm),
                    TextField(
                      controller: _note,
                      onChanged: (_) => setState(() => _saved = false),
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'A private note (optional)',
                      ),
                    ),
                    const SizedBox(height: Spacing.sm),
                    if (_feedback != null || _note.text.trim().isNotEmpty)
                      MomentumButton(
                        label: _saved ? 'Saved' : 'Save reflection',
                        style: MomentumButtonStyle.secondary,
                        onPressed: _saved ? null : _save,
                      ),
                  ],
                ),
              ),
              MomentumButton(
                label: 'Take a $breakMinutes-minute break',
                onPressed: () => Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (_) => BreakScreen(minutes: breakMinutes),
                  ),
                ),
              ),
              const SizedBox(height: Spacing.xs),
              MomentumButton(
                label: 'Back to Home',
                style: MomentumButtonStyle.secondary,
                onPressed: () =>
                    Navigator.of(context).popUntil((r) => r.isFirst),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
