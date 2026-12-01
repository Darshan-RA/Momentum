import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/features/protection/data/noop_protection_gateway.dart';
import 'package:momentum/features/protection/domain/browser_protection_capability.dart';
import 'package:momentum/features/protection/domain/protection_gateway.dart';

import '../../helpers/fakes.dart';

void main() {
  test('default build is honest: unsupported, sessions still start', () async {
    final deps = await buildDeps(onboarded: true);
    await deps.profile.update(
      deps.profile.profile.copyWith(shieldAppsRequested: true),
    );
    expect(deps.protection.capability, ProtectionCapability.unsupported);
    expect(deps.contract.protectionMode, 'reminders');
    expect(await deps.contract.quickStart(), isTrue);
    expect(deps.protection.status, isNot(ProtectionStatus.active));
  });

  test('denied permission is never shown as active', () async {
    final gateway = FakeProtectionGateway(
      cap: ProtectionCapability.needsPermission,
      result: ProtectionStatus.permissionDenied,
    );
    final deps = await buildDeps(protection: gateway, onboarded: true);
    await deps.profile.update(
      deps.profile.profile.copyWith(shieldAppsRequested: true),
    );
    expect(deps.contract.protectionMode, 'shield_requested');
    expect(await deps.contract.quickStart(), isTrue); // study flow continues
    expect(deps.protection.status, ProtectionStatus.permissionDenied);
    expect(deps.protection.statusLabel.toLowerCase(), contains('off'));
  });

  test(
    'protection is released when the session ends, and at every app start',
    () async {
      final gateway = FakeProtectionGateway();
      final clock = FakeClock(DateTime(2026, 11, 29, 9));
      final deps = await buildDeps(
        protection: gateway,
        clock: clock,
        onboarded: true,
      );
      expect(gateway.disableCalls, 1); // fail-safe in init()

      await deps.profile.update(
        deps.profile.profile.copyWith(shieldAppsRequested: true),
      );
      await deps.contract.quickStart();
      expect(gateway.enableCalls, 1);
      expect(deps.protection.status, ProtectionStatus.active);

      await deps.focus.endEarly(); // the emergency exit
      expect(gateway.disableCalls, 2);
      expect(deps.protection.status, ProtectionStatus.inactive);
    },
  );

  test('a gateway that throws never blocks studying', () async {
    final deps = await buildDeps(protection: _Broken(), onboarded: true);
    await deps.profile.update(
      deps.profile.profile.copyWith(shieldAppsRequested: true),
    );
    expect(await deps.contract.quickStart(), isTrue);
    expect(deps.protection.status, ProtectionStatus.failed);
    expect(await deps.focus.endEarly(), isNotNull);
  });

  test('no-op gateway and browser report never over-claim', () async {
    expect(
      await const NoopProtectionGateway().capability(),
      ProtectionCapability.unsupported,
    );
    expect(
      await const NoopProtectionGateway().enable(),
      ProtectionStatus.unsupported,
    );
    expect(
      BrowserProtectionReport.current[BrowserFeature.privateTabDetection],
      Availability.notOffered,
    );
    expect(
      BrowserProtectionReport.current[BrowserFeature.wholeAppShielding],
      isNot(Availability.available),
    );
  });
}

class _Broken implements ProtectionGateway {
  @override
  Future<ProtectionCapability> capability() async =>
      ProtectionCapability.available;

  @override
  Future<ProtectionStatus> enable() async =>
      throw StateError('service stopped');

  @override
  Future<void> disable() async => throw StateError('service stopped');
}
