import 'dart:async';

import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/theme/design_tokens.dart';
import '../../core/widgets/momentum_button.dart';

/// Simple break countdown. Not saved: breaks are rest, not study data.
class BreakScreen extends StatefulWidget {
  const BreakScreen({super.key, required this.minutes});

  final int minutes;

  @override
  State<BreakScreen> createState() => _BreakScreenState();
}

class _BreakScreenState extends State<BreakScreen> {
  Timer? _ticker;
  DateTime? _deadline;
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) {
      return;
    }
    _ready = true;
    final clock = AppScope.of(context).clock;
    _deadline = clock.now().add(Duration(minutes: widget.minutes));
    _ticker = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final clock = AppScope.of(context).clock;
    final text = Theme.of(context).textTheme;
    final left = _deadline!.difference(clock.now());
    final over = left.isNegative || left == Duration.zero;
    final secs = over ? 0 : left.inSeconds;
    final label =
        '${(secs ~/ 60).toString().padLeft(2, '0')}:${(secs % 60).toString().padLeft(2, '0')}';
    return Scaffold(
      appBar: AppBar(title: const Text('Break')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Spacing.screen),
          child: Column(
            children: [
              const Spacer(),
              Text(
                over ? 'Break over' : 'Rest your eyes and stretch',
                style: text.titleMedium,
              ),
              const SizedBox(height: Spacing.md),
              Text(
                label,
                style: text.displayLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontFamily: 'JetBrains Mono',
                ),
              ),
              const Spacer(),
              MomentumButton(
                label: over ? 'Back to Home' : 'Skip break',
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
