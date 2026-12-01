import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app_scope.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/momentum_button.dart';
import '../../../core/widgets/momentum_card.dart';
import '../application/room_controller.dart';
import '../domain/focus_room.dart';
import 'room_focus_screen.dart';

class RoomLobbyScreen extends StatelessWidget {
  const RoomLobbyScreen({super.key});

  Future<void> _report(BuildContext context, String userId) async {
    final rooms = AppScope.of(context).rooms!;
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Report this participant'),
        children: [
          for (final r in const ['Inappropriate behaviour', 'Spam', 'Other'])
            SimpleDialogOption(
              onPressed: () => Navigator.of(dialogContext).pop(r),
              child: Text(r),
            ),
        ],
      ),
    );
    if (reason != null) {
      await rooms.report(userId, reason);
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Report sent.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final rooms = AppScope.of(context).rooms!;
    final text = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: rooms,
      builder: (context, _) {
        final snap = rooms.snapshot;
        if (snap == null) {
          // Left, removed, or the room ended: return to the Rooms tab.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted && Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
          });
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final room = snap.room;
        final phase = room.phaseAt(rooms.now);
        if (phase != RoomPhase.lobby) {
          return const RoomFocusScreen();
        }
        final me = rooms.userId;
        return Scaffold(
          appBar: AppBar(title: const Text('Room lobby')),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(Spacing.screen),
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      children: [
                        MomentumCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Invite code', style: text.labelLarge),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      room.inviteToken,
                                      style: text.headlineMedium?.copyWith(
                                        letterSpacing: 3,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Copy invite code',
                                    icon: const Icon(Icons.copy),
                                    onPressed: () => Clipboard.setData(
                                      ClipboardData(text: room.inviteToken),
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                '${room.durationMinutes}-minute session. Invite expires after 24 hours.',
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: Spacing.md),
                        Text(
                          '${snap.participants.length} of ${FocusRoom.maxParticipants} here, ${snap.readyCount} ready',
                          style: text.titleMedium,
                        ),
                        const SizedBox(height: Spacing.xs),
                        for (var i = 0; i < snap.participants.length; i++)
                          _member(
                            context,
                            rooms,
                            snap.participants[i].userId,
                            snap.participants[i].ready,
                            i,
                            me,
                          ),
                      ],
                    ),
                  ),
                  if (rooms.error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: Spacing.xs),
                      child: Text(
                        rooms.error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  MomentumButton(
                    label: 'I\u2019m ready',
                    style: MomentumButtonStyle.secondary,
                    onPressed: () {
                      final mine = snap.participants
                          .where((p) => p.userId == me)
                          .first;
                      rooms.setReady(!mine.ready);
                    },
                  ),
                  if (rooms.isHost) ...[
                    const SizedBox(height: Spacing.xs),
                    MomentumButton(
                      label: 'Start session',
                      busy: rooms.busy,
                      onPressed: rooms.start,
                    ),
                  ],
                  TextButton(
                    onPressed: () async {
                      await rooms.leave();
                    },
                    child: const Text('Leave room'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _member(
    BuildContext context,
    RoomController rooms,
    String userId,
    bool ready,
    int index,
    String? me,
  ) {
    final isMe = userId == me;
    final label = isMe ? 'You' : 'Member ${index + 1}';
    return Card(
      child: ListTile(
        leading: Icon(ready ? Icons.check_circle : Icons.circle_outlined),
        title: Text(label),
        subtitle: Text(ready ? 'Ready' : 'Not ready yet'),
        trailing: isMe
            ? null
            : PopupMenuButton<String>(
                tooltip: 'Member options',
                onSelected: (v) {
                  if (v == 'remove') {
                    rooms.remove(userId);
                  } else {
                    _report(context, userId);
                  }
                },
                itemBuilder: (_) => [
                  if (rooms.isHost)
                    const PopupMenuItem<String>(
                      value: 'remove',
                      child: Text('Remove'),
                    ),
                  const PopupMenuItem<String>(
                    value: 'report',
                    child: Text('Report'),
                  ),
                ],
              ),
      ),
    );
  }
}
