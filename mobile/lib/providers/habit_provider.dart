import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/api_client.dart';
import '../models/models.dart';

class HabitProvider extends ChangeNotifier {
  List<Habit> _habits = [];
  bool _isLoading = false;

  List<Habit> get habits => _habits;
  bool get isLoading => _isLoading;

  Future<void> fetchHabits() async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await ApiClient.get('/habits');
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        _habits = data.map((item) => Habit.fromJson(item)).toList();
        
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('cached_habits', response.body);
      }
    } catch (e) {
      // Offline fallback: load cached habits
      final prefs = await SharedPreferences.getInstance();
      final habitsJson = prefs.getString('cached_habits');
      if (habitsJson != null) {
        final List<dynamic> data = jsonDecode(habitsJson);
        _habits = data.map((item) => Habit.fromJson(item)).toList();
      } else {
        _habits = _getSeedHabits();
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addHabit(String name, String frequency) async {
    try {
      final response = await ApiClient.post('/habits', {
        'name': name,
        'frequency': frequency,
      });
      if (response.statusCode == 201) {
        final newHabit = Habit.fromJson(jsonDecode(response.body));
        _habits.insert(0, newHabit);
        notifyListeners();
        return true;
      }
    } catch (e) {
      // Offline
      final mockHabit = Habit(
        id: DateTime.now().millisecondsSinceEpoch,
        userId: 1,
        name: name,
        frequency: frequency,
        streak: 0,
        bestStreak: 0,
        logs: [],
      );
      _habits.insert(0, mockHabit);
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> logHabit(int habitId, DateTime date) async {
    final dateStr = DateFormat('yyyy-MM-dd').format(date);
    final habitIndex = _habits.indexWhere((h) => h.id == habitId);
    if (habitIndex == -1) return false;

    try {
      final response = await ApiClient.post('/habits/$habitId/log', {
        'date': dateStr,
      });
      if (response.statusCode == 200) {
        _habits[habitIndex] = Habit.fromJson(jsonDecode(response.body));
        notifyListeners();
        return true;
      }
    } catch (e) {
      // Offline: Add log and compute streaks locally
      final habit = _habits[habitIndex];
      // Check if already exists
      if (habit.logs.any((l) => l.date == dateStr)) return false;

      final updatedLogs = List<HabitLog>.from(habit.logs);
      updatedLogs.add(HabitLog(
        id: DateTime.now().millisecondsSinceEpoch,
        habitId: habitId,
        date: dateStr,
      ));

      _habits[habitIndex] = _recomputeStreaksLocally(habit, updatedLogs);
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> unlogHabit(int habitId, DateTime date) async {
    final dateStr = DateFormat('yyyy-MM-dd').format(date);
    final habitIndex = _habits.indexWhere((h) => h.id == habitId);
    if (habitIndex == -1) return false;

    try {
      final response = await ApiClient.delete('/habits/$habitId/log?date=$dateStr');
      if (response.statusCode == 200) {
        _habits[habitIndex] = Habit.fromJson(jsonDecode(response.body));
        notifyListeners();
        return true;
      }
    } catch (e) {
      // Offline: Remove log and compute streaks locally
      final habit = _habits[habitIndex];
      final updatedLogs = List<HabitLog>.from(habit.logs);
      updatedLogs.removeWhere((l) => l.date == dateStr);

      _habits[habitIndex] = _recomputeStreaksLocally(habit, updatedLogs);
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> deleteHabit(int habitId) async {
    try {
      final response = await ApiClient.delete('/habits/$habitId');
      if (response.statusCode == 200) {
        _habits.removeWhere((h) => h.id == habitId);
        notifyListeners();
        return true;
      }
    } catch (e) {
      // Offline
      _habits.removeWhere((h) => h.id == habitId);
      notifyListeners();
      return true;
    }
    return false;
  }

  Habit _recomputeStreaksLocally(Habit habit, List<HabitLog> logs) {
    if (logs.isEmpty) {
      return Habit(
        id: habit.id,
        userId: habit.userId,
        name: habit.name,
        frequency: habit.frequency,
        streak: 0,
        bestStreak: habit.bestStreak,
        logs: [],
      );
    }

    // Sort unique dates
    final uniqueDates = logs.map((l) => l.date).toSet().toList();
    uniqueDates.sort();

    final parsedDates = uniqueDates.map((d) => DateFormat('yyyy-MM-dd').parse(d)).toList();

    int maxStreak = 0;
    int currentRun = 0;
    DateTime? prev;

    for (var i = 0; i < parsedDates.length; i++) {
      final d = parsedDates[i];
      if (i == 0) {
        currentRun = 1;
      } else {
        final diff = d.difference(prev!).inHours;
        if (diff <= 28) {
          currentRun++;
        } else if (diff > 28) {
          if (currentRun > maxStreak) maxStreak = currentRun;
          currentRun = 1;
        }
      }
      prev = d;
    }
    if (currentRun > maxStreak) maxStreak = currentRun;

    // Active current streak (today or yesterday completed)
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final yesterdayStr = DateFormat('yyyy-MM-dd').format(DateTime.now().subtract(const Duration(days: 1)));
    final dateSet = uniqueDates.toSet();

    int activeStreak = 0;
    if (dateSet.contains(todayStr) || dateSet.contains(yesterdayStr)) {
      int activeRun = 0;
      var checkDate = DateTime.now();
      if (!dateSet.contains(todayStr) && dateSet.contains(yesterdayStr)) {
        checkDate = DateTime.now().subtract(const Duration(days: 1));
      }

      while (true) {
        final checkStr = DateFormat('yyyy-MM-dd').format(checkDate);
        if (dateSet.contains(checkStr)) {
          activeRun++;
          checkDate = checkDate.subtract(const Duration(days: 1));
        } else {
          break;
        }
      }
      activeStreak = activeRun;
    }

    int best = habit.bestStreak;
    if (maxStreak > best) best = maxStreak;
    if (activeStreak > best) best = activeStreak;

    return Habit(
      id: habit.id,
      userId: habit.userId,
      name: habit.name,
      frequency: habit.frequency,
      streak: activeStreak,
      bestStreak: best,
      logs: logs,
    );
  }

  List<Habit> _getSeedHabits() {
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final yesterdayStr = DateFormat('yyyy-MM-dd').format(DateTime.now().subtract(const Duration(days: 1)));
    final threeDaysAgoStr = DateFormat('yyyy-MM-dd').format(DateTime.now().subtract(const Duration(days: 2)));

    return [
      Habit(
        id: 1,
        userId: 1,
        name: 'Morning Meditate (10m)',
        frequency: 'daily',
        streak: 3,
        bestStreak: 5,
        logs: [
          HabitLog(id: 101, habitId: 1, date: threeDaysAgoStr),
          HabitLog(id: 102, habitId: 1, date: yesterdayStr),
          HabitLog(id: 103, habitId: 1, date: todayStr),
        ],
      ),
      Habit(
        id: 2,
        userId: 1,
        name: 'Read 10 pages of book',
        frequency: 'daily',
        streak: 1,
        bestStreak: 12,
        logs: [
          HabitLog(id: 201, habitId: 2, date: todayStr),
        ],
      ),
      Habit(
        id: 3,
        userId: 1,
        name: 'Hit the gym / Workout',
        frequency: 'daily',
        streak: 0,
        bestStreak: 4,
        logs: [
          HabitLog(id: 301, habitId: 3, date: yesterdayStr),
        ],
      ),
    ];
  }
}
