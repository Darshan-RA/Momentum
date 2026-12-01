enum ProtectionCapability { unsupported, needsPermission, available }

enum ProtectionStatus {
  unsupported,
  permissionDenied,
  inactive,
  active,
  failed,
}

/// Boundary to optional platform controls. Implementations must never claim
/// protection that is not really active.
abstract class ProtectionGateway {
  Future<ProtectionCapability> capability();

  /// Returns the true resulting status (e.g. permissionDenied), never a guess.
  Future<ProtectionStatus> enable();

  /// Must be safe to call at any time, repeatedly.
  Future<void> disable();
}
