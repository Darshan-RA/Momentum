import 'dart:math' as math;

enum SessionState { running, paused, completed, endedEarly }

/// Immutable session with pure transitions (no Flutter, no storage, no clock).
/// All timestamps are UTC. Active time is stored as seconds already banked
/// ([actualSeconds]) plus the currently running segment ([runningSince]),
/// so a pause never counts as focus time.
class FocusSession {
  const FocusSession({
    required this.id,
    required this.plannedSeconds,
    required this.startedAt,
    required this.state,
    this.taskId,
    this.actualSeconds = 0,
    this.endedAt,
    this.intention,
    this.plan,
    this.protectionMode = 'reminders',
    this.pauseCount = 0,
    this.runningSince,
    this.lastSeenAt,
  });

  static const int maxPauses = 2;

  final String id;
  final String? taskId;
  final int plannedSeconds;
  final int actualSeconds;
  final DateTime startedAt;
  final DateTime? endedAt;
  final SessionState state;
  final String? intention;
  final String? plan;
  final String protectionMode;
  final int pauseCount;
  final DateTime? runningSince;
  final DateTime? lastSeenAt;

  bool get isActive =>
      state == SessionState.running || state == SessionState.paused;
  bool get canPause => state == SessionState.running && pauseCount < maxPauses;
  int get pausesLeft => math.max(0, maxPauses - pauseCount);

  /// Active (focused) seconds at [now]. A clock moved backwards adds nothing.
  int activeSecondsAt(DateTime now) {
    var secs = actualSeconds;
    final since = runningSince;
    if (state == SessionState.running && since != null) {
      final delta = now.difference(since).inSeconds;
      secs += delta < 0 ? 0 : delta;
    }
    return math.min(secs, plannedSeconds);
  }

  int remainingSecondsAt(DateTime now) => plannedSeconds - activeSecondsAt(now);

  FocusSession pause(DateTime now) {
    _require(canPause, 'pause');
    return _copy(
      state: SessionState.paused,
      actualSeconds: activeSecondsAt(now),
      clearRunningSince: true,
      pauseCount: pauseCount + 1,
      lastSeenAt: now,
    );
  }

  FocusSession resume(DateTime now) {
    _require(state == SessionState.paused, 'resume');
    return _copy(
      state: SessionState.running,
      runningSince: now,
      lastSeenAt: now,
    );
  }

  FocusSession complete(DateTime now) {
    _require(state == SessionState.running, 'complete');
    return _copy(
      state: SessionState.completed,
      actualSeconds: plannedSeconds,
      clearRunningSince: true,
      endedAt: now,
      lastSeenAt: now,
    );
  }

  FocusSession endEarly(DateTime now) {
    _require(isActive, 'end');
    return _copy(
      state: SessionState.endedEarly,
      actualSeconds: activeSecondsAt(now),
      clearRunningSince: true,
      endedAt: now,
      lastSeenAt: now,
    );
  }

  FocusSession heartbeat(DateTime now) => _copy(lastSeenAt: now);

  /// Used after a process restart: bank time only up to [lastSeen] (the app was
  /// not running afterwards, so that time is not claimed) and wait for the user.
  FocusSession closeSegmentAt(DateTime lastSeen) {
    if (state != SessionState.running) {
      return this;
    }
    return _copy(
      state: SessionState.paused,
      actualSeconds: activeSecondsAt(lastSeen),
      clearRunningSince: true,
      lastSeenAt: lastSeen,
    );
  }

  void _require(bool ok, String action) {
    if (!ok) {
      throw StateError('Cannot $action a session that is ${state.name}');
    }
  }

  FocusSession _copy({
    SessionState? state,
    int? actualSeconds,
    DateTime? endedAt,
    int? pauseCount,
    DateTime? runningSince,
    bool clearRunningSince = false,
    DateTime? lastSeenAt,
  }) {
    return FocusSession(
      id: id,
      taskId: taskId,
      plannedSeconds: plannedSeconds,
      startedAt: startedAt,
      state: state ?? this.state,
      actualSeconds: actualSeconds ?? this.actualSeconds,
      endedAt: endedAt ?? this.endedAt,
      intention: intention,
      plan: plan,
      protectionMode: protectionMode,
      pauseCount: pauseCount ?? this.pauseCount,
      runningSince: clearRunningSince
          ? null
          : (runningSince ?? this.runningSince),
      lastSeenAt: lastSeenAt ?? this.lastSeenAt,
    );
  }
}
