import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app_dependencies.dart';
import '../../../app_scope.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/momentum_button.dart';
import '../../../core/widgets/momentum_card.dart';
import '../../../data/sync/synced_session.dart';
import '../application/auth_controller.dart';

/// Optional account, sync consent, export and deletion. Guest mode needs none of this.
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _snack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _exportLocal() async {
    final deps = AppScope.of(context);
    final sessions = await deps.sessions.finishedSessions();
    final json = const JsonEncoder.withIndent('  ').convert({
      'exportedAt': deps.clock.now().toUtc().toIso8601String(),
      'sessions': sessions.map((s) => SyncedSession.from(s).toMap()).toList(),
    });
    await Clipboard.setData(ClipboardData(text: json));
    if (mounted) {
      _snack('Copied your session data to the clipboard.');
    }
  }

  Future<void> _setSync(bool on) async {
    final deps = AppScope.of(context);
    final ok = await deps.profile.update(
      deps.profile.profile.copyWith(cloudSyncEnabled: on),
    );
    if (ok && on) {
      await deps.sync.enqueueAllFinished(); // guest-to-account migration
      await deps.sync.flush();
    }
  }

  Future<void> _delete() async {
    final deps = AppScope.of(context);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete account?'),
        content: const Text(
          'This deletes your account and the synced session data in the cloud. Data on this device is kept.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) {
      return;
    }
    final ok = await deps.auth.deleteAccount(
      purgeCloudData: deps.sync.deleteCloudData,
    );
    if (!mounted) {
      return;
    }
    if (ok) {
      await deps.profile.update(
        deps.profile.profile.copyWith(cloudSyncEnabled: false),
      );
      _snack('Account deleted.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final auth = deps.auth;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Account and data')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([auth, deps.profile]),
          builder: (context, _) {
            return ListView(
              padding: const EdgeInsets.all(Spacing.screen),
              children: [
                if (!auth.configured)
                  const MomentumCard(
                    child: Text(
                      'Accounts, sync and study rooms are not set up in this build. Momentum works fully without them, and all your data stays on this device.',
                    ),
                  )
                else if (auth.user == null)
                  ..._signedOut(auth)
                else
                  ..._signedIn(deps, text),
                const SizedBox(height: Spacing.lg),
                Text('Your data', style: text.titleMedium),
                const SizedBox(height: Spacing.xs),
                const Text(
                  'Export copies your session counts and times as text. Intentions, reflections and notes are never synced.',
                ),
                const SizedBox(height: Spacing.sm),
                MomentumButton(
                  label: 'Export my session data',
                  style: MomentumButtonStyle.secondary,
                  onPressed: _exportLocal,
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  List<Widget> _signedOut(AuthController auth) {
    return [
      TextField(
        controller: _email,
        keyboardType: TextInputType.emailAddress,
        decoration: const InputDecoration(labelText: 'Email'),
      ),
      const SizedBox(height: Spacing.sm),
      TextField(
        controller: _password,
        obscureText: true,
        decoration: const InputDecoration(
          labelText: 'Password (8+ characters)',
        ),
      ),
      if (auth.error != null)
        Padding(
          padding: const EdgeInsets.only(top: Spacing.xs),
          child: Text(
            auth.error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      const SizedBox(height: Spacing.md),
      MomentumButton(
        label: 'Sign in',
        busy: auth.busy,
        onPressed: () => auth.signIn(_email.text, _password.text),
      ),
      const SizedBox(height: Spacing.xs),
      MomentumButton(
        label: 'Create account',
        style: MomentumButtonStyle.secondary,
        onPressed: () => auth.register(_email.text, _password.text),
      ),
    ];
  }

  List<Widget> _signedIn(AppDependencies deps, TextTheme text) {
    final p = deps.profile.profile;
    return [
      Text(
        'Signed in as ${deps.auth.user?.email ?? 'your account'}',
        style: text.titleMedium,
      ),
      const SizedBox(height: Spacing.sm),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Sync my sessions'),
        subtitle: const Text(
          'Uploads counts and times only: no intentions, moods, notes or browsing data.',
        ),
        value: p.cloudSyncEnabled,
        onChanged: _setSync,
      ),
      MomentumButton(
        label: 'Sync now',
        style: MomentumButtonStyle.secondary,
        onPressed: () async {
          final sent = await deps.sync.flush();
          if (mounted) {
            _snack(
              sent == 0
                  ? 'Nothing to sync right now.'
                  : 'Synced $sent sessions.',
            );
          }
        },
      ),
      const SizedBox(height: Spacing.xs),
      MomentumButton(
        label: 'Sign out',
        style: MomentumButtonStyle.secondary,
        onPressed: () => deps.auth.signOut(),
      ),
      TextButton(
        onPressed: _delete,
        child: const Text('Delete account and cloud data'),
      ),
    ];
  }
}
