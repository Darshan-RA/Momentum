class Reflection {
  const Reflection({
    required this.sessionId,
    required this.createdAt,
    this.feedback,
    this.note,
  });

  final String sessionId;
  final DateTime createdAt;

  /// One selected option (e.g. "focused", "distracted"), optional.
  final String? feedback;

  /// Private free text. Stored on the device only; never synced.
  final String? note;
}
