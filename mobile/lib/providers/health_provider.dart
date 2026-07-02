import 'dart:convert';
import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../models/models.dart';

class HealthProvider extends ChangeNotifier {
  List<HealthRecord> _records = [];
  Map<String, dynamic> _prediction = {};
  bool _isLoading = false;

  List<HealthRecord> get records => _records;
  Map<String, dynamic> get prediction => _prediction;
  bool get isLoading => _isLoading;

  Future<void> fetchHealthData() async {
    _isLoading = true;
    notifyListeners();

    try {
      final recordsResponse = await ApiClient.get('/health');
      final predictionResponse = await ApiClient.get('/health/prediction');

      if (recordsResponse.statusCode == 200) {
        final List<dynamic> data = jsonDecode(recordsResponse.body);
        _records = data.map((item) => HealthRecord.fromJson(item)).toList();
      }

      if (predictionResponse.statusCode == 200) {
        _prediction = jsonDecode(predictionResponse.body);
      }
    } catch (_) {
      _records = [];
      _prediction = {};
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> saveDailyLog({
    required DateTime date,
    DateTime? startDate,
    DateTime? endDate,
    int cycleLength = 28,
    int periodLength = 5,
    required String symptoms,
    required String mood,
    required int waterIntake,
  }) async {
    try {
      final response = await ApiClient.post('/health', {
        'date': date.toUtc().toIso8601String(),
        'start_date': startDate?.toUtc().toIso8601String(),
        'end_date': endDate?.toUtc().toIso8601String(),
        'cycle_length': cycleLength,
        'period_length': periodLength,
        'symptoms': symptoms,
        'mood': mood,
        'water_intake': waterIntake,
      });

      if (response.statusCode == 200 || response.statusCode == 201) {
        final record = HealthRecord.fromJson(jsonDecode(response.body));
        _records.removeWhere((item) => item.date.year == record.date.year && item.date.month == record.date.month && item.date.day == record.date.day);
        _records.insert(0, record);
        notifyListeners();
        // Also fetch predictions again as averages might change
        fetchHealthData();
        return true;
      }
    } catch (_) {}

    return false;
  }

  Future<bool> deleteHealthRecord(int id) async {
    try {
      final response = await ApiClient.delete('/health/$id');
      if (response.statusCode == 200) {
        _records.removeWhere((item) => item.id == id);
        notifyListeners();
        // Also refetch to update predictions
        fetchHealthData();
        return true;
      }
    } catch (_) {}
    return false;
  }
}
