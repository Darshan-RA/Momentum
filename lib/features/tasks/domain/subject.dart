import '../../../core/ids.dart';

class Subject {
  const Subject({
    required this.id,
    required this.title,
    required this.colorKey,
    this.archivedAt,
  });

  /// Keys must match SubjectColors.palette in core/theme/design_tokens.dart.
  static const List<String> colorKeys = [
    'forest',
    'sky',
    'amber',
    'rose',
    'violet',
    'teal',
  ];

  factory Subject.create({required String title, required String colorKey}) =>
      Subject(id: newId(), title: title.trim(), colorKey: colorKey);

  final String id;
  final String title;
  final String colorKey;
  final DateTime? archivedAt;
}
