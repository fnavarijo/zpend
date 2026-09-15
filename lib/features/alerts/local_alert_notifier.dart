import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'alert_notifier.dart';

/// Delivers alerts through the OS notification tray.
class LocalAlertNotifier implements AlertNotifier {
  LocalAlertNotifier._(this._plugin);
  final FlutterLocalNotificationsPlugin _plugin;

  static const _channel = AndroidNotificationDetails(
    'zpend_alerts',
    'Budget alerts',
    channelDescription: 'Alerts when spending reaches 75% or 100% of a limit',
    importance: Importance.high,
    priority: Priority.high,
  );

  static Future<LocalAlertNotifier> init() async {
    final plugin = FlutterLocalNotificationsPlugin();
    await plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
    );
    await plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    await plugin
        .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);
    return LocalAlertNotifier._(plugin);
  }

  @override
  Future<void> show({required int id, required String title, required String body}) => _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(android: _channel, iOS: DarwinNotificationDetails()),
      );
}
