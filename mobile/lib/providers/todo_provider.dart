import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/api_client.dart';
import '../models/models.dart';

class TodoProvider extends ChangeNotifier {
  List<Task> _tasks = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<Task> get tasks => _tasks;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<Task> get activeTasks => _tasks.where((t) => !t.isCompleted).toList();
  List<Task> get completedTasks => _tasks.where((t) => t.isCompleted).toList();

  Future<void> fetchTasks() async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await ApiClient.get('/tasks');
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        _tasks = data.map((item) => Task.fromJson(item)).toList();
        
        // Cache tasks locally
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('cached_tasks', response.body);
      } else {
        _errorMessage = 'Failed to load tasks';
      }
    } catch (e) {
      // Offline fallback: load cached tasks
      final prefs = await SharedPreferences.getInstance();
      final tasksJson = prefs.getString('cached_tasks');
      if (tasksJson != null) {
        final List<dynamic> data = jsonDecode(tasksJson);
        _tasks = data.map((item) => Task.fromJson(item)).toList();
      } else {
        // Create initial seed tasks if cache is empty
        _tasks = _getSeedTasks();
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addTask(String title, String description, String priority, DateTime? dueDate, String category) async {
    final Map<String, dynamic> body = {
      'title': title,
      'description': description,
      'priority': priority,
      'due_date': dueDate?.toUtc().toIso8601String(),
      'category': category,
    };

    try {
      final response = await ApiClient.post('/tasks', body);
      if (response.statusCode == 201) {
        final newTask = Task.fromJson(jsonDecode(response.body));
        _tasks.insert(0, newTask);
        notifyListeners();
        return true;
      }
    } catch (e) {
      // Offline: generate local mock task
      final localTask = Task(
        id: DateTime.now().millisecondsSinceEpoch,
        userId: 1,
        title: title,
        description: description,
        priority: priority,
        dueDate: dueDate,
        category: category,
        isCompleted: false,
        createdAt: DateTime.now(),
      );
      _tasks.insert(0, localTask);
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> toggleTaskCompletion(int taskId) async {
    final taskIndex = _tasks.indexWhere((t) => t.id == taskId);
    if (taskIndex == -1) return false;

    final task = _tasks[taskIndex];
    final updatedCompletion = !task.isCompleted;

    try {
      final response = await ApiClient.put('/tasks/$taskId', {
        'is_completed': updatedCompletion,
      });

      if (response.statusCode == 200) {
        _tasks[taskIndex] = Task.fromJson(jsonDecode(response.body));
        notifyListeners();
        return true;
      }
    } catch (e) {
      // Offline
      _tasks[taskIndex] = Task(
        id: task.id,
        userId: task.userId,
        title: task.title,
        description: task.description,
        priority: task.priority,
        dueDate: task.dueDate,
        category: task.category,
        isCompleted: updatedCompletion,
        completedAt: updatedCompletion ? DateTime.now() : null,
        createdAt: task.createdAt,
      );
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> deleteTask(int taskId) async {
    try {
      final response = await ApiClient.delete('/tasks/$taskId');
      if (response.statusCode == 200) {
        _tasks.removeWhere((t) => t.id == taskId);
        notifyListeners();
        return true;
      }
    } catch (e) {
      // Offline
      _tasks.removeWhere((t) => t.id == taskId);
      notifyListeners();
      return true;
    }
    return false;
  }

  List<Task> _getSeedTasks() {
    return [
      Task(
        id: 1,
        userId: 1,
        title: 'Finalize Pitch Deck',
        description: 'Prepare presentation slides for seed investors meeting next Monday.',
        priority: 'high',
        dueDate: DateTime.now().add(const Duration(days: 3)),
        category: 'work',
        isCompleted: false,
        createdAt: DateTime.now(),
      ),
      Task(
        id: 2,
        userId: 1,
        title: 'Weekly Groceries shopping',
        description: 'Buy fresh apples, chicken, spinach, eggs, and milk.',
        priority: 'low',
        dueDate: DateTime.now(),
        category: 'personal',
        isCompleted: false,
        createdAt: DateTime.now(),
      ),
      Task(
        id: 3,
        userId: 1,
        title: 'Review landing page copy',
        description: 'Read the draft on public docs and check for typos.',
        priority: 'medium',
        dueDate: DateTime.now().add(const Duration(days: 1)),
        category: 'marketing',
        isCompleted: true,
        completedAt: DateTime.now().subtract(const Duration(hours: 4)),
        createdAt: DateTime.now(),
      ),
    ];
  }
}
