import 'dart:math';

enum RoomPhase { lobby, running, ended }

class FocusRoom {
  const FocusRoom({
    required this.id,
    required this.hostId,
    required this.inviteToken,
    required this.inviteExpiresAt,
    required this.phase,
    required this.durationMinutes,
    required this.createdAt,
    this.startsAt,
    this.endsAt,
  });

  static const int maxParticipants = 8;
  static const Duration inviteLifetime = Duration(hours: 24);
  static const Duration startCountdown = Duration(seconds: 5);
  static const String _alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  static String generateToken([Random? random]) {
    final r = random ?? Random.secure();
    return List.generate(
      8,
      (_) => _alphabet[r.nextInt(_alphabet.length)],
    ).join();
  }

  final String id;
  final String hostId;
  final String inviteToken;
  final DateTime inviteExpiresAt;
  final RoomPhase phase;
  final int durationMinutes;
  final DateTime createdAt;
  final DateTime? startsAt;
  final DateTime? endsAt;

  FocusRoom copyWith({
    String? hostId,
    RoomPhase? phase,
    DateTime? startsAt,
    DateTime? endsAt,
  }) => FocusRoom(
    id: id,
    hostId: hostId ?? this.hostId,
    inviteToken: inviteToken,
    inviteExpiresAt: inviteExpiresAt,
    phase: phase ?? this.phase,
    durationMinutes: durationMinutes,
    createdAt: createdAt,
    startsAt: startsAt ?? this.startsAt,
    endsAt: endsAt ?? this.endsAt,
  );

  bool inviteValidAt(DateTime now) => now.isBefore(inviteExpiresAt);

  /// Everyone derives the same state from the shared start/end timestamps,
  /// so no countdown ticks are ever broadcast.
  RoomPhase phaseAt(DateTime now) {
    if (phase != RoomPhase.running) {
      return phase;
    }
    final end = endsAt;
    return (end != null && !now.isBefore(end))
        ? RoomPhase.ended
        : RoomPhase.running;
  }

  Duration startsInAt(DateTime now) {
    final s = startsAt;
    if (s == null || !now.isBefore(s)) {
      return Duration.zero;
    }
    return s.difference(now);
  }

  Duration remainingAt(DateTime now) {
    final s = startsAt;
    final e = endsAt;
    if (s == null || e == null || now.isBefore(s)) {
      return Duration(minutes: durationMinutes);
    }
    final left = e.difference(now);
    return left.isNegative ? Duration.zero : left;
  }
}
