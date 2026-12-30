import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class RideReminderService {
  RideReminderService._();

  static const _notificationId = 1;
  static const _channelId = 'cycling_goal_reminders';
  static final _plugin = FlutterLocalNotificationsPlugin();

  static Future<void> setDailyReminder(bool enabled) async {
    if (kIsWeb) {
      throw UnsupportedError('Cycling reminders are available on Android only.');
    }

    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );

    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) {
      throw UnsupportedError('Cycling reminders are available on Android only.');
    }

    if (!enabled) {
      await _plugin.cancel(_notificationId);
      return;
    }

    final permissionGranted = await android.requestNotificationsPermission();
    if (permissionGranted == false) {
      throw StateError('Notification permission was not granted.');
    }

    await _plugin.periodicallyShow(
      _notificationId,
      'Ready for a ride?',
      'A short ride today brings you closer to your cycling goal.',
      RepeatInterval.daily,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          'Cycling goal reminders',
          channelDescription: 'Daily reminders to work toward your ride goals.',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }
}
