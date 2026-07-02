import 'dart:convert';
import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../models/models.dart';

class DocumentsProvider extends ChangeNotifier {
  List<Document> _documents = [];
  bool _isLoading = false;

  List<Document> get documents => _documents;
  bool get isLoading => _isLoading;

  Future<void> fetchDocuments() async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await ApiClient.get('/vault');
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        _documents = data.map((item) => Document.fromJson(item)).toList();
      }
    } catch (_) {
      _documents = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addDocument({
    required String type,
    required String title,
    required String docNumber,
    DateTime? expiryDate,
    bool isEncrypted = false,
  }) async {
    try {
      final response = await ApiClient.post('/vault', {
        'type': type,
        'title': title,
        'doc_number': docNumber,
        'expiry_date': expiryDate?.toUtc().toIso8601String(),
        'is_encrypted': isEncrypted,
      });

      if (response.statusCode == 201) {
        final document = Document.fromJson(jsonDecode(response.body));
        _documents.insert(0, document);
        notifyListeners();
        return true;
      }
    } catch (_) {}

    return false;
  }

  Future<bool> deleteDocument(int id) async {
    try {
      final response = await ApiClient.delete('/vault/$id');
      if (response.statusCode == 200) {
        _documents.removeWhere((item) => item.id == id);
        notifyListeners();
        return true;
      }
    } catch (_) {}

    _documents.removeWhere((item) => item.id == id);
    notifyListeners();
    return true;
  }
}
