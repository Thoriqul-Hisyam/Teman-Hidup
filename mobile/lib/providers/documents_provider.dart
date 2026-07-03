import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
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
    required String title,
    required String filePath,
  }) async {
    try {
      final ext = filePath.split('.').last.toLowerCase();
      final fields = {
        'title': title,
        'type': ext,
        'doc_number': '',
        'is_encrypted': 'false',
      };

      final streamedResponse = await ApiClient.uploadDocument(
        path: '/vault',
        fields: fields,
        filePath: filePath,
      );

      if (streamedResponse.statusCode == 201) {
        final response = await http.Response.fromStream(streamedResponse);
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
