class RoomParticipant {
  const RoomParticipant({
    required this.roomId,
    required this.userId,
    required this.joinedAt,
    this.ready = false,
  });

  final String roomId;
  final String userId;
  final DateTime joinedAt;
  final bool ready;

  RoomParticipant copyWith({bool? ready}) => RoomParticipant(
    roomId: roomId,
    userId: userId,
    joinedAt: joinedAt,
    ready: ready ?? this.ready,
  );
}
