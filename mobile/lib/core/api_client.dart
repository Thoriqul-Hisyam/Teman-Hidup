import 'dart:convert';
import 'dart:io' show Platform;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiClient {
  static const String _pcIp = '192.168.17.9';      // IP Wi-Fi untuk HP fisik
  static const String _emulatorIp = '10.0.2.2';     // IP untuk Android Emulator
  static const int _port = 8080;

  // Set ke true jika menggunakan Emulator, false jika menggunakan HP fisik
  static const bool useEmulator = true;

  static String get baseUrl {
    try {
      if (Platform.isAndroid) {
        return 'http://${useEmulator ? _emulatorIp : _pcIp}:$_port/api';
      }
    } catch (_) {}
    return 'http://localhost:$_port/api';
  }

  static String? _token;

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('auth_token');
  }

  static Future<void> setToken(String token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
  }

  static Future<void> clearToken() async {
    _token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
  }

  static bool get isAuthenticated => _token != null;

  static Map<String, String> _getHeaders() {
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (_token != null) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  static Future<http.Response> get(String path) async {
    final url = Uri.parse('$baseUrl$path');
    return await http.get(url, headers: _getHeaders());
  }

  static Future<http.Response> post(String path, Map<String, dynamic> body) async {
    final url = Uri.parse('$baseUrl$path');
    return await http.post(url, headers: _getHeaders(), body: jsonEncode(body));
  }

  static Future<http.Response> put(String path, Map<String, dynamic> body) async {
    final url = Uri.parse('$baseUrl$path');
    return await http.put(url, headers: _getHeaders(), body: jsonEncode(body));
  }

  static Future<http.Response> delete(String path) async {
    final url = Uri.parse('$baseUrl$path');
    return await http.delete(url, headers: _getHeaders());
  }

  // Upload document scan
  static Future<http.StreamedResponse> uploadDocument({
    required String path,
    required Map<String, String> fields,
    required String filePath,
  }) async {
    final url = Uri.parse('$baseUrl$path');
    final request = http.MultipartRequest('POST', url);
    
    // Add headers
    if (_token != null) {
      request.headers['Authorization'] = 'Bearer $_token';
    }

    // Add fields
    request.fields.addAll(fields);

    // Add file
    final file = await http.MultipartFile.fromPath('file', filePath);
    request.files.add(file);

    return await request.send();
  }
}
