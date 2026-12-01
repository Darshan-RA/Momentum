import 'dart:async';

import 'package:momentum/app_dependencies.dart';
import 'package:momentum/core/time/clock.dart';
import 'package:momentum/data/local/profile_store.dart';
import 'package:momentum/data/remote/cloud_session_store.dart';
import 'package:momentum/data/sync/sync_outbox.dart';
import 'package:momentum/data/sync/synced_session.dart';
import 'package:momentum/features/auth/domain/auth_gateway.dart';
import 'package:momentum/features/focus/domain/focus_session.dart';
import 'package:momentum/features/focus/domain/reflection.dart';
import 'package:momentum/features/focus/domain/session_repository.dart';
import 'package:momentum/features/onboarding/domain/profile.dart';
import 'package:momentum/features/protection/domain/protection_gateway.dart';
import 'package:momentum/features/rooms/data/room_repository.dart';
import 'package:momentum/features/rooms/domain/focus_room.dart';
import 'package:momentum/features/rooms/domain/room_participant.dart';
import 'package:momentum/features/tasks/domain/subject.dart';
import 'package:momentum/features/tasks/domain/task.dart';
import 'package:momentum/features/tasks/domain/task_repository.dart';

class FakeClock implements Clock {
  FakeClock(this.time);

  DateTime time;

  @override
  DateTime now() => time;

  void advance(Duration d) => time = time.add(d);
}

class MemoryProfileStore implements ProfileStore {
  MemoryProfileStore([this.profile = const Profile()]);

  Profile profile;

  @override
  Future<Profile> load() async => profile;

  @override
  Future<void> save(Profile profile) async {
    this.profile = profile;
  }
}

class InMemoryTaskRepository implements TaskRepository {
  final Map<String, Subject> _subjects = {};
  final Map<String, Task> _tasks = {};

  @override
  Future<List<Subject>> subjects() async => _subjects.values.toList();

  @override
  Future<void> saveSubject(Subject subject) async {
    _subjects[subject.id] = subject;
  }

  @override
  Future<List<Task>> tasks() async => _tasks.values.toList();

  @override
  Future<void> saveTask(Task task) async {
    _tasks[task.id] = task;
  }
}

class InMemorySessionRepository implements SessionRepository {
  final Map<String, FocusSession> sessions = {};
  final Map<String, Reflection> reflections = {};
  int saveCount = 0;

  @override
  Future<void> save(FocusSession session) async {
    saveCount++;
    sessions[session.id] = session;
  }

  @override
  Future<FocusSession?> byId(String id) async => sessions[id];

  @override
  Future<FocusSession?> activeSession() async {
    for (final s in sessions.values) {
      if (s.isActive) {
        return s;
      }
    }
    return null;
  }

  @override
  Future<List<FocusSession>> finishedSessions() async =>
      sessions.values.where((s) => !s.isActive).toList()..sort(
        (a, b) =>
            (a.endedAt ?? a.startedAt).compareTo(b.endedAt ?? b.startedAt),
      );

  @override
  Future<void> saveReflection(Reflection reflection) async {
    reflections[reflection.sessionId] = reflection;
  }

  @override
  Future<Reflection?> reflectionFor(String sessionId) async =>
      reflections[sessionId];
}

class InMemorySyncOutbox implements SyncOutbox {
  final Map<String, OutboxItem> items = {};

  @override
  Future<void> enqueue(String sessionId, DateTime now) async {
    items.putIfAbsent(
      sessionId,
      () => OutboxItem(sessionId: sessionId, attempts: 0, nextAttemptAt: now),
    );
  }

  @override
  Future<List<OutboxItem>> due(DateTime now) async =>
      items.values.where((i) => !i.nextAttemptAt.isAfter(now)).toList();

  @override
  Future<void> markDone(String sessionId) async => items.remove(sessionId);

  @override
  Future<void> markFailed(
    String sessionId,
    int attempts,
    DateTime nextAttemptAt,
  ) async {
    items[sessionId] = OutboxItem(
      sessionId: sessionId,
      attempts: attempts,
      nextAttemptAt: nextAttemptAt,
    );
  }

  @override
  Future<int> pendingCount() async => items.length;

  @override
  Future<void> clear() async => items.clear();
}

