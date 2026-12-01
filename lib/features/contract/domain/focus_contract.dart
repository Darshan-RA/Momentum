/// Immutable commitment made before a session. Every field except duration is optional.
class FocusContract {
  const FocusContract({
    this.taskId,
    this.intention,
    this.durationMinutes = 10,
    this.plan,
    this.saveIntention = false,
    this.protectionMode = 'reminders',
  });

  factory FocusContract.quick({
    String? taskId,
    int minutes = 10,
    String protectionMode = 'reminders',
  }) => FocusContract(
    taskId: taskId,
    durationMinutes: minutes,
    protectionMode: protectionMode,
  );

  static const int minMinutes = 1;
  static const int maxMinutes = 180;

  final String? taskId;
  final String? intention;
  final int durationMinutes;

  /// Optional if-then plan, e.g. "If I feel the urge to scroll, I will take three breaths."
  final String? plan;

  /// Intention and plan are stored with the session only when this is true.
  final bool saveIntention;
  final String protectionMode;

  static String? validateMinutes(int minutes) {
    if (minutes < minMinutes || minutes > maxMinutes) {
      return 'Choose between $minMinutes and $maxMinutes minutes';
    }
    return null;
  }

  String? get intentionClean => _clean(intention);
  String? get planClean => _clean(plan);

  static String? _clean(String? v) {
    final t = v?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }
}
