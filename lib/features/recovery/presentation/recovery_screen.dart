import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/momentum_button.dart';
import '../../focus/domain/focus_session.dart';
import '../../focus/focus_screen.dart';
import '../../psychology/data/message_catalog.dart';
import '../../tasks/presentation/task_editor_screen.dart';
import '../domain/recovery_policy.dart';

/// Shown after an early end, or as Fresh Start Mode after missed days.
/// Never shames, never forces: every choice is optional.
class RecoveryScreen extends StatefulWidget {
  const RecoveryScreen({super.key, this.session});

  /// Null in Fresh Start Mode (no session was just ended).
  final FocusSession? session;

  @override
  State<RecoveryScreen> createState() => _RecoveryScreenState();
}

class _RecoveryScreenState extends State<RecoveryScreen> {
  static const List<String> _reasons = [
    'Got distracted',
    'Felt tired',
    'Task was unclear',
    'Something came up',
  ];

  String? _reason;
  bool _saved = false;

  Future<void> _startSmaller(int minutes) async {
    final deps = AppScope.of(context);
    final ok = await deps.recovery.startSmaller(
      minutes,
      taskId: widget.session?.taskId,
    );
    if (!mounted) {
      return;
    }
    if (ok) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const FocusScreen()),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not start a session right now.')),
      );
    }
  }

  Future<void> _saveReason(String reason) async {
    final s = widget.session;
    setState(() => _reason = reason);
    if (s == null) {
      return;
    }
    final ok = await AppScope.of(
      context,
    ).progress.saveReflection(sessionId: s.id, feedback: reason);
    if (mounted) {
      setState(() => _saved = ok);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final s = widget.session;
    final minutes = s == null ? 0 : s.actualSeconds ~/ 60;
    final plannedMinutes = s == null ? 10 : s.plannedSeconds ~/ 60;
    final smaller = s == null
        ? 10
        : RecoveryPolicy.smallerMinutes(plannedMinutes);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: s == null,
        title: Text(s == null ? 'Fresh start' : 'Session ended'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Spacing.screen),
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  children: [
                    Text(
                      s == null ? 'Welcome back' : 'That\u2019s okay',
                      style: text.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: Spacing.xs),
                    Text(
                      s == null
                          ? MessageCatalog.freshStart
                          : MessageCatalog.afterEarlyEnd(minutes),
                    ),
                    if (s != null) ...[
                      const SizedBox(height: Spacing.lg),
                      Text(
                        'What got in the way? (optional)',
                        style: text.titleSmall,
                      ),
                      const SizedBox(height: Spacing.xs),
                      Wrap(
                        spacing: Spacing.xs,
                        runSpacing: Spacing.xs,
                        children: [
                          for (final r in _reasons)
                            ChoiceChip(
                              label: Text(r),
                              selected: _reason == r,
                              onSelected: (_) => _saveReason(r),
                            ),
                        ],
                      ),
                      if (_saved)
                        const Padding(
                          padding: EdgeInsets.only(top: Spacing.xs),
                          child: Text('Noted. Thank you.'),
                        ),
                    ],
                  ],
                ),
              ),
              MomentumButton(
                label: 'Try a $smaller-minute session',
                onPressed: () => _startSmaller(smaller),
              ),
              const SizedBox(height: Spacing.xs),
              MomentumButton(
                label: 'Break the task into a smaller step',
                style: MomentumButtonStyle.secondary,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const TaskEditorScreen(),
                  ),
                ),
              ),
              const SizedBox(height: Spacing.xs),
              TextButton(
                onPressed: () =>
                    Navigator.of(context).popUntil((r) => r.isFirst),
                child: Text(s == null ? 'Not now' : 'Stop for today'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
