import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/app_dependencies.dart';
import 'package:momentum/features/auth/application/auth_controller.dart';
import 'package:momentum/features/auth/domain/auth_gateway.dart';
import 'package:momentum/features/onboarding/domain/profile.dart';

import '../helpers/fakes.dart';

void main() {
  const user = CloudUser(uid: 'u1', email: 'a@b.co');

  Future<void> finishOne(AppDependencies deps, FakeClock clock) async {
    await deps.contract.quickStart(minutes: 1);
    clock.advance(const Duration(minutes: 2));
    await deps.focus.tick();
  }

  test('guest mode: nothing is queued or uploaded', () async {
    final clock = FakeClock(DateTime(2026, 11, 29, 9));
    final cloud = FakeCloudStore();
    final outbox = InMemorySyncOutbox();
    final deps = await buildDeps(
      clock: clock,
      cloud: cloud,
      outbox: outbox,
      onboarded: true,
    );
    await finishOne(deps, clock);
    expect(deps.sync.active, isFalse);
    expect(outbox.items, isEmpty);
    expect(cloud.upsertCalls, 0);
  });

  test('needs both an account and explicit consent', () async {
    final clock = FakeClock(DateTime(2026, 11, 29, 9));
    final deps = await buildDeps(
      clock: clock,
      auth: FakeAuthGateway(user: user),
      cloud: FakeCloudStore(),
      onboarded: true,
    );
    expect(deps.sync.active, isFalse); // signed in but no consent
    await deps.profile.update(
      deps.profile.profile.copyWith(cloudSyncEnabled: true),
    );
    expect(deps.sync.active, isTrue);
  });

  test(
    'uploads only counts and times, with the session id as the key',
    () async {
      final clock = FakeClock(DateTime(2026, 11, 29, 9));
      final cloud = FakeCloudStore();
      final deps = await buildDeps(
        clock: clock,
        auth: FakeAuthGateway(user: user),
        cloud: cloud,
        store: MemoryProfileStore(
          const Profile(onboardingComplete: true, cloudSyncEnabled: true),
        ),
      );
      deps.contract.setIntention('secret plan');
      deps.contract.setSaveIntention(true);
      await deps.contract.start();
      clock.advance(const Duration(minutes: 11));
      await deps.focus.tick();
      await Future<void>.delayed(Duration.zero);

      final stored = cloud.data['u1']!.values.single;
      expect(stored.keys.toSet(), {
        'id',
        'plannedSeconds',
        'actualSeconds',
        'startedAt',
        'endedAt',
        'state',
      });
      expect(stored.toString().contains('secret'), isFalse);
    },
  );

  test('retries are idempotent: no duplicates after failures', () async {
    final clock = FakeClock(DateTime(2026, 11, 29, 9));
    final cloud = FakeCloudStore()..failing = true;
    final outbox = InMemorySyncOutbox();
    final deps = await buildDeps(
      clock: clock,
      auth: FakeAuthGateway(user: user),
      cloud: cloud,
      outbox: outbox,
      store: MemoryProfileStore(
        const Profile(onboardingComplete: true, cloudSyncEnabled: true),
      ),
    );
    await finishOne(deps, clock);
    await Future<void>.delayed(Duration.zero);
    expect(outbox.items.length, 1);
    expect(outbox.items.values.single.attempts, greaterThan(0));

    expect(await deps.sync.flush(), 0); // backoff: not due yet
    cloud.failing = false;
    clock.advance(const Duration(hours: 2));
    expect(await deps.sync.flush(), 1);
    await deps.sync.enqueueAllFinished();
    await deps.sync.flush(); // same id again
    expect(cloud.data['u1']!.length, 1);
    expect(outbox.items, isEmpty);
  });

  test('guest-to-account migration uploads existing sessions once', () async {
    final clock = FakeClock(DateTime(2026, 11, 29, 9));
    final cloud = FakeCloudStore();
    final auth = FakeAuthGateway();
    final deps = await buildDeps(
      clock: clock,
      auth: auth,
      cloud: cloud,
      onboarded: true,
    );
    await finishOne(deps, clock);
    await deps.contract.quickStart(minutes: 1);
    clock.advance(const Duration(minutes: 2));
    await deps.focus.tick();

    await auth.signIn('a@b.co', 'password1');
    await deps.profile.update(
      deps.profile.profile.copyWith(cloudSyncEnabled: true),
    );
    await deps.sync.enqueueAllFinished();
    expect(await deps.sync.flush(), 2);
    expect(cloud.data.values.single.length, 2);
  });

  test('deleting the account removes cloud data and the queue', () async {
    final clock = FakeClock(DateTime(2026, 11, 29, 9));
    final cloud = FakeCloudStore();
    final auth = FakeAuthGateway(user: user);
    final outbox = InMemorySyncOutbox();
    final deps = await buildDeps(
      clock: clock,
      auth: auth,
      cloud: cloud,
      outbox: outbox,
      store: MemoryProfileStore(
        const Profile(onboardingComplete: true, cloudSyncEnabled: true),
      ),
    );
    await finishOne(deps, clock);
    await Future<void>.delayed(Duration.zero);
    expect(cloud.data['u1'], isNotNull);

    final ok = await deps.auth.deleteAccount(
      purgeCloudData: deps.sync.deleteCloudData,
    );
    expect(ok, isTrue);
    expect(auth.deleted, isTrue);
    expect(cloud.data['u1'], isNull);
    expect(outbox.items, isEmpty);
    expect(
      (await deps.sessions.finishedSessions()).length,
      1,
    ); // local data stays
  });

  test('sign-in validation and unavailable backend', () async {
    expect(AuthController.validate('nope', 'password1'), isNotNull);
    expect(AuthController.validate('a@b.co', 'short'), isNotNull);
    expect(AuthController.validate('a@b.co', 'password1'), isNull);
    final deps = await buildDeps(onboarded: true); // no auth configured
    expect(deps.auth.configured, isFalse);
    expect(await deps.auth.signIn('a@b.co', 'password1'), isFalse);
    expect(deps.auth.error, isNotNull);
  });
}
