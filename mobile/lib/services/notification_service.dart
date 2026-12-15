
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;

  Future<void> initialize() async {
    // Notifikasi ini disiapkan untuk Android.
    // Lewati inisialisasi ketika aplikasi dijalankan melalui Chrome.
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return;
    }

    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Makassar'));

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const settings = InitializationSettings(
      android: androidSettings,
    );

    await _plugin.initialize(settings: settings);

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.requestNotificationsPermission();

    _isInitialized = true;
  }

  Future<void> scheduleReminder({
    required int id,
    required String title,
    required DateTime scheduledAt,
  }) async {
    if (!_isInitialized) return;

    final scheduledDate = tz.TZDateTime.from(
      scheduledAt,
      tz.local,
    );

    const notificationDetails = NotificationDetails(
      android: AndroidNotificationDetails(
        'tabungan_wishlist_reminders',
        'Pengingat Menabung',
        channelDescription: 'Notifikasi jadwal pengingat menabung.',
        importance: Importance.max,
        priority: Priority.high,
      ),
    );

    await _plugin.zonedSchedule(
      id: id,
      title: 'Waktunya Menabung!',
      body: title,
      scheduledDate: scheduledDate,
      notificationDetails: notificationDetails,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  Future<void> cancelReminder(int id) async {
    await _plugin.cancel(id: id);
  }
}
