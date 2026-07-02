import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/api_client.dart';
import '../models/models.dart';

class BudgetProvider extends ChangeNotifier {
  List<Transaction> _transactions = [];
  bool _isLoading = false;
  double _totalIncome = 0.0;
  double _totalExpense = 0.0;
  Map<String, double> _categoryBreakdown = {};

  List<Transaction> get transactions => _transactions;
  bool get isLoading => _isLoading;
  double get totalIncome => _totalIncome;
  double get totalExpense => _totalExpense;
  double get netBalance => _totalIncome - _totalExpense;
  Map<String, double> get categoryBreakdown => _categoryBreakdown;

  Future<void> fetchTransactions() async {
    _isLoading = true;
    notifyListeners();

    try {
      final txResponse = await ApiClient.get('/budget/transactions');
      final summaryResponse = await ApiClient.get('/budget/summary');

      if (txResponse.statusCode == 200) {
        final List<dynamic> data = jsonDecode(txResponse.body);
        _transactions = data.map((item) => Transaction.fromJson(item)).toList();
        
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('cached_transactions', txResponse.body);
      }

      if (summaryResponse.statusCode == 200) {
        final data = jsonDecode(summaryResponse.body);
        _totalIncome = (data['total_income'] as num?)?.toDouble() ?? 0.0;
        _totalExpense = (data['total_expense'] as num?)?.toDouble() ?? 0.0;
        
        _categoryBreakdown = {};
        if (data['category_breakdown'] != null) {
          (data['category_breakdown'] as Map<String, dynamic>).forEach((key, value) {
            _categoryBreakdown[key] = (value as num).toDouble();
          });
        }
      }
    } catch (e) {
      // Offline fallback: load cached transactions and compute locally
      final prefs = await SharedPreferences.getInstance();
      final txJson = prefs.getString('cached_transactions');
      if (txJson != null) {
        final List<dynamic> data = jsonDecode(txJson);
        _transactions = data.map((item) => Transaction.fromJson(item)).toList();
      } else {
        _transactions = _getSeedTransactions();
      }
      _recalculateSummaryLocally();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addTransaction(String type, double amount, String category, String notes, DateTime date) async {
    final Map<String, dynamic> body = {
      'type': type,
      'amount': amount,
      'category': category,
      'notes': notes,
      'date': date.toUtc().toIso8601String(),
    };

    try {
      final response = await ApiClient.post('/budget/transactions', body);
      if (response.statusCode == 201) {
        final newTx = Transaction.fromJson(jsonDecode(response.body));
        _transactions.insert(0, newTx);
        await fetchTransactions(); // Refresh summary and categories
        return true;
      }
    } catch (e) {
      // Offline
      final mockTx = Transaction(
        id: DateTime.now().millisecondsSinceEpoch,
        userId: 1,
        type: type,
        amount: amount,
        category: category,
        notes: notes,
        date: date,
      );
      _transactions.insert(0, mockTx);
      _recalculateSummaryLocally();
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> deleteTransaction(int id) async {
    try {
      final response = await ApiClient.delete('/budget/transactions/$id');
      if (response.statusCode == 200) {
        _transactions.removeWhere((tx) => tx.id == id);
        await fetchTransactions();
        return true;
      }
    } catch (e) {
      // Offline
      _transactions.removeWhere((tx) => tx.id == id);
      _recalculateSummaryLocally();
      notifyListeners();
      return true;
    }
    return false;
  }

  void _recalculateSummaryLocally() {
    _totalIncome = 0.0;
    _totalExpense = 0.0;
    _categoryBreakdown = {};

    for (var tx in _transactions) {
      if (tx.type == 'income') {
        _totalIncome += tx.amount;
      } else if (tx.type == 'expense') {
        _totalExpense += tx.amount;
        _categoryBreakdown[tx.category] = (_categoryBreakdown[tx.category] ?? 0.0) + tx.amount;
      }
    }
  }

  List<Transaction> _getSeedTransactions() {
    return [
      Transaction(
        id: 1,
        userId: 1,
        type: 'income',
        amount: 15000000.0,
        category: 'Salary',
        notes: 'Monthly project retainer',
        date: DateTime.now().subtract(const Duration(days: 5)),
      ),
      Transaction(
        id: 2,
        userId: 1,
        type: 'expense',
        amount: 80000.0,
        category: 'Food',
        notes: 'Lunch with marketing team',
        date: DateTime.now().subtract(const Duration(days: 2)),
      ),
      Transaction(
        id: 3,
        userId: 1,
        type: 'expense',
        amount: 250000.0,
        category: 'Transport',
        notes: 'Monthly train pass',
        date: DateTime.now().subtract(const Duration(days: 1)),
      ),
      Transaction(
        id: 4,
        userId: 1,
        type: 'expense',
        amount: 120000.0,
        category: 'Entertainment',
        notes: 'Movie ticket and popcorn',
        date: DateTime.now(),
      ),
    ];
  }
}
