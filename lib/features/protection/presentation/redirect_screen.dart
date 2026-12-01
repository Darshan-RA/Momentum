import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/momentum_button.dart';
import '../../psychology/data/message_catalog.dart';

/// Calm return prompt shown when the user comes back to the app mid-session.
/// Neutral wording, always dismissible, never blocks leaving or ending.
class RedirectScreen extends StatefulWidget {
  const RedirectScreen({super.key, required this.leaveCount});

  final int leaveCount;

  @override
  State<RedirectScreen> createState() => _RedirectScreenState();
}

class _RedirectScreenState extends State<RedirectScreen> {
  bool _breathing = false;

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final text = Theme.of(context).textTheme;
    final focus = deps.focus;
    final minutesLeft = (focus.remainingSeconds / 60).ceil();
    final task = deps.tasks.taskById(focus.session?.taskId);
    final what = focus.intention ?? task?.title;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Welcome back'),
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
                      MessageCatalog.returnMessage(widget.leaveCount),
                      style: text.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: Spacing.md),
                    Text(
                      what == null
                          ? 'You are about $minutesLeft minutes from finishing.'
                          : 'You are about $minutesLeft minutes from finishing: $what',
                    ),
                    if (_breathing) ...[
                      const SizedBox(height: Spacing.md),
                      const Text(MessageCatalog.breathing),
                    ],
                  ],
                ),
              ),
              MomentumButton(
                label: 'Return to focus',
                onPressed: () => Navigator.of(context).pop(),
              ),
              const SizedBox(height: Spacing.xs),
              MomentumButton(
                label: 'Take three breaths',
                style: MomentumButtonStyle.secondary,
                onPressed: () => setState(() => _breathing = true),
              ),
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop(); // close this first, then end
                  focus.endEarly();
                },
                child: const Text('End session'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
