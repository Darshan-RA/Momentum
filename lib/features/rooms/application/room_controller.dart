import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/time/clock.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/domain/auth_gateway.dart';
import '../data/room_repository.dart';

class RoomController extends ChangeNotifier {
  RoomController({
    required RoomRepository repo,
    required AuthController auth,
    required Clock clock,
  }) : _repo = repo,
       _auth = auth,
       _clock = clock;

  final RoomRepository _repo;
  final AuthController _auth;
  final Clock _clock;
  StreamSubscription<RoomSnapshot>? _sub;

  RoomSnapshot? snapshot;
  String? error;
  bool busy = false;

  String? get userId => _auth.user?.uid;
  bool get inRoom => snapshot != null;
  bool get isHost => snapshot != null && snapshot!.room.hostId == userId;
  DateTime get now => _clock.now().toUtc();

  static String message(RoomError e) {
    switch (e) {
      case RoomError.notFound:
        return 'That invite code was not found.';
      case RoomError.expired:
        return 'That invite has expired. Ask the host for a new room.';
      case RoomError.full:
        return 'This room is full.';
      case RoomError.notMember:
        return 'You are not in this room.';
      case RoomError.notHost:
        return 'Only the host can do that.';
      case RoomError.alreadyStarted:
        return 'This session has already started.';
      case RoomError.notEnoughMembers:
        return 'Wait for at least one more person to join.';
    }
  }

  Future<bool> create(int minutes) => _do(() async {
    final room = await _repo.createRoom(
      host: _user(),
      durationMinutes: minutes,
      now: now,
    );
    await _attach(room.id);
  });

  Future<bool> join(String code) => _do(() async {
    final room = await _repo.joinByToken(
      user: _user(),
      token: code.trim().toUpperCase(),
      now: now,
    );
    await _attach(room.id);
  });

  Future<bool> setReady(bool ready) => _do(
    () => _repo.setReady(
      roomId: snapshot!.room.id,
      userId: userId!,
      ready: ready,
    ),
  );

  Future<bool> start() => _do(
    () => _repo.start(roomId: snapshot!.room.id, userId: userId!, now: now),
  );

  Future<bool> remove(String targetUserId) => _do(
    () => _repo.removeParticipant(
      roomId: snapshot!.room.id,
      hostId: userId!,
      targetUserId: targetUserId,
    ),
  );

  Future<bool> report(String targetUserId, String reason) => _do(
    () => _repo.report(
      roomId: snapshot!.room.id,
      reporterId: userId!,
      targetUserId: targetUserId,
      reason: reason,
    ),
  );

  Future<void> leave() async {
    final s = snapshot;
    final uid = userId;
    await _detach();
    if (s != null && uid != null) {
      try {
        await _repo.leave(roomId: s.room.id, userId: uid);
      } catch (e) {
        debugPrint('Leave failed: $e');
      }
    }
    notifyListeners();
  }

  CloudUser _user() {
    final u = _auth.user;
    if (u == null) {
      throw const RoomException(RoomError.notMember);
    }
    return u;
  }

  Future<void> _attach(String roomId) async {
    await _sub?.cancel();
    final first = Completer<void>();
    _sub = _repo
        .watch(roomId: roomId, userId: userId!)
        .listen(
          (s) {
            _onSnapshot(s);
            if (!first.isCompleted) {
              first.complete();
            }
          },
          onError: (Object e) {
            if (!first.isCompleted) {
              first.completeError(e);
            } else {
              _detach();
              error = 'You are no longer in this room.';
              notifyListeners();
            }
          },
        );
    await first.future;
  }

  void _onSnapshot(RoomSnapshot s) {
    if (!s.participants.any((p) => p.userId == userId)) {
      _detach();
      error = 'You are no longer in this room.';
    } else {
      snapshot = s;
    }
    notifyListeners();
  }

  Future<void> _detach() async {
    final sub = _sub;
    _sub = null;
    snapshot = null;
    await sub?.cancel();
  }

  Future<bool> _do(Future<void> Function() action) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on RoomException catch (e) {
      error = message(e.error);
      return false;
    } catch (_) {
      error = 'Something went wrong. Check your connection and try again.';
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
