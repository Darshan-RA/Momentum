import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app_dependencies.dart';
import '../../app_scope.dart';
import '../../core/widgets/focus_atmosphere.dart';
import '../../core/theme/design_tokens.dart';
import '../../core/widgets/momentum_button.dart';
import '../progress/presentation/completion_screen.dart';
import '../protection/presentation/redirect_screen.dart';
import '../recovery/presentation/recovery_screen.dart';
import '../study/study_screen.dart';
import 'application/focus_controller.dart';
import 'domain/focus_session.dart';

/// Full-screen active session. Reads everything from FocusController; the
/// ticker here only asks the controller to re-check the time.
class FocusScreen extends StatefulWidget {
  const FocusScreen({super.key});

  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen> with WidgetsBindingObserver {
  late AppDependencies _deps;
  late FocusController _focus;
  Timer? _ticker;
  bool _ready = false;
  bool _routed = false;
  SessionState? _lastLimitState;
  bool _syncedLimits = false;
  bool _finalMinuteFeedback = false;
  bool _shieldActive = false;
  DateTime? _leftAt;
  int _leaveCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) {
      return;
    }
    _ready = true;
    _deps = AppScope.of(context);
    _focus = _deps.focus;
    _focus.addListener(_onChange);
    _ticker = Timer.periodic(
      const Duration(milliseconds: 250),
      (_) => _focus.tick(),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _onChange());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    unawaited(StudySounds.stop(fade: true).catchError((Object _) {}));
    if (_ready) {
      _focus.removeListener(_onChange);
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _leftAt = _deps.clock.now();
    } else if (state == AppLifecycleState.resumed) {
      _focus.tick();
      final left = _leftAt;
      _leftAt = null;
      if (left != null) {
        unawaited(_handleReturn(left));
      }
    }
  }

  Future<void> _handleReturn(DateTime left) async {
    String? action;
    try {
      action = await studyChannel.invokeMethod<String>('redirectAction');
    } on Exception {
      // The timer and return reminders also work without the Android bridge.
    }
    if (!mounted) return;
    if (action == 'pause' && _focus.session?.canPause == true) {
      await _focus.pause();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (_) => const _MindfulPause(),
      );
      if (mounted && _focus.session?.state == SessionState.paused) {
        await _focus.resume();
      }
    } else if (action != 'return') {
      _maybeShowReturnScreen(left);
    }
  }

  void _feedback({bool sound = false}) {
    final profile = _deps.profile.profile;
    if (profile.haptics) unawaited(HapticFeedback.selectionClick());
    if (sound && profile.soundEffects) {
      unawaited(
        studyChannel
            .invokeMethod<void>('feedbackSound')
            .catchError((Object _) {}),
      );
    }
  }

  void _maybeShowReturnScreen(DateTime left) {
    final s = _focus.session;
    if (!mounted || s == null || s.state != SessionState.running) {
      return;
    }
    if (!_deps.profile.profile.returnRemindersEnabled) {
      return;
    }
    if (_deps.clock.now().difference(left) < const Duration(seconds: 5)) {
      return;
    }
    _leaveCount++;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => RedirectScreen(leaveCount: _leaveCount),
      ),
    );
  }

  /// When the session finishes (by time or by the user), show the right screen.
  void _onChange() {
    if (!mounted) return;
    final state = _focus.session?.state;
    if (!_syncedLimits || _lastLimitState != state) {
      if (!_syncedLimits && state == SessionState.running) {
        _feedback(sound: true);
      }
      _syncedLimits = true;
      _lastLimitState = state;
      unawaited(
        studyChannel
            .invokeMethod<bool>('studyWindow', {
              'seconds': state == SessionState.running
                  ? _focus.remainingSeconds
                  : 0,
              'task': _deps.tasks.taskById(_focus.session?.taskId)?.title,
            })
            .then<void>((active) {
              if (mounted && _lastLimitState == state) {
                setState(() => _shieldActive = active == true);
              }
            })
            .catchError((Object _) {}),
      );
    }
    if (state == SessionState.running &&
        !_finalMinuteFeedback &&
        _focus.remainingSeconds <= 60 &&
        _focus.remainingSeconds > 0) {
      _finalMinuteFeedback = true;
      _feedback();
    }
    if (_routed || _focus.session != null) {
      return;
    }
    _routed = true;
    final done = _focus.lastFinished;
    if (done?.state == SessionState.completed) _feedback(sound: true);
    final navigator = Navigator.of(context);
    final self = ModalRoute.of(context);
    navigator.popUntil((route) => route == self); // close any dialog on top
    if (done == null) {
      navigator.pop();
      return;
    }
    navigator.pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => done.state == SessionState.completed
            ? CompletionScreen(session: done)
            : RecoveryScreen(session: done),
      ),
    );
  }

  Future<void> _confirmEnd() async {
    final end = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('End this session?'),
        content: const Text(
          'Your focused time so far is kept. You can start again any time.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep going'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('End session'),
          ),
        ],
      ),
    );
    if (end == true) {
      await _focus.endEarly();
    }
  }

  String _format(int totalSeconds) {
    final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _focus.session != null) {
          _confirmEnd();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('Focus'),
          actions: [
            IconButton(
              tooltip: 'Study sounds',
              icon: const Icon(Icons.headphones),
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                builder: (_) => const SafeArea(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: StudySounds(),
                  ),
                ),
              ),
            ),
          ],
        ),
        body: FocusAtmosphere(
          aurora: true,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(Spacing.screen),
              child: ListenableBuilder(
                listenable: _focus,
                builder: (context, _) => _body(context),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final s = _focus.session;
    if (s == null) {
      return const SizedBox.shrink();
    }
    final paused = s.state == SessionState.paused;
    final task = _deps.tasks.taskById(s.taskId);
    final intention = _focus.intention;
    final plan = _focus.plan;
    return ListView(
      children: [
        const SizedBox(height: 14),
        if (task != null) ...[
          Text('Focusing on', style: text.labelLarge),
          const SizedBox(height: Spacing.xs),
          Text(
            task.title,
            style: text.titleLarge,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: Spacing.sm),
        ],
        if (intention != null)
          Text(intention, textAlign: TextAlign.center, style: text.bodyLarge),
        const SizedBox(height: Spacing.md),
        Text(
          paused ? 'Paused' : 'Stay with one thing',
          textAlign: TextAlign.center,
          style: text.titleMedium,
        ),
        const SizedBox(height: Spacing.md),
        Center(
          child: MomentumRing(
            size: (MediaQuery.sizeOf(context).width - 56).clamp(140.0, 248.0),
            progress: 1 - _focus.remainingSeconds / s.plannedSeconds,
            child: FittedBox(
              child: Semantics(
                label: '${_focus.remainingSeconds ~/ 60} minutes remaining',
                child: Text(
                  _format(_focus.remainingSeconds),
                  key: const Key('timer'),
                  style: text.displayLarge?.copyWith(
                    fontFamily: 'JetBrains Mono',
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: Spacing.sm),
        Text(
          _shieldActive && !paused
              ? 'Distraction shield active'
              : 'Distraction shield idle',
          textAlign: TextAlign.center,
          style: text.bodySmall,
        ),
        if (plan != null) ...[
          const SizedBox(height: Spacing.md),
          Text(
            'If-then plan: $plan',
            textAlign: TextAlign.center,
            style: text.bodyMedium,
          ),
        ],
        if (_deps.profile.profile.browserFreePledge) ...[
          const SizedBox(height: Spacing.sm),
          Text(
            'Your pledge: stay out of the browser.',
            textAlign: TextAlign.center,
            style: text.bodySmall,
          ),
        ],
        const SizedBox(height: Spacing.lg),
        if (paused)
          MomentumButton(label: 'Resume', onPressed: _focus.resume)
        else
          MomentumButton(
            label: 'Pause (${s.pausesLeft} left)',
            onPressed: s.canPause ? _focus.pause : null,
          ),
        const SizedBox(height: Spacing.sm),
        MomentumButton(
          label: 'End',
          style: MomentumButtonStyle.secondary,
          onPressed: () => _focus.endEarly(),
        ),
      ],
    );
  }
}

class _MindfulPause extends StatefulWidget {
  const _MindfulPause();

  @override
  State<_MindfulPause> createState() => _MindfulPauseState();
}

class _MindfulPauseState extends State<_MindfulPause> {
  late final DateTime _endsAt;
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _endsAt = DateTime.now().add(const Duration(minutes: 2));
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (!DateTime.now().isBefore(_endsAt)) {
        Navigator.of(context).pop();
      } else {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seconds = _endsAt.difference(DateTime.now()).inSeconds.clamp(0, 120);
    return AlertDialog(
      title: const Text('Mindful pause'),
      content: Text('Relax your shoulders and breathe. $seconds seconds left.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Return to focus'),
        ),
      ],
    );
  }
}
