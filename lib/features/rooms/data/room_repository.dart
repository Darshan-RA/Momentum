import '../../auth/domain/auth_gateway.dart';
import '../domain/focus_room.dart';
import '../domain/room_participant.dart';

enum RoomError {
  notFound,
  expired,
  full,
  notMember,
  notHost,
  alreadyStarted,
  notEnoughMembers,
}

class RoomException implements Exception {
  const RoomException(this.error);

  final RoomError error;

  @override
  String toString() => 'RoomException(${error.name})';
}

class RoomSnapshot {
  const RoomSnapshot({required this.room, required this.participants});

  final FocusRoom room;
  final List<RoomParticipant> participants;

  int get readyCount => participants.where((p) => p.ready).length;
}

/// Invite-only rooms. Implementations MUST enforce membership and host rules
/// on the server side (see firestore.rules); the UI is not a security boundary.
abstract class RoomRepository {
  Future<FocusRoom> createRoom({
    required CloudUser host,
    required int durationMinutes,
    required DateTime now,
  });

  Future<FocusRoom> joinByToken({
    required CloudUser user,
    required String token,
    required DateTime now,
  });

  /// Emits the current state, then every change. Errors with notMember for outsiders.
  Stream<RoomSnapshot> watch({required String roomId, required String userId});

  Future<void> setReady({
    required String roomId,
    required String userId,
    required bool ready,
  });

  /// Leaving is immediate. If the host leaves, the longest-standing member
  /// becomes host; if nobody remains, the room ends.
  Future<void> leave({required String roomId, required String userId});

  Future<void> start({
    required String roomId,
    required String userId,
    required DateTime now,
  });

  Future<void> removeParticipant({
    required String roomId,
    required String hostId,
    required String targetUserId,
  });

  Future<void> report({
    required String roomId,
    required String reporterId,
    required String targetUserId,
    required String reason,
  });
}
