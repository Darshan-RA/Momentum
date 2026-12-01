import 'dart:async';

import 'core/time/clock.dart';
import 'data/local/profile_store.dart';
import 'data/remote/cloud_session_store.dart';
import 'data/sync/sync_outbox.dart';
import 'data/sync/sync_service.dart';
import 'features/auth/application/auth_controller.dart';
import 'features/auth/domain/auth_gateway.dart';
import 'features/contract/application/contract_controller.dart';
import 'features/focus/application/focus_controller.dart';
import 'features/focus/domain/session_repository.dart';
import 'features/home/application/home_controller.dart';
import 'features/onboarding/application/onboarding_controller.dart';
import 'features/progress/application/progress_controller.dart';
import 'features/protection/application/protection_controller.dart';
import 'features/protection/data/noop_protection_gateway.dart';
import 'features/protection/domain/protection_gateway.dart';
import 'features/recovery/application/recovery_controller.dart';
import 'features/rooms/application/room_controller.dart';
import 'features/rooms/data/room_repository.dart';
import 'features/settings/profile_controller.dart';
import 'features/tasks/application/task_controller.dart';
import 'features/tasks/domain/task_repository.dart';
import 'services/notification_service.dart';

/// Plain dependency container. Every outside-world piece (storage, clock,
/// protection, cloud) is injected so tests can use fakes and the app runs
/// fully offline with the safe defaults below.
class AppDependencies {
  AppDependencies({
    required ProfileStore profileStore,
    required TaskRepository taskRepository,
    required this.sessions,
    required SyncOutbox syncOutbox,
    this.clock = const SystemClock(),
    NotificationService? notifications,
    ProtectionGateway? protectionGateway,
    AuthGateway? authGateway,
    CloudSessionStore? cloudStore,
    RoomRepository? roomRepository,
  }) {
    profile = ProfileController(profileStore);
    tasks = TaskController(taskRepository);
    protection = ProtectionController(
      protectionGateway ?? const NoopProtectionGateway(),
    );
    focus = FocusController(
      repo: sessions,
      clock: clock,
      notifications: notifications ?? const NoopNotificationService(),
    );
    progress = ProgressController(repo: sessions, clock: clock);
    contract = ContractController(
      focus: focus,
      profile: profile,
      protection: protection,
    );
    recovery = RecoveryController(contract: contract);
    auth = AuthController(gateway: authGateway ?? UnavailableAuthGateway());
    sync = SyncService(
      outbox: syncOutbox,
      cloud: cloudStore ?? const UnavailableCloudStore(),
      sessions: sessions,
      clock: clock,
      userId: () => auth.user?.uid,
      enabled: () => profile.profile.cloudSyncEnabled,
    );
    rooms = roomRepository == null
        ? null
        : RoomController(repo: roomRepository, auth: auth, clock: clock);
    onboarding = OnboardingController(profile: profile, tasks: tasks);
    home = HomeController(tasks: tasks, profile: profile, clock: clock);

    focus.onStarted = (s) => protection.onSessionStart(
      shieldRequested: s.protectionMode == 'shield_requested',
    );
    focus.onFinished = (s) async {
      await protection.onSessionEnd();
      await progress.refresh();
      if (sync.active) {
        await sync.enqueue(s.id);
        unawaited(sync.flush());
      }
    };
  }

  final Clock clock;
  final SessionRepository sessions;
  late final ProfileController profile;
  late final TaskController tasks;
  late final ProtectionController protection;
  late final FocusController focus;
  late final ProgressController progress;
  late final ContractController contract;
  late final RecoveryController recovery;
  late final AuthController auth;
  late final SyncService sync;

  /// Null unless a room backend is configured (the Rooms tab stays hidden).
  late final RoomController? rooms;
  late final OnboardingController onboarding;
  late final HomeController home;

  Future<void> init() async {
    await profile.load();
    await tasks.load();
    await protection.refresh();
    // Fail-safe: never leave protection switched on after a restart or crash.
    await protection.onSessionEnd();
    await focus.restore();
    await progress.refresh();
    await auth.init();
    unawaited(sync.flush());
  }
}