class FakeProtectionGateway implements ProtectionGateway {
  FakeProtectionGateway({
    this.cap = ProtectionCapability.available,
    this.result = ProtectionStatus.active,
  });

  ProtectionCapability cap;
  ProtectionStatus result;
  int enableCalls = 0;
  int disableCalls = 0;

  @override
  Future<ProtectionCapability> capability() async => cap;

  @override
  Future<ProtectionStatus> enable() async {
    enableCalls++;
    return result;
  }

  @override
  Future<void> disable() async {
    disableCalls++;
  }
}

class FakeAuthGateway implements AuthGateway {
  FakeAuthGateway({CloudUser? user}) : _user = user;

  CloudUser? _user;
  final StreamController<CloudUser?> _changes =
      StreamController<CloudUser?>.broadcast();
  bool deleted = false;

  @override
  bool get isConfigured => true;

  @override
  CloudUser? get currentUser => _user;

  @override
  Stream<CloudUser?> userChanges() => _changes.stream;

  void setUser(CloudUser? u) {
    _user = u;
    _changes.add(u);
  }

  @override
  Future<CloudUser> signIn(String email, String password) async {
    final u = CloudUser(uid: 'uid-$email', email: email);
    setUser(u);
    return u;
  }

  @override
  Future<CloudUser> register(String email, String password) =>
      signIn(email, password);

  @override
  Future<void> signOut() async => setUser(null);

  @override
  Future<void> deleteAccount() async {
    deleted = true;
    setUser(null);
  }
}

class FakeCloudStore implements CloudSessionStore {
  final Map<String, Map<String, Map<String, Object?>>> data = {};
  int upsertCalls = 0;
  bool failing = false;

  @override
  Future<void> upsertSession(String uid, SyncedSession session) async {
    upsertCalls++;
    if (failing) {
      throw StateError('offline');
    }
    data.putIfAbsent(uid, () => {})[session.id] = session.toMap();
  }

  @override
  Future<List<Map<String, Object?>>> exportAll(String uid) async =>
      (data[uid] ?? {}).values.toList();

  @override
  Future<void> deleteAllUserData(String uid) async => data.remove(uid);
}

/// Behaves like the real server rules: membership, host-only actions,
/// invite expiry, capacity and host hand-over.
class InMemoryRoomRepository implements RoomRepository {
  final Map<String, FocusRoom> _rooms = {};
  final Map<String, List<RoomParticipant>> _members = {};
  final Map<String, StreamController<void>> _changes = {};
  final List<Map<String, String>> reports = [];
  int _seq = 0;

  RoomSnapshot _snap(String id) =>
      RoomSnapshot(room: _rooms[id]!, participants: List.of(_members[id]!));

  void _emit(String id) => _changes[id]?.add(null);

  bool _isMember(String roomId, String userId) =>
      (_members[roomId] ?? []).any((p) => p.userId == userId);

  @override
  Future<FocusRoom> createRoom({
    required CloudUser host,
    required int durationMinutes,
    required DateTime now,
  }) async {
    final id = 'room${++_seq}';
    final room = FocusRoom(
      id: id,
      hostId: host.uid,
      inviteToken: FocusRoom.generateToken(),
      inviteExpiresAt: now.add(FocusRoom.inviteLifetime),
      phase: RoomPhase.lobby,
      durationMinutes: durationMinutes,
      createdAt: now,
    );
    _rooms[id] = room;
    _members[id] = [
      RoomParticipant(roomId: id, userId: host.uid, joinedAt: now),
    ];
    _changes[id] = StreamController<void>.broadcast();
    return room;
  }

  @override
  Future<FocusRoom> joinByToken({
    required CloudUser user,
    required String token,
    required DateTime now,
  }) async {
    final matches = _rooms.values.where((r) => r.inviteToken == token);
    if (matches.isEmpty) {
      throw const RoomException(RoomError.notFound);
    }
    final room = matches.first;
    if (!room.inviteValidAt(now)) {
      throw const RoomException(RoomError.expired);
    }
    if (_isMember(room.id, user.uid)) {
      return room;
    }
    if (room.phase != RoomPhase.lobby) {
      throw const RoomException(RoomError.alreadyStarted);
    }
    if (_members[room.id]!.length >= FocusRoom.maxParticipants) {
      throw const RoomException(RoomError.full);
    }
    _members[room.id]!.add(
      RoomParticipant(roomId: room.id, userId: user.uid, joinedAt: now),
    );
    _emit(room.id);
    return room;
  }

