import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/momentum_button.dart';
import '../../../core/widgets/momentum_card.dart';
import 'room_lobby_screen.dart';

/// Create or join an invite-only room. No public discovery, no rankings, no chat.
class RoomsScreen extends StatefulWidget {
  const RoomsScreen({super.key});

  @override
  State<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends State<RoomsScreen> {
  final TextEditingController _code = TextEditingController();
  int _minutes = 25;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _open(Future<bool> Function() action) async {
    final ok = await action();
    if (!mounted) {
      return;
    }
    if (ok) {
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const RoomLobbyScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final rooms = AppScope.of(context).rooms!;
    final text = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: rooms,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(title: const Text('Rooms')),
          body: ListView(
            padding: const EdgeInsets.all(Spacing.screen),
            children: [
              if (rooms.inRoom)
                MomentumCard(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const RoomLobbyScreen(),
                    ),
                  ),
                  child: const Text('You are in a room. Tap to return.'),
                ),
              Text('Create a room', style: text.titleMedium),
              const SizedBox(height: Spacing.xs),
              Wrap(
                spacing: Spacing.xs,
                runSpacing: Spacing.xs,
                children: [
                  for (final m in const [15, 25, 50])
                    ChoiceChip(
                      label: Text('$m min'),
                      selected: _minutes == m,
                      onSelected: (_) => setState(() => _minutes = m),
                    ),
                ],
              ),
              const SizedBox(height: Spacing.sm),
              MomentumButton(
                label: 'Create room',
                busy: rooms.busy,
                onPressed: () => _open(() => rooms.create(_minutes)),
              ),
              const SizedBox(height: Spacing.lg),
              Text('Join with an invite code', style: text.titleMedium),
              const SizedBox(height: Spacing.xs),
              TextField(
                controller: _code,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(labelText: 'Invite code'),
              ),
              const SizedBox(height: Spacing.sm),
              MomentumButton(
                label: 'Join room',
                style: MomentumButtonStyle.secondary,
                onPressed: () => _open(() => rooms.join(_code.text)),
              ),
              if (rooms.error != null)
                Padding(
                  padding: const EdgeInsets.only(top: Spacing.sm),
                  child: Text(
                    rooms.error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              const SizedBox(height: Spacing.lg),
              const Text(
                'Rooms are invite-only, up to 8 people, with a shared timer. There are no rankings and no open chat.',
              ),
            ],
          ),
        );
      },
    );
  }
}

class SoloRoomsScreen extends StatelessWidget {
  const SoloRoomsScreen({super.key, required this.onStart});
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Focus Rooms')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        MomentumCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Solo focus', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              const Text('Make a little time for the work you want to do.'),
              const SizedBox(height: 16),
              MomentumButton(label: 'Plan a solo session', onPressed: onStart),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const ListTile(
          leading: Icon(Icons.groups_outlined),
          title: Text('Friend rooms'),
          subtitle: Text(
            'Invite-only rooms need a connected room service. Solo focus is available offline.',
          ),
        ),
      ],
    ),
  );
}
