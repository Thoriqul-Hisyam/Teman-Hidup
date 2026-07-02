import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/todo_provider.dart';
import '../providers/budget_provider.dart';
import '../providers/habit_provider.dart';

class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({Key? key}) : super(key: key);

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();

  final List<Map<String, String>> _messages = [
    {
      'role': 'assistant',
      'text': '👋 Hi! I\'m your Teman Hidup AI Assistant.\n\nI can help you manage your life with natural language commands. Try saying:\n\n'
          '• "add task buy groceries tomorrow"\n'
          '• "log expense 50000 lunch food"\n'
          '• "log income 15000000 salary"\n'
          '• "add habit meditate daily"\n'
          '• "show my tasks"\n'
          '• "show budget summary"\n'
          '• "show habits"\n\n'
          'What would you like to do?',
    },
  ];

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _handleSend() {
    final input = _inputController.text.trim();
    if (input.isEmpty) return;

    setState(() {
      _messages.add({'role': 'user', 'text': input});
    });
    _inputController.clear();

    // Parse command
    final response = _parseCommand(input);

    setState(() {
      _messages.add({'role': 'assistant', 'text': response});
    });
    _scrollToBottom();
  }

  String _parseCommand(String input) {
    final lower = input.toLowerCase();

    // --- ADD TASK ---
    if (lower.startsWith('add task') || lower.startsWith('create task')) {
      final taskText = input.substring(lower.startsWith('add task') ? 9 : 12).trim();
      if (taskText.isEmpty) return '❌ Please specify a task title. Example: "add task buy groceries tomorrow"';

      String title = taskText;
      DateTime? dueDate;

      if (lower.contains('tomorrow')) {
        title = title.replaceAll(RegExp(r'\btomorrow\b', caseSensitive: false), '').trim();
        dueDate = DateTime.now().add(const Duration(days: 1));
      } else if (lower.contains('today')) {
        title = title.replaceAll(RegExp(r'\btoday\b', caseSensitive: false), '').trim();
        dueDate = DateTime.now();
      }

      Provider.of<TodoProvider>(context, listen: false)
          .addTask(title, '', 'medium', dueDate, 'inbox');

      final duePart = dueDate != null ? ' due ${DateFormat('MMM d').format(dueDate)}' : '';
      return '✅ Task created: **$title**$duePart\n\nYou can see it in the Tasks tab.';
    }

    // --- LOG EXPENSE ---
    if (lower.startsWith('log expense') || lower.startsWith('add expense')) {
      final parts = input.substring(lower.startsWith('log expense') ? 12 : 12).trim().split(' ');
      final amount = double.tryParse(parts.isNotEmpty ? parts[0] : '');
      if (amount == null) return '❌ Could not parse amount. Try: "log expense 50000 lunch food"';

      final notes = parts.length > 1 ? parts.sublist(1).where((p) => !_isCategory(p)).join(' ') : '';
      final category = parts.length > 1
          ? parts.sublist(1).firstWhere((p) => _isCategory(p), orElse: () => 'General')
          : 'General';

      Provider.of<BudgetProvider>(context, listen: false)
          .addTransaction('expense', amount, _capitalize(category), notes, DateTime.now());

      return '💸 Expense logged: **Rp ${NumberFormat('#,###').format(amount)}** in $category${notes.isNotEmpty ? ' ($notes)' : ''}\n\nCheck your Budget tab for the update.';
    }

    // --- LOG INCOME ---
    if (lower.startsWith('log income') || lower.startsWith('add income')) {
      final parts = input.substring(lower.startsWith('log income') ? 11 : 11).trim().split(' ');
      final amount = double.tryParse(parts.isNotEmpty ? parts[0] : '');
      if (amount == null) return '❌ Could not parse amount. Try: "log income 15000000 salary"';

      final notes = parts.length > 1 ? parts.sublist(1).join(' ') : '';

      Provider.of<BudgetProvider>(context, listen: false)
          .addTransaction('income', amount, 'Salary', notes, DateTime.now());

      return '💰 Income logged: **Rp ${NumberFormat('#,###').format(amount)}**${notes.isNotEmpty ? ' ($notes)' : ''}\n\nYour balance has been updated.';
    }

    // --- ADD HABIT ---
    if (lower.startsWith('add habit') || lower.startsWith('create habit')) {
      final habitText = input.substring(lower.startsWith('add habit') ? 10 : 13).trim();
      if (habitText.isEmpty) return '❌ Please specify a habit name. Example: "add habit meditate daily"';

      String name = habitText;
      String freq = 'daily';
      if (lower.contains('weekly')) {
        name = name.replaceAll(RegExp(r'\bweekly\b', caseSensitive: false), '').trim();
        freq = 'weekly';
      } else {
        name = name.replaceAll(RegExp(r'\bdaily\b', caseSensitive: false), '').trim();
      }

      Provider.of<HabitProvider>(context, listen: false).addHabit(name, freq);

      return '🔄 Habit created: **$name** ($freq)\n\nStart tracking it in the Habit Tracker!';
    }

    // --- SHOW TASKS ---
    if (lower.contains('show') && lower.contains('task')) {
      final tasks = Provider.of<TodoProvider>(context, listen: false).tasks;
      if (tasks.isEmpty) return '📋 You have no tasks right now.';

      final active = tasks.where((t) => !t.isCompleted).toList();
      final completed = tasks.where((t) => t.isCompleted).length;
      String summary = '📋 **Your Tasks** (${active.length} active, $completed done)\n\n';

      for (var t in active.take(5)) {
        final duePart = t.dueDate != null ? ' — ${DateFormat('MMM d').format(t.dueDate!)}' : '';
        summary += '• ${t.title}$duePart [${t.priority}]\n';
      }
      if (active.length > 5) summary += '• ... and ${active.length - 5} more\n';

      return summary;
    }

    // --- SHOW BUDGET ---
    if (lower.contains('show') && (lower.contains('budget') || lower.contains('balance'))) {
      final budget = Provider.of<BudgetProvider>(context, listen: false);
      return '💰 **Budget Summary**\n\n'
          '• Income: Rp ${NumberFormat('#,###').format(budget.totalIncome)}\n'
          '• Expenses: Rp ${NumberFormat('#,###').format(budget.totalExpense)}\n'
          '• Net Balance: Rp ${NumberFormat('#,###').format(budget.netBalance)}\n\n'
          '${budget.categoryBreakdown.entries.map((e) => '  - ${e.key}: Rp ${NumberFormat('#,###').format(e.value)}').join('\n')}';
    }

    // --- SHOW HABITS ---
    if (lower.contains('show') && lower.contains('habit')) {
      final habits = Provider.of<HabitProvider>(context, listen: false).habits;
      if (habits.isEmpty) return '🔄 No habits tracked yet.';

      String summary = '🔄 **Your Habits** (${habits.length} total)\n\n';
      for (var h in habits) {
        summary += '• ${h.name} — 🔥 ${h.streak} streak (best: ${h.bestStreak})\n';
      }
      return summary;
    }

    // --- HELP / DEFAULT ---
    if (lower.contains('help')) {
      return '🤖 **Available Commands:**\n\n'
          '• "add task [title] [today/tomorrow]"\n'
          '• "log expense [amount] [notes] [category]"\n'
          '• "log income [amount] [notes]"\n'
          '• "add habit [name] [daily/weekly]"\n'
          '• "show my tasks"\n'
          '• "show budget summary"\n'
          '• "show habits"';
    }

    return '🤔 I didn\'t understand that command. Type **help** to see available commands.';
  }

  bool _isCategory(String word) {
    const cats = ['food', 'transport', 'rent', 'bills', 'entertainment', 'salary', 'investment', 'general'];
    return cats.contains(word.toLowerCase());
  }

  String _capitalize(String s) => s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1).toLowerCase()}';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFF6366F1).withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.support_agent, color: Color(0xFF6366F1), size: 20),
            ),
            const SizedBox(width: 8),
            const Text('AI Assistant', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
      body: Column(
        children: [
          // Messages
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final isUser = msg['role'] == 'user';

                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
                    decoration: BoxDecoration(
                      color: isUser
                          ? const Color(0xFF6366F1)
                          : isDark
                              ? Colors.white.withOpacity(0.05)
                              : Colors.grey.shade100,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(16),
                        topRight: const Radius.circular(16),
                        bottomLeft: isUser ? const Radius.circular(16) : Radius.zero,
                        bottomRight: isUser ? Radius.zero : const Radius.circular(16),
                      ),
                      border: isUser
                          ? null
                          : Border.all(color: isDark ? Colors.white.withOpacity(0.08) : Colors.grey.shade200),
                    ),
                    child: Text(
                      msg['text']!,
                      style: TextStyle(
                        color: isUser ? Colors.white : null,
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Input bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              border: Border(
                top: BorderSide(color: isDark ? Colors.white.withOpacity(0.08) : Colors.grey.shade200),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _inputController,
                    onSubmitted: (_) => _handleSend(),
                    decoration: InputDecoration(
                      hintText: 'Type a command...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade100,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  decoration: const BoxDecoration(
                    color: Color(0xFF6366F1),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    onPressed: _handleSend,
                    icon: const Icon(Icons.send, color: Colors.white, size: 20),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
