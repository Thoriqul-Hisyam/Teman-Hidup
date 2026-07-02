import 'dart:convert';
import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../models/models.dart';

class RemindersProvider extends ChangeNotifier {
  List<Reminder> _reminders = [];
  bool _isLoading = false;

  List<Reminder> get reminders => _reminders;
  bool get isLoading => _isLoading;
  List<Reminder> get activeReminders => _reminders.where((reminder) => reminder.isActive).toList();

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
    try {
      final response = await ApiClient.post('/reminders', {
        'title': title,
        'message': message,
        'type': type,
        'trigger_time': triggerTime.toUtc().toIso8601String(),
        'interval_days': intervalDays,
      });

      if (response.statusCode == 201) {
        final reminder = Reminder.fromJson(jsonDecode(response.body));
        _reminders.insert(0, reminder);
        notifyListeners();
        return true;
      }
    } catch (_) {}

    _reminders.insert(0, Reminder(
      id: DateTime.now().millisecondsSinceEpoch,
      userId: 1,
      title: title,
      message: message,
      type: type,
      triggerTime: triggerTime,
      intervalDays: intervalDays,
      isActive: true,
      snoozeCount: 0,
    ));
    notifyListeners();
    return true;
  }

  Future<bool> toggleReminder(int id, bool isActive) async {
    final reminderIndex = _reminders.indexWhere((item) => item.id == id);
    if (reminderIndex == -1) return false;

    final reminder = _reminders[reminderIndex];
    try {
      final response = await ApiClient.put('/reminders/$id', {
        'is_active': isActive,
      });
      if (response.statusCode == 200) {
        _reminders[reminderIndex] = Reminder.fromJson(jsonDecode(response.body));
        notifyListeners();
        return true;
      }
    } catch (_) {}

    _reminders[reminderIndex] = Reminder(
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
    notifyListeners();
    return true;
  }

  Future<bool> deleteReminder(int id) async {
    try {
      final response = await ApiClient.delete('/reminders/$id');
      if (response.statusCode == 200) {
        _reminders.removeWhere((item) => item.id == id);
        notifyListeners();
        return true;
      }
    } catch (_) {}

    _reminders.removeWhere((item) => item.id == id);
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
