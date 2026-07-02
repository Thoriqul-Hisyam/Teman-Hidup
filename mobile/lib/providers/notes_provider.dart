import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/api_client.dart';
import '../models/models.dart';

class NotesProvider extends ChangeNotifier {
  List<Note> _notes = [];
  bool _isLoading = false;

  List<Note> get notes => _notes;
  bool get isLoading => _isLoading;

  List<Note> get activeNotes => _notes.where((n) => !n.isArchived).toList();
  List<Note> get archivedNotes => _notes.where((n) => n.isArchived).toList();

  Future<void> fetchNotes() async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await ApiClient.get('/notes');
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        _notes = data.map((item) => Note.fromJson(item)).toList();
        
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('cached_notes', response.body);
      }
    } catch (e) {
      // Offline fallback: load cached notes
      final prefs = await SharedPreferences.getInstance();
      final notesJson = prefs.getString('cached_notes');
      if (notesJson != null) {
        final List<dynamic> data = jsonDecode(notesJson);
        _notes = data.map((item) => Note.fromJson(item)).toList();
      } else {
        _notes = _getSeedNotes();
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addNote(String title, String content, String color) async {
    try {
      final response = await ApiClient.post('/notes', {
        'title': title,
        'content': content,
        'color': color,
      });
      if (response.statusCode == 201) {
        final newNote = Note.fromJson(jsonDecode(response.body));
        _notes.insert(0, newNote);
        _sortNotes();
        notifyListeners();
        return true;
      }
    } catch (e) {
      // Offline
      final mockNote = Note(
        id: DateTime.now().millisecondsSinceEpoch,
        userId: 1,
        title: title,
        content: content,
        isPinned: false,
        isArchived: false,
        color: color,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      _notes.insert(0, mockNote);
      _sortNotes();
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> updateNote(int id, {String? title, String? content, String? color, bool? isPinned, bool? isArchived}) async {
    final noteIndex = _notes.indexWhere((n) => n.id == id);
    if (noteIndex == -1) return false;

    final note = _notes[noteIndex];
    final Map<String, dynamic> body = {};
    if (title != null) body['title'] = title;
    if (content != null) body['content'] = content;
    if (color != null) body['color'] = color;
    if (isPinned != null) body['is_pinned'] = isPinned;
    if (isArchived != null) body['is_archived'] = isArchived;

    try {
      final response = await ApiClient.put('/notes/$id', body);
      if (response.statusCode == 200) {
        _notes[noteIndex] = Note.fromJson(jsonDecode(response.body));
        _sortNotes();
        notifyListeners();
        return true;
      }
    } catch (e) {
      // Offline
      _notes[noteIndex] = Note(
        id: note.id,
        userId: note.userId,
        title: title ?? note.title,
        content: content ?? note.content,
        color: color ?? note.color,
        isPinned: isPinned ?? note.isPinned,
        isArchived: isArchived ?? note.isArchived,
        createdAt: note.createdAt,
        updatedAt: DateTime.now(),
      );
      _sortNotes();
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> deleteNote(int id) async {
    try {
      final response = await ApiClient.delete('/notes/$id');
      if (response.statusCode == 200) {
        _notes.removeWhere((n) => n.id == id);
        notifyListeners();
        return true;
      }
    } catch (e) {
      // Offline
      _notes.removeWhere((n) => n.id == id);
      notifyListeners();
      return true;
    }
    return false;
  }

  void _sortNotes() {
    _notes.sort((a, b) {
      if (a.isPinned && !b.isPinned) return -1;
      if (!a.isPinned && b.isPinned) return 1;
      return b.updatedAt.compareTo(a.updatedAt);
    });
  }

  List<Note> _getSeedNotes() {
    return [
      Note(
        id: 1,
        userId: 1,
        title: 'Business Idea brainstorming',
        content: '- LifeOS: Personal helper connecting finance, tasks, habits, and car service alerts.\n- Monitization: Premium subscription at 5k/month.\n- Marketing: Target tech-savvy founders & freelancers.',
        isPinned: true,
        isArchived: false,
        color: '#E0E7FF', // Indigo tint
        createdAt: DateTime.now().subtract(const Duration(days: 3)),
        updatedAt: DateTime.now().subtract(const Duration(days: 1)),
      ),
      Note(
        id: 2,
        userId: 1,
        title: 'Books to Read 2026',
        content: '1. Build by Tony Fadell (Essential founder advice)\n2. Zero to One by Peter Thiel\n3. Atomic Habits by James Clear (For the Habit tracker feature logic!)',
        isPinned: false,
        isArchived: false,
        color: '#D1FAE5', // Emerald tint
        createdAt: DateTime.now().subtract(const Duration(days: 2)),
        updatedAt: DateTime.now().subtract(const Duration(days: 2)),
      ),
    ];
  }
}
