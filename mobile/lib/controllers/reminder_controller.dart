
import 'package:get/get.dart';

import '../services/notification_service.dart';

class ReminderModel {
  final int id;
  final String title;
  final DateTime scheduledAt;
  final bool isActive;

  ReminderModel({
    required this.id,
    required this.title,
    required this.scheduledAt,
    this.isActive = true,
  });

  ReminderModel copyWith({
    String? title,
    DateTime? scheduledAt,
    bool? isActive,
  }) {
    return ReminderModel(
      id: id,
      title: title ?? this.title,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      isActive: isActive ?? this.isActive,
    );
  }
}

class ReminderController extends GetxController {
  final RxList<ReminderModel> reminders = <ReminderModel>[].obs;

  final NotificationService _notificationService =
      Get.find<NotificationService>();

  int _nextId = 1;

  Future<void> addReminder({
    required String title,
    required DateTime scheduledAt,
  }) async {
    final reminder = ReminderModel(
      id: _nextId++,
      title: title,
      scheduledAt: scheduledAt,
    );

    reminders.add(reminder);

    reminders.sort(
      (a, b) => a.scheduledAt.compareTo(b.scheduledAt),
    );

    await _notificationService.scheduleReminder(
      id: reminder.id,
      title: reminder.title,
      scheduledAt: reminder.scheduledAt,
    );
  }

  Future<void> toggleReminder(int id, bool isActive) async {
    final index = reminders.indexWhere((item) => item.id == id);

    if (index == -1) return;

    final reminder = reminders[index];

    reminders[index] = reminder.copyWith(
      isActive: isActive,
    );

    if (isActive) {
      await _notificationService.scheduleReminder(
        id: reminder.id,
        title: reminder.title,
        scheduledAt: reminder.scheduledAt,
      );
    } else {
      await _notificationService.cancelReminder(id);
    }
  }

  Future<void> deleteReminder(int id) async {
    reminders.removeWhere((item) => item.id == id);

    await _notificationService.cancelReminder(id);
  }
}