  @override
  Stream<RoomSnapshot> watch({required String roomId, required String userId}) {
    if (!_rooms.containsKey(roomId) || !_isMember(roomId, userId)) {
      return Stream<RoomSnapshot>.error(
        const RoomException(RoomError.notMember),
      );
    }
    late StreamController<RoomSnapshot> controller;
    StreamSubscription<void>? sub;
    controller = StreamController<RoomSnapshot>(
      onListen: () {
        controller.add(_snap(roomId));
        sub = _changes[roomId]!.stream.listen(
          (_) => controller.add(_snap(roomId)),
        );
      },
      onCancel: () => sub?.cancel(),
    );
    return controller.stream;
  }

  @override
  Future<void> setReady({
    required String roomId,
    required String userId,
    required bool ready,
  }) async {
    if (!_isMember(roomId, userId)) {
      throw const RoomException(RoomError.notMember);
    }
    final list = _members[roomId]!;
    final i = list.indexWhere((p) => p.userId == userId);
    list[i] = list[i].copyWith(ready: ready);
    _emit(roomId);
  }

  @override
  Future<void> leave({required String roomId, required String userId}) async {
    final list = _members[roomId];
    if (list == null) {
      return;
    }
    list.removeWhere((p) => p.userId == userId);
    var room = _rooms[roomId]!;
    if (list.isEmpty) {
      room = room.copyWith(phase: RoomPhase.ended);
    } else if (room.hostId == userId) {
      room = room.copyWith(hostId: list.first.userId);
    }
    _rooms[roomId] = room;
    _emit(roomId);
  }

  @override
  Future<void> start({
    required String roomId,
    required String userId,
    required DateTime now,
  }) async {
    final room = _rooms[roomId];
    if (room == null || !_isMember(roomId, userId)) {
      throw const RoomException(RoomError.notMember);
    }
    if (room.hostId != userId) {
      throw const RoomException(RoomError.notHost);
    }
    if (room.phase != RoomPhase.lobby) {
      throw const RoomException(RoomError.alreadyStarted);
    }
    if (_members[roomId]!.length < 2) {
      throw const RoomException(RoomError.notEnoughMembers);
    }
    final startsAt = now.add(FocusRoom.startCountdown);
    _rooms[roomId] = room.copyWith(
      phase: RoomPhase.running,
      startsAt: startsAt,
      endsAt: startsAt.add(Duration(minutes: room.durationMinutes)),
    );
    _emit(roomId);
  }

  @override
  Future<void> removeParticipant({
    required String roomId,
    required String hostId,
    required String targetUserId,
  }) async {
    final room = _rooms[roomId];
    if (room == null || room.hostId != hostId) {
      throw const RoomException(RoomError.notHost);
    }
    _members[roomId]!.removeWhere((p) => p.userId == targetUserId);
    _emit(roomId);
  }

  @override
  Future<void> report({
    required String roomId,
    required String reporterId,
    required String targetUserId,
    required String reason,
  }) async {
    if (!_isMember(roomId, reporterId)) {
      throw const RoomException(RoomError.notMember);
    }
    reports.add({
      'room': roomId,
      'by': reporterId,
      'target': targetUserId,
      'reason': reason,
    });
  }
}

Future<AppDependencies> buildDeps({
  ProfileStore? store,
  TaskRepository? repo,
  SessionRepository? sessions,
  SyncOutbox? outbox,
  FakeClock? clock,
  ProtectionGateway? protection,
  AuthGateway? auth,
  CloudSessionStore? cloud,
  RoomRepository? rooms,
  bool onboarded = false,
}) async {
  final deps = AppDependencies(
    profileStore:
        store ?? MemoryProfileStore(Profile(onboardingComplete: onboarded)),
    taskRepository: repo ?? InMemoryTaskRepository(),
    sessions: sessions ?? InMemorySessionRepository(),
    syncOutbox: outbox ?? InMemorySyncOutbox(),
    clock: clock ?? FakeClock(DateTime(2026, 11, 29, 9)),
    protectionGateway: protection,
    authGateway: auth,
    cloudStore: cloud,
    roomRepository: rooms,
  );
  await deps.init();
  return deps;
}
