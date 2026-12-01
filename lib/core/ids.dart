import 'dart:math';

final Random _random = Random.secure();

/// Stable local identifier (not a UUID, but unique enough for one device).
String newId() {
  final time = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final noise = _random.nextInt(1 << 32).toRadixString(36);
  return '$time-$noise';
}
