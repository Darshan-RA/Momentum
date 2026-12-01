import '../domain/protection_gateway.dart';

/// Safe fallback: reports "unsupported" and does nothing. Used until a reviewed
/// native adapter exists, so the app never pretends to shield anything.
class NoopProtectionGateway implements ProtectionGateway {
  const NoopProtectionGateway();

  @override
  Future<ProtectionCapability> capability() async =>
      ProtectionCapability.unsupported;

  @override
  Future<ProtectionStatus> enable() async => ProtectionStatus.unsupported;

  @override
  Future<void> disable() async {}
}
