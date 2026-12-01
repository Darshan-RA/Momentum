import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/features/auth/domain/auth_gateway.dart';
import 'package:momentum/features/rooms/data/room_repository.dart';
import 'package:momentum/features/rooms/domain/focus_room.dart';

import '../../helpers/fakes.dart';

const host = CloudUser(uid: 'host');
const ann = CloudUser(uid: 'ann');
const bob = CloudUser(uid: 'bob');
final t0 = DateTime.utc(2026, 11, 29, 9);

Matcher throwsRoom(RoomError e) =>
    throwsA(isA<RoomException>().having((x) => x.error, 'error', e));

void main() {
  late InMemoryRoomRepository repo;
  setUp(() => repo = InMemoryRoomRepository());

  test(
    'create, join with token, ready, host starts, shared timeline',
    () async {
      final room = await repo.createRoom(
        host: host,
        durationMinutes: 25,
        now: t0,
      );
      await repo.joinByToken(user: ann, token: room.inviteToken, now: t0);
      await repo.setReady(roomId: room.id, userId: 'ann', ready: true);
      await repo.start(roomId: room.id, userId: 'host', now: t0);

      final snap = await repo.watch(roomId: room.id, userId: 'ann').first;
      final r = snap.room;
      expect(snap.readyCount, 1);
      expect(r.startsAt, t0.add(FocusRoom.startCountdown));
      expect(r.phaseAt(t0), RoomPhase.running);
      expect(r.startsInAt(t0), FocusRoom.startCountdown);
      expect(r.remainingAt(t0.add(const Duration(minutes: 10))).inMinutes, 15);
      expect(r.phaseAt(t0.add(const Duration(minutes: 26))), RoomPhase.ended);
    },
  );

  test('bad, expired and late invites are refused', () async {
    final room = await repo.createRoom(
      host: host,
      durationMinutes: 25,
      now: t0,
    );
    expect(
      () => repo.joinByToken(user: ann, token: 'NOPE', now: t0),
      throwsRoom(RoomError.notFound),
    );
    expect(
      () => repo.joinByToken(
        user: ann,
        token: room.inviteToken,
        now: t0.add(const Duration(hours: 25)),
      ),
      throwsRoom(RoomError.expired),
    );
    await repo.joinByToken(user: ann, token: room.inviteToken, now: t0);
    await repo.start(roomId: room.id, userId: 'host', now: t0);
    expect(
      () => repo.joinByToken(user: bob, token: room.inviteToken, now: t0),
      throwsRoom(RoomError.alreadyStarted),
    );
  });

  test('room holds at most eight people', () async {
    final room = await repo.createRoom(
      host: host,
      durationMinutes: 25,
      now: t0,
    );
    for (var i = 0; i < 7; i++) {
      await repo.joinByToken(
        user: CloudUser(uid: 'u$i'),
        token: room.inviteToken,
        now: t0,
      );
    }
    expect(
      () => repo.joinByToken(user: bob, token: room.inviteToken, now: t0),
      throwsRoom(RoomError.full),
    );
  });

  test(
    'outsiders cannot read or act; only the host starts or removes',
    () async {
      final room = await repo.createRoom(
        host: host,
        durationMinutes: 25,
        now: t0,
      );
      await repo.joinByToken(user: ann, token: room.inviteToken, now: t0);

      await expectLater(
        repo.watch(roomId: room.id, userId: 'bob').first,
        throwsA(isA<RoomException>()),
      );
      expect(
        () => repo.setReady(roomId: room.id, userId: 'bob', ready: true),
        throwsRoom(RoomError.notMember),
      );
      expect(
        () => repo.start(roomId: room.id, userId: 'ann', now: t0),
        throwsRoom(RoomError.notHost),
      );
      expect(
        () => repo.removeParticipant(
          roomId: room.id,
          hostId: 'ann',
          targetUserId: 'host',
        ),
        throwsRoom(RoomError.notHost),
      );
      expect(
        () => repo.report(
          roomId: room.id,
          reporterId: 'bob',
          targetUserId: 'ann',
          reason: 'x',
        ),
        throwsRoom(RoomError.notMember),
      );
    },
  );

  test('cannot start alone', () async {
    final room = await repo.createRoom(
      host: host,
      durationMinutes: 25,
      now: t0,
    );
    expect(
      () => repo.start(roomId: room.id, userId: 'host', now: t0),
      throwsRoom(RoomError.notEnoughMembers),
    );
  });

  test(
    'host leaving hands over to the longest-standing member; last one out ends it',
    () async {
      final room = await repo.createRoom(
        host: host,
        durationMinutes: 25,
        now: t0,
      );
      await repo.joinByToken(user: ann, token: room.inviteToken, now: t0);
      await repo.leave(roomId: room.id, userId: 'host');
      var snap = await repo.watch(roomId: room.id, userId: 'ann').first;
      expect(snap.room.hostId, 'ann');
      await repo.leave(roomId: room.id, userId: 'ann');
      expect(
        repo.watch(roomId: room.id, userId: 'ann'),
        emitsError(isA<RoomException>()),
      );
    },
  );

  test('controller: create, join, ready, start, leave, removal', () async {
    final clock = FakeClock(t0);
    final hostAuth = FakeAuthGateway(user: host);
    final annAuth = FakeAuthGateway(user: ann);
    final hostDeps = await buildDeps(
      auth: hostAuth,
      rooms: repo,
      clock: clock,
      onboarded: true,
    );
    final annDeps = await buildDeps(
      auth: annAuth,
      rooms: repo,
      clock: clock,
      onboarded: true,
    );
    final h = hostDeps.rooms!;
    final a = annDeps.rooms!;

    expect(await h.create(25), isTrue);
    expect(h.isHost, isTrue);
    final code = h.snapshot!.room.inviteToken;

    expect(await h.start(), isFalse); // alone
    expect(h.error, isNotNull);

    expect(await a.join(code.toLowerCase()), isTrue);
    await Future<void>.delayed(Duration.zero);
    expect(h.snapshot!.participants.length, 2);
    expect(a.isHost, isFalse);
    expect(await a.start(), isFalse); // not host

    expect(await a.setReady(true), isTrue);
    await Future<void>.delayed(Duration.zero);
    expect(h.snapshot!.readyCount, 1);

    expect(await h.start(), isTrue);
    await Future<void>.delayed(Duration.zero);
    expect(a.snapshot!.room.phase, RoomPhase.running);

    await h.remove('ann');
    await Future<void>.delayed(Duration.zero);
    expect(a.inRoom, isFalse);
    expect(a.error, isNotNull);

    await h.leave();
    expect(h.inRoom, isFalse);
  });

  test('rooms stay hidden without a backend or a signed-in user', () async {
    final noBackend = await buildDeps(onboarded: true);
    expect(noBackend.rooms, isNull);
    final signedOut = await buildDeps(
      auth: FakeAuthGateway(),
      rooms: repo,
      onboarded: true,
    );
    expect(signedOut.auth.user, isNull);
    expect(await signedOut.rooms!.create(25), isFalse);
  });

  test('invite tokens are unambiguous and 8 characters', () {
    final t = FocusRoom.generateToken();
    expect(t.length, 8);
    expect(RegExp(r'^[A-HJ-NP-Z2-9]{8}$').hasMatch(t), isTrue);
  });
}
