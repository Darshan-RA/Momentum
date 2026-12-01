import 'package:flutter/foundation.dart';

import '../domain/protection_gateway.dart';

class ProtectionController extends ChangeNotifier {
  ProtectionController(this._gateway);

  final ProtectionGateway _gateway;

  ProtectionCapability capability = ProtectionCapability.unsupported;
  ProtectionStatus status = ProtectionStatus.inactive;

  Future<void> refresh() async {
    try {
      capability = await _gateway.capability();
    } catch (_) {
      capability = ProtectionCapability.unsupported;
    }
    notifyListeners();
  }

  /// Never throws; a session always starts even if protection cannot.
  Future<void> onSessionStart({required bool shieldRequested}) async {
    if (!shieldRequested) {
      status = ProtectionStatus.inactive;
    } else if (capability == ProtectionCapability.unsupported) {
      status = ProtectionStatus.unsupported;
    } else {
      try {
        status = await _gateway.enable();
      } catch (_) {
        status = ProtectionStatus.failed;
      }
    }
    notifyListeners();
  }

  /// Always releases protection (also called at every app start, fail-safe).
  Future<void> onSessionEnd() async {
    try {
      await _gateway.disable();
    } catch (e) {
      debugPrint('Protection disable failed: $e');
    }
    status = ProtectionStatus.inactive;
    notifyListeners();
  }

  String get statusLabel {
    switch (status) {
      case ProtectionStatus.active:
        return 'App protection is on for this session';
      case ProtectionStatus.permissionDenied:
        return 'Permission was not granted, so protection is off. Reminders are still on.';
      case ProtectionStatus.unsupported:
        return 'App protection is not available here. Reminders are still on.';
      case ProtectionStatus.failed:
        return 'Protection could not start. Reminders are still on.';
      case ProtectionStatus.inactive:
        return 'Gentle reminders only';
    }
  }
}
