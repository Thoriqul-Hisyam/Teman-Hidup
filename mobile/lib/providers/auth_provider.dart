import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/api_client.dart';
import '../models/models.dart';

class AuthProvider extends ChangeNotifier {
  User? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;

  User? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> tryAutoLogin() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await ApiClient.init();
      if (ApiClient.isAuthenticated) {
        final response = await ApiClient.get('/auth/profile');
        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          _currentUser = User.fromJson(data);
        } else {
          // Token expired or invalid
          await ApiClient.clearToken();
        }
      }
    } catch (e) {
      // Offline fallback: load cached user profile
      final prefs = await SharedPreferences.getInstance();
      final userJson = prefs.getString('cached_user');
      if (userJson != null) {
        _currentUser = User.fromJson(jsonDecode(userJson));
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await ApiClient.post('/auth/login', {
        'email': email,
        'password': password,
      });

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final token = data['token'];
        _currentUser = User.fromJson(data['user']);
        
        await ApiClient.setToken(token);
        
        // Cache user info
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('cached_user', jsonEncode(_currentUser!.toJson()));
        
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        final data = jsonDecode(response.body);
        _errorMessage = data['error'] ?? 'Login failed';
      }
    } catch (e) {
      // Mock Login for offline/quick demo testing
      if (email == 'user@lifeos.com' && password == 'password') {
        _currentUser = User(id: 1, name: 'Startup Founder', email: email);
        await ApiClient.setToken('mock_offline_token');
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('cached_user', jsonEncode(_currentUser!.toJson()));
        _isLoading = false;
        notifyListeners();
        return true;
      }
      _errorMessage = 'Connection failed. Use user@lifeos.com / password for offline mode.';
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<bool> register(String name, String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await ApiClient.post('/auth/register', {
        'name': name,
        'email': email,
        'password': password,
      });

      if (response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final token = data['token'];
        _currentUser = User.fromJson(data['user']);
        
        await ApiClient.setToken(token);
        
        // Cache user info
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('cached_user', jsonEncode(_currentUser!.toJson()));
        
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        final data = jsonDecode(response.body);
        _errorMessage = data['error'] ?? 'Registration failed';
      }
    } catch (e) {
      _errorMessage = 'Network connection failed: $e';
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<void> logout() async {
    _currentUser = null;
    await ApiClient.clearToken();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('cached_user');
    notifyListeners();
  }
}
