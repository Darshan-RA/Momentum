import 'package:flutter/foundation.dart';

import '../../focus/application/focus_controller.dart';
import '../../protection/application/protection_controller.dart';
import '../../protection/domain/protection_gateway.dart';
import '../../psychology/domain/recommendation_engine.dart';
import '../../settings/profile_controller.dart';
import '../domain/focus_contract.dart';

/// Holds the contract draft so it survives navigating back, then starts the session.
class ContractController extends ChangeNotifier {
  ContractController({
    required FocusController focus,
    required ProfileController profile,
    required ProtectionController protection,
  }) : _focus = focus,
       _profile = profile,
       _protection = protection;

  static const List<int> durationOptions = [10, 15, 25, 35, 50];

  final FocusController _focus;
  final ProfileController _profile;
  final ProtectionController _protection;

  String? taskId;
  String intention = '';
  int minutes = 10;
  String plan = '';
  bool saveIntention = false;

  String get protectionMode =>
      _profile.profile.shieldAppsRequested &&
          _protection.capability != ProtectionCapability.unsupported
      ? 'shield_requested'
      : 'reminders';

  void setTask(String? id) {
    taskId = id;
    notifyListeners();
  }

  void setIntention(String v) => intention = v;
  void setPlan(String v) => plan = v;

  void setMinutes(int m) {
    minutes = m;
    notifyListeners();
  }

  void setSaveIntention(bool v) {
    saveIntention = v;
    notifyListeners();
  }

  void applyRecommendation(Recommendation r, {bool useAlternate = false}) {
    setMinutes(
      useAlternate && r.alternateMinutes != null
          ? r.alternateMinutes!
          : r.minutes,
    );
  }

  FocusContract build() => FocusContract(
    taskId: taskId,
    intention: intention,
    durationMinutes: minutes,
    plan: plan,
    saveIntention: saveIntention,
    protectionMode: protectionMode,
  );

  /// Returns an error message, or null when the session started.
  Future<String?> start() async {
    final error = FocusContract.validateMinutes(minutes);
    if (error != null) {
      return error;
    }
    final ok = await _focus.start(build());
    if (!ok) {
      return 'A session is already running, or it could not be saved.';
    }
    reset();
    return null;
  }

  /// One-tap start with no typing required.
  Future<bool> quickStart({String? taskId, int minutes = 10}) => _focus.start(
    FocusContract.quick(
      taskId: taskId,
      minutes: minutes,
      protectionMode: protectionMode,
    ),
  );

  void reset() {
    taskId = null;
    intention = '';
    plan = '';
    minutes = 10;
    saveIntention = false;
    notifyListeners();
  }
}
