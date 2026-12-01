import 'package:flutter/foundation.dart';

import '../../../core/ids.dart';
import '../../../core/time/clock.dart';
import '../../../services/notification_service.dart';
import '../../contract/domain/focus_contract.dart';
import '../domain/focus_session.dart';
import '../domain/session_repository.dart';

/// Owns the single active session. The UI only calls one action at a time:
/// start, pause, resume, tick, complete or endEarly.
class FocusController extends ChangeNotifier {
  FocusController({
    required SessionRepository repo,
    required Clock clock,
    NotificationService notifications = const NoopNotificationService(),
  }) : _repo = repo,
       _clock = clock,
       _notifications = notifications;

  static const Duration heartbeatEvery = Duration(seconds: 10);

  final SessionRepository _repo;
  final Clock _clock;
  final NotificationService _notifications;

  /// Wired in AppDependencies (protection, progress refresh, sync).
  Future<void> Function(FocusSession)? onStarted;
  Future<void> Function(FocusSession)? onFinished;

  FocusSession? _session;
  FocusSession? lastFinished;
  String? _liveIntention;
  String? _livePlan;
  bool _starting = false;

  DateTime _now() => _clock.now().toUtc();

  FocusSession? get session => _session;
  bool get hasActive => _session != null;
  int get remainingSeconds => _session?.remainingSecondsAt(_now()) ?? 0;
  int get activeSeconds => _session?.activeSecondsAt(_now()) ?? 0;

  /// Intention is shown during the session even if the user chose not to save it.
  String? get intention => _session?.intention ?? _liveIntention;
  String? get plan => _session?.plan ?? _livePlan;

  /// After a process restart a running session is paused at the last time the
  /// app was seen, so time while the app was closed is never claimed as focus.
  Future<void> restore() async {
    var s = await _repo.activeSession();
    if (s == null) {
      return;
    }
    if (s.state == SessionState.running) {
      final seen = s.lastSeenAt ?? s.runningSince ?? _now();
      s = s.closeSegmentAt(seen);
      await _repo.save(s);
    }
    _session = s;
    await _notifications.cancel();
    notifyListeners();
  }

  Future<bool> start(FocusContract contract) async {
    if (_session != null || _starting) {
      return false;
    }
    if (FocusContract.validateMinutes(contract.durationMinutes) != null) {
      return false;
    }
    _starting = true;
    try {
      final now = _now();
      final s = FocusSession(
        id: newId(),
        taskId: contract.taskId,
        plannedSeconds: contract.durationMinutes * 60,
        startedAt: now,
        state: SessionState.running,
        intention: contract.saveIntention ? contract.intentionClean : null,
        plan: contract.saveIntention ? contract.planClean : null,
        protectionMode: contract.protectionMode,
        runningSince: now,
        lastSeenAt: now,
      );
      try {
        await _repo.save(s);
      } catch (e) {
        debugPrint('Could not save new session: $e');
        return false;
      }
      _session = s;
      _liveIntention = contract.intentionClean;
      _livePlan = contract.planClean;
      lastFinished = null;
      await _notifications.scheduleCompletion(
        at: now.add(Duration(seconds: s.plannedSeconds)),
      );
      await onStarted?.call(s);
      notifyListeners();
      return true;
    } finally {
      _starting = false;
    }
  }

  Future<bool> pause() async {
    final s = _session;
    if (s == null || !s.canPause) {
      return false;
    }
    final paused = s.pause(_now());
    _session = paused;
    notifyListeners();
    await _persistQuietly(paused);
    await _notifications.cancel();
    return true;
  }

  Future<bool> resume() async {
    final s = _session;
    if (s == null || s.state != SessionState.paused) {
      return false;
    }
    final now = _now();
    final running = s.resume(now);
    _session = running;
    notifyListeners();
    await _persistQuietly(running);
    await _notifications.scheduleCompletion(
      at: now.add(Duration(seconds: running.remainingSecondsAt(now))),
    );
    return true;
  }

  /// Called by the screen's ticker and when the app returns to the foreground.
  Future<void> tick() async {
    final s = _session;
    if (s == null || s.state != SessionState.running) {
      return;
    }
    final now = _now();
    if (s.remainingSecondsAt(now) <= 0) {
      await complete();
      return;
    }
    final seen = s.lastSeenAt;
    if (seen == null || now.difference(seen) >= heartbeatEvery) {
      final beat = s.heartbeat(now);
      _session = beat;
      await _persistQuietly(beat);
    }
    notifyListeners();
  }

  /// Completes only when time is really up, and only once.
  Future<FocusSession?> complete() async {
    final s = _session;
    if (s == null || s.state != SessionState.running) {
      return null;
    }
    final now = _now();
    if (s.remainingSecondsAt(now) > 0) {
      return null;
    }
    return _finish(s, s.complete(now));
  }

  /// Explicit user action. Actual focused time is kept, never labelled completed.
  Future<FocusSession?> endEarly() async {
    final s = _session;
    if (s == null) {
      return null;
    }
    return _finish(s, s.endEarly(_now()));
  }

  Future<FocusSession?> _finish(FocusSession before, FocusSession done) async {
    // Claim the session synchronously: a second call finds nothing to finish,
    // so a session can never be counted twice.
    _session = null;
    try {
      await _repo.save(done);
    } catch (e) {
      debugPrint('Could not save finished session: $e');
      _session = before;
      notifyListeners();
      return null;
    }
    lastFinished = done;
    _liveIntention = null;
    _livePlan = null;
    await _notifications.cancel();
    await onFinished?.call(done);
    notifyListeners();
    return done;
  }

  Future<void> _persistQuietly(FocusSession s) async {
    try {
      await _repo.save(s);
    } catch (e) {
      debugPrint('Could not persist session: $e');
    }
  }
}
