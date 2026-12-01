import 'package:flutter/services.dart';

import 'notification_service.dart';

class AndroidNotificationService implements NotificationService {
  const AndroidNotificationService(this.enabled);

  final bool Function() enabled;
  static const _bridge = MethodChannel('momentum/study');

  @override
  Future<void> scheduleCompletion({required DateTime at}) async {
    if (!enabled()) return;
    await _send('scheduleNotification', {'at': at.millisecondsSinceEpoch});
  }

  @override
  Future<void> cancel() => _send('cancelNotification');

  static Future<void> requestPermission() => _send('notificationPermission');

  static Future<void> _send(
    String method, [
    Map<String, Object>? arguments,
  ]) async {
    try {
      await _bridge.invokeMethod<void>(method, arguments);
    } on Exception {
      // The session timer is independent of system notifications.
    }
  }
}
