import 'dart:convert';
import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../models/models.dart';
import '../services/notification_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class RemindersProvider extends ChangeNotifier {
  List<Reminder> _reminders = [];
  bool _isLoading = false;

  List<Reminder> get reminders => _reminders;
  bool get isLoading => _isLoading;
  List<Reminder> get activeReminders => _reminders.where((reminder) => reminder.isActive).toList();

  Future<void> _syncNotification(Reminder reminder) async {
    try {
      final notificationId = reminder.id % 2147483647;
      if (reminder.isActive) {
        DateTimeComponents? matchComponents;
        if (reminder.type == 'daily') {
          matchComponents = DateTimeComponents.time;
        } else if (reminder.type == 'weekly') {
          matchComponents = DateTimeComponents.dayOfWeekAndTime;
        } else if (reminder.type == 'monthly') {
          matchComponents = DateTimeComponents.dayOfMonthAndTime;
        } else if (reminder.type == 'yearly') {
          matchComponents = DateTimeComponents.dateAndTime;
        }

        await NotificationService().scheduleNotification(
          id: notificationId,
          title: reminder.title,
          body: reminder.message,
          scheduledDate: reminder.triggerTime,
          matchDateTimeComponents: matchComponents,
        );
        debugPrint("Notification scheduled for reminder '${reminder.title}' at ${reminder.triggerTime}");
      } else {
        await NotificationService().cancelNotification(notificationId);
      }
    } catch (e) {
      debugPrint("Error syncing notification for reminder ${reminder.id}: $e");
    }
  }

  void _syncAllNotifications() {
    try {
      NotificationService().cancelAllNotifications();
      for (final reminder in _reminders) {
        _syncNotification(reminder);
      }
    } catch (e) {
      debugPrint("Error syncing all notifications: $e");
    }
  }

  Future<void> fetchReminders() async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await ApiClient.get('/reminders');
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        _reminders = data.map((item) => Reminder.fromJson(item)).toList();
      }
    } catch (_) {
      _reminders = _getSeedReminders();
    } finally {
      _isLoading = false;
      _syncAllNotifications();
      notifyListeners();
    }
  }

  Future<bool> addReminder({
    required String title,
    required String message,
    required String type,
    required DateTime triggerTime,
    required int intervalDays,
  }) async {
    Reminder? newReminder;
    try {
      final response = await ApiClient.post('/reminders', {
        'title': title,
        'message': message,
        'type': type,
        'trigger_time': triggerTime.toUtc().toIso8601String(),
        'interval_days': intervalDays,
      });

      if (response.statusCode == 201) {
        newReminder = Reminder.fromJson(jsonDecode(response.body));
        _reminders.insert(0, newReminder);
        _syncNotification(newReminder);
        notifyListeners();
        return true;
      }
    } catch (_) {}

    newReminder = Reminder(
      id: DateTime.now().millisecondsSinceEpoch,
      userId: 1,
      title: title,
      message: message,
      type: type,
      triggerTime: triggerTime,
      intervalDays: intervalDays,
      isActive: true,
      snoozeCount: 0,
    );
    _reminders.insert(0, newReminder);
    _syncNotification(newReminder);
    notifyListeners();
    return true;
  }

  Future<bool> toggleReminder(int id, bool isActive) async {
    final reminderIndex = _reminders.indexWhere((item) => item.id == id);
    if (reminderIndex == -1) return false;

    final reminder = _reminders[reminderIndex];
    Reminder? updatedReminder;
    try {
      final response = await ApiClient.put('/reminders/$id', {
        'is_active': isActive,
      });
      if (response.statusCode == 200) {
        updatedReminder = Reminder.fromJson(jsonDecode(response.body));
        _reminders[reminderIndex] = updatedReminder;
        _syncNotification(updatedReminder);
        notifyListeners();
        return true;
      }
    } catch (_) {}

    updatedReminder = Reminder(
      id: reminder.id,
      userId: reminder.userId,
      title: reminder.title,
      message: reminder.message,
      type: reminder.type,
      triggerTime: reminder.triggerTime,
      intervalDays: reminder.intervalDays,
      isActive: isActive,
      snoozeCount: reminder.snoozeCount,
    );
    _reminders[reminderIndex] = updatedReminder;
    _syncNotification(updatedReminder);
    notifyListeners();
    return true;
  }

  Future<bool> deleteReminder(int id) async {
    try {
      final response = await ApiClient.delete('/reminders/$id');
      if (response.statusCode == 200) {
        _reminders.removeWhere((item) => item.id == id);
        NotificationService().cancelNotification(id % 2147483647);
        notifyListeners();
        return true;
      }
    } catch (_) {}

    _reminders.removeWhere((item) => item.id == id);
    NotificationService().cancelNotification(id % 2147483647);
    notifyListeners();
    return true;
  }

  List<Reminder> _getSeedReminders() {
    final now = DateTime.now();
    return [
      Reminder(
        id: 1,
        userId: 1,
        title: 'Pay internet bill',
        message: 'Due this week',
        type: 'once',
        triggerTime: now.add(const Duration(hours: 6)),
        intervalDays: 0,
        isActive: true,
        snoozeCount: 0,
      ),
      Reminder(
        id: 2,
        userId: 1,
        title: 'Gym session',
        message: 'Keep the streak alive',
        type: 'weekly',
        triggerTime: now.add(const Duration(days: 1)),
        intervalDays: 7,
        isActive: true,
        snoozeCount: 1,
      ),
    ];
  }
}
