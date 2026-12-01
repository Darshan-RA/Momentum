class RecoveryPolicy {
  RecoveryPolicy._();

  /// Missed several days: offer a gentle restart (no streak punishment).
  static const int freshStartAfterDays = 3;

  static bool needsFreshStart(int? daysSinceLast) =>
      daysSinceLast != null && daysSinceLast >= freshStartAfterDays;

  /// Smaller restart after an early end: never more pressure than before.
  static int smallerMinutes(int plannedMinutes) =>
      plannedMinutes <= 10 ? 5 : 10;
}
