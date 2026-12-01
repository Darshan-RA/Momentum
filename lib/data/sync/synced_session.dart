import '../../features/focus/domain/focus_session.dart';

/// The ONLY fields that ever leave the device: counts and times.
/// Intentions, plans, reflections, moods and tasks are never synced.
class SyncedSession {
  const SyncedSession({
    required this.id,
    required this.plannedSeconds,
    required this.actualSeconds,
    required this.startedAt,
    required this.state,
    this.endedAt,
  });

  factory SyncedSession.from(FocusSession s) => SyncedSession(
    id: s.id,
    plannedSeconds: s.plannedSeconds,
    actualSeconds: s.actualSeconds,
    startedAt: s.startedAt,
    endedAt: s.endedAt,
    state: s.state.name,
  );

  final String id;
  final int plannedSeconds;
  final int actualSeconds;
  final DateTime startedAt;
  final DateTime? endedAt;
  final String state;

  Map<String, Object?> toMap() => {
    'id': id,
    'plannedSeconds': plannedSeconds,
    'actualSeconds': actualSeconds,
    'startedAt': startedAt.toUtc().toIso8601String(),
    'endedAt': endedAt?.toUtc().toIso8601String(),
    'state': state,
  };
}
