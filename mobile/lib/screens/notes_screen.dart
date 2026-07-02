import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/notes_provider.dart';
import '../models/models.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({Key? key}) : super(key: key);

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  String _selectedColor = '#FFFFFF';

  // Preset of cohesive aesthetic colors
  final List<String> _noteColors = [
    '#FFFFFF', // White
    '#E0E7FF', // Indigo tint
    '#D1FAE5', // Emerald tint
    '#FEF3C7', // Amber tint
    '#FEE2E2', // Red tint
    '#CFFAFE', // Cyan tint
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Color _parseColor(String hexColor) {
    try {
      String hex = hexColor.replaceAll('#', '');
      if (hex.length == 6) hex = 'FF' + hex;
      return Color(int.parse(hex, radix: 16));
    } catch (e) {
      return Colors.white;
    }
  }

  void _showAddNoteSheet({Note? noteToEdit}) {
    if (noteToEdit != null) {
      _titleController.text = noteToEdit.title;
      _contentController.text = noteToEdit.content;
      _selectedColor = noteToEdit.color;
    } else {
      _titleController.clear();
      _contentController.clear();
      _selectedColor = '#FFFFFF';
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      noteToEdit != null ? 'Edit Note' : 'Add New Note',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                        labelText: 'Note Title',
                        prefixIcon: Icon(Icons.title),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _contentController,
                      maxLines: 6,
                      decoration: const InputDecoration(
                        labelText: 'Note content...',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Color Palette Selector
                    const Text('Select Background Color:', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 48,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: _noteColors.length,
                        itemBuilder: (context, index) {
                          final cHex = _noteColors[index];
                          final cVal = _parseColor(cHex);
                          final isSelected = _selectedColor == cHex;
                          return GestureDetector(
                            onTap: () {
                              setSheetState(() => _selectedColor = cHex);
                            },
                            child: Container(
                              margin: const EdgeInsets.only(right: 12),
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: cVal,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSelected ? const Color(0xFF6366F1) : Colors.grey.withOpacity(0.3),
                                  width: isSelected ? 3.0 : 1.0,
                                ),
                              ),
                              child: isSelected
                                  ? Icon(
                                      Icons.check,
                                      color: cHex == '#FFFFFF' ? Colors.black : Colors.indigo.shade900,
                                    )
                                  : null,
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 24),

                    ElevatedButton(
                      onPressed: () {
                        if (_contentController.text.trim().isEmpty) return;
                        final notesProvider = Provider.of<NotesProvider>(context, listen: false);
                        
                        if (noteToEdit != null) {
                          notesProvider.updateNote(
                            noteToEdit.id,
                            title: _titleController.text.trim(),
                            content: _contentController.text.trim(),
                            color: _selectedColor,
                          );
                        } else {
                          notesProvider.addNote(
                            _titleController.text.trim(),
                            _contentController.text.trim(),
                            _selectedColor,
                          );
                        }
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6366F1),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: Text(
                        noteToEdit != null ? 'Save Changes' : 'Add Note',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final notes = Provider.of<NotesProvider>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notes', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => notes.fetchNotes(),
          ),
        ],
      ),
      body: notes.isLoading
          ? const Center(child: CircularProgressIndicator())
          : notes.activeNotes.isEmpty
              ? const Center(
                  child: Text(
                    'No notes active. Tap + to add one!',
                    style: TextStyle(color: Colors.grey),
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 88),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.95,
                  ),
                  itemCount: notes.activeNotes.length,
                  itemBuilder: (context, index) {
                    final note = notes.activeNotes[index];
                    final noteBg = _parseColor(note.color);
                    final isLightBg = note.color == '#FFFFFF';

                    return GestureDetector(
                      onTap: () => _showAddNoteSheet(noteToEdit: note),
                      child: Card(
                        color: noteBg,
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: note.isPinned 
                              ? const Color(0xFF6366F1).withOpacity(0.8) 
                              : Colors.grey.withOpacity(0.12),
                            width: note.isPinned ? 2 : 1,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Title and Pin Row
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      note.title.isNotEmpty ? note.title : 'Untitled',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: isLightBg ? Colors.indigo.shade900 : Colors.black87,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () => notes.updateNote(note.id, isPinned: !note.isPinned),
                                    child: Icon(
                                      note.isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                                      size: 16,
                                      color: note.isPinned 
                                        ? const Color(0xFF6366F1) 
                                        : (isLightBg ? Colors.indigo.shade300 : Colors.black45),
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(height: 8, thickness: 0.5),
                              
                              // Content Block
                              Expanded(
                                child: Text(
                                  note.content,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isLightBg ? Colors.indigo.shade900 : Colors.black54,
                                    height: 1.3,
                                  ),
                                  maxLines: 5,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              
                              // Controls Footer
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  GestureDetector(
                                    onTap: () => notes.updateNote(note.id, isArchived: true),
                                    child: Icon(
                                      Icons.archive_outlined,
                                      size: 16,
                                      color: isLightBg ? Colors.indigo.shade400 : Colors.black45,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  GestureDetector(
                                    onTap: () => notes.deleteNote(note.id),
                                    child: const Icon(
                                      Icons.delete_outline,
                                      size: 16,
                                      color: Colors.redAccent,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddNoteSheet(),
        backgroundColor: const Color(0xFF6366F1),
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
      floatingActionButtonLocation: const _OffsetFabLocation(),
    );
  }
}

class _OffsetFabLocation extends FloatingActionButtonLocation {
  const _OffsetFabLocation();

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry scaffoldGeometry) {
    final double fabX = scaffoldGeometry.scaffoldSize.width - 
        scaffoldGeometry.minInsets.right - 
        scaffoldGeometry.floatingActionButtonSize.width - 16;
    final double fabY = scaffoldGeometry.scaffoldSize.height - 
        scaffoldGeometry.minInsets.bottom - 
        scaffoldGeometry.floatingActionButtonSize.height - 96;
    return Offset(fabX, fabY);
  }
}
