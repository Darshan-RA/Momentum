import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/momentum_button.dart';
import '../domain/focus_room.dart';

/// Shared timer derived from the room's start/end timestamps (no tick broadcasts).
class RoomFocusScreen extends StatefulWidget {
  const RoomFocusScreen({super.key});

  @override
  State<RoomFocusScreen> createState() => _RoomFocusScreenState();
}

class _RoomFocusScreenState extends State<RoomFocusScreen> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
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
    final rooms = AppScope.of(context).rooms!;
    final text = Theme.of(context).textTheme;
    final snap = rooms.snapshot;
    if (snap == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final room = snap.room;
    final now = rooms.now;
    final phase = room.phaseAt(now);
    final starting = room.startsInAt(now);
    final left = room.remainingAt(now);
    final secs = left.inSeconds;
    final clockText =
        '${(secs ~/ 60).toString().padLeft(2, '0')}:${(secs % 60).toString().padLeft(2, '0')}';
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Focus room'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Spacing.screen),
          child: Column(
            children: [
              const Spacer(),
              Text(
                phase == RoomPhase.ended
                    ? 'Session complete'
                    : starting > Duration.zero
                    ? 'Starting in ${starting.inSeconds + 1}'
                    : 'Focus together',
                style: text.titleMedium,
              ),
              const SizedBox(height: Spacing.md),
              Text(
                phase == RoomPhase.ended ? '00:00' : clockText,
                style: text.displayLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: Spacing.md),
              Text('${snap.participants.length} people in this room'),
              const Spacer(),
              MomentumButton(
                label: phase == RoomPhase.ended ? 'Done' : 'Leave room',
                style: phase == RoomPhase.ended
                    ? MomentumButtonStyle.primary
                    : MomentumButtonStyle.secondary,
                onPressed: () => rooms.leave(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
