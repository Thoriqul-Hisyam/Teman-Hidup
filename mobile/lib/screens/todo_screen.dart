import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/todo_provider.dart';
import '../models/models.dart';

class TodoScreen extends StatefulWidget {
  const TodoScreen({Key? key}) : super(key: key);

  @override
  State<TodoScreen> createState() => _TodoScreenState();
}

class _TodoScreenState extends State<TodoScreen> {
  String _selectedCategory = 'all';
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  String _taskPriority = 'medium';
  String _taskCategory = 'inbox';
  DateTime? _taskDueDate;

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _showAddTaskSheet() {
    _titleController.clear();
    _descController.clear();
    _taskPriority = 'medium';
    _taskCategory = 'inbox';
    _taskDueDate = null;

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
                    const Text(
                      'Add New Task',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                        labelText: 'Task Title',
                        prefixIcon: Icon(Icons.title),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _descController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        prefixIcon: Icon(Icons.description_outlined),
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Priority selector
                    Row(
                      children: [
                        const Text('Priority: ', style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(width: 8),
                        ...['low', 'medium', 'high'].map((p) {
                          final isSelected = _taskPriority == p;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8.0),
                            child: ChoiceChip(
                              label: Text(p.toUpperCase()),
                              selected: isSelected,
                              selectedColor: const Color(0xFF6366F1),
                              onSelected: (val) {
                                if (val) setSheetState(() => _taskPriority = p);
                              },
                            ),
                          );
                        }).toList(),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Category Selector
                    Row(
                      children: [
                        const Text('Category: ', style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(width: 8),
                        DropdownButton<String>(
                          value: _taskCategory,
                          items: const [
                            DropdownMenuItem(value: 'inbox', child: Text('Inbox')),
                            DropdownMenuItem(value: 'work', child: Text('Work')),
                            DropdownMenuItem(value: 'personal', child: Text('Personal')),
                            DropdownMenuItem(value: 'marketing', child: Text('Marketing')),
                          ],
                          onChanged: (val) {
                            if (val != null) setSheetState(() => _taskCategory = val);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Due Date Picker
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _taskDueDate == null
                              ? 'No Due Date Set'
                              : 'Due Date: ${DateFormat('yyyy-MM-dd').format(_taskDueDate!)}',
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                        TextButton.icon(
                          onPressed: () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate: DateTime.now(),
                              firstDate: DateTime.now().subtract(const Duration(days: 365)),
                              lastDate: DateTime.now().add(const Duration(days: 3650)),
                            );
                            if (date != null) {
                              setSheetState(() => _taskDueDate = date);
                            }
                          },
                          icon: const Icon(Icons.date_range),
                          label: const Text('Pick Date'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    ElevatedButton(
                      onPressed: () {
                        if (_titleController.text.trim().isEmpty) return;
                        Provider.of<TodoProvider>(context, listen: false).addTask(
                          _titleController.text.trim(),
                          _descController.text.trim(),
                          _taskPriority,
                          _taskDueDate,
                          _taskCategory,
                        );
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6366F1),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Create Task', style: TextStyle(fontWeight: FontWeight.bold)),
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
    final todo = Provider.of<TodoProvider>(context);

    // Filter tasks based on category selection
    List<Task> filteredTasks = todo.tasks.where((t) {
      if (_selectedCategory == 'all') return true;
      if (_selectedCategory == 'completed') return t.isCompleted;
      if (_selectedCategory == 'active') return !t.isCompleted;
      return t.category == _selectedCategory;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasks', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => todo.fetchTasks(),
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Chips Carousel row
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                _buildFilterChip('all', 'All'),
                _buildFilterChip('active', 'Active'),
                _buildFilterChip('completed', 'Completed'),
                _buildFilterChip('work', 'Work'),
                _buildFilterChip('personal', 'Personal'),
                _buildFilterChip('marketing', 'Marketing'),
              ],
            ),
          ),
          
          Expanded(
            child: todo.isLoading
                ? const Center(child: CircularProgressIndicator())
                : filteredTasks.isEmpty
                    ? const Center(
                        child: Text(
                          'No tasks found.',
                          style: TextStyle(color: Colors.grey),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(left: 16, right: 16, top: 8, bottom: 88),
                        itemCount: filteredTasks.length,
                        itemBuilder: (context, index) {
                          final task = filteredTasks[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              leading: Checkbox(
                                value: task.isCompleted,
                                activeColor: const Color(0xFF6366F1),
                                onChanged: (_) => todo.toggleTaskCompletion(task.id),
                              ),
                              title: Text(
                                task.title,
                                style: TextStyle(
                                  decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                                  color: task.isCompleted ? Colors.grey : null,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (task.description.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      task.description,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ],
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      // Priority indicator tag
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: _getPriorityColor(task.priority).withOpacity(0.12),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          task.priority.toUpperCase(),
                                          style: TextStyle(
                                            color: _getPriorityColor(task.priority),
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      // Category tag
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: Colors.grey.withOpacity(0.12),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          task.category.toUpperCase(),
                                          style: const TextStyle(
                                            color: Colors.grey,
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      if (task.dueDate != null) ...[
                                        const SizedBox(width: 8),
                                        Icon(Icons.date_range, size: 12, color: Colors.grey.shade400),
                                        const SizedBox(width: 2),
                                        Text(
                                          DateFormat('MMM d').format(task.dueDate!),
                                          style: const TextStyle(color: Colors.grey, fontSize: 10),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                                onPressed: () => todo.deleteTask(task.id),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddTaskSheet,
        backgroundColor: const Color(0xFF6366F1),
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
      floatingActionButtonLocation: const _OffsetFabLocation(),
    );
  }

  Widget _buildFilterChip(String value, String label) {
    final isSelected = _selectedCategory == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        selectedColor: const Color(0xFF6366F1).withOpacity(0.2),
        onSelected: (val) {
          setState(() {
            _selectedCategory = value;
          });
        },
      ),
    );
  }

  Color _getPriorityColor(String priority) {
    switch (priority) {
      case 'high':
        return Colors.redAccent;
      case 'low':
        return Colors.blueAccent;
      case 'medium':
      default:
        return Colors.orangeAccent;
    }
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
