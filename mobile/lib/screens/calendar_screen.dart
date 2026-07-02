import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/todo_provider.dart';
import '../providers/reminders_provider.dart';
import '../models/models.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  /// Check if a recurring reminder falls on a given day
  bool _reminderFallsOnDay(Reminder reminder, DateTime day) {
    final trigger = reminder.triggerTime;

    switch (reminder.type) {
      case 'once':
        return _isSameDay(trigger, day);
      case 'daily':
        // Every day from trigger onwards
        return !day.isBefore(DateTime(trigger.year, trigger.month, trigger.day));
      case 'weekly':
        if (day.isBefore(DateTime(trigger.year, trigger.month, trigger.day))) return false;
        return day.weekday == trigger.weekday;
      case 'monthly':
        if (day.isBefore(DateTime(trigger.year, trigger.month, trigger.day))) return false;
        return day.day == trigger.day;
      case 'yearly':
        if (day.isBefore(DateTime(trigger.year, trigger.month, trigger.day))) return false;
        return day.month == trigger.month && day.day == trigger.day;
      default:
        // For custom interval
        if (reminder.intervalDays > 0) {
          if (day.isBefore(DateTime(trigger.year, trigger.month, trigger.day))) return false;
          final diff = DateTime(day.year, day.month, day.day)
              .difference(DateTime(trigger.year, trigger.month, trigger.day))
              .inDays;
          return diff % reminder.intervalDays == 0;
        }
        return _isSameDay(trigger, day);
    }
  }

  @override
  Widget build(BuildContext context) {
    final todo = Provider.of<TodoProvider>(context);
    final remindersProvider = Provider.of<RemindersProvider>(context);
    final activeReminders = remindersProvider.activeReminders;

    // Filter tasks for the selected day
    final dayTasks = todo.tasks.where((task) {
      if (task.dueDate == null) return false;
      return _isSameDay(task.dueDate!, _selectedDay);
    }).toList();

    // Filter reminders for the selected day
    final dayReminders = activeReminders.where((r) {
      return _reminderFallsOnDay(r, _selectedDay);
    }).toList();

    final totalAgendaItems = dayTasks.length + dayReminders.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendar Schedule', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: Column(
        children: [
          // Custom Calendar Month Navigation Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  DateFormat('MMMM yyyy').format(_focusedDay),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left),
                      onPressed: () {
                        setState(() {
                          _focusedDay = DateTime(_focusedDay.year, _focusedDay.month - 1);
                        });
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right),
                      onPressed: () {
                        setState(() {
                          _focusedDay = DateTime(_focusedDay.year, _focusedDay.month + 1);
                        });
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Calendar Grid Days
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Column(
              children: [
                // Weekday labels
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: const [
                    Text('Sun', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.redAccent)),
                    Text('Mon', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text('Tue', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text('Wed', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text('Thu', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text('Fri', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text('Sat', style: TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 8),

                // Days numbers grid builder
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 6,
                  ),
                  itemCount: _daysInMonth(_focusedDay),
                  itemBuilder: (context, index) {
                    final dayNum = index + 1;
                    final dayDate = DateTime(_focusedDay.year, _focusedDay.month, dayNum);
                    final isSelected = _isSameDay(dayDate, _selectedDay);
                    final isToday = _isSameDay(dayDate, DateTime.now());

                    // Check if day has any tasks
                    final hasTasks = todo.tasks.any((t) =>
                        t.dueDate != null && _isSameDay(t.dueDate!, dayDate));

                    // Check if day has any active reminders
                    final hasReminders = activeReminders.any((r) =>
                        _reminderFallsOnDay(r, dayDate));

                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedDay = dayDate;
                        });
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isSelected
                              ? const Color(0xFF6366F1)
                              : isToday
                                  ? const Color(0xFF6366F1).withOpacity(0.15)
                                  : Colors.transparent,
                          border: isToday && !isSelected
                              ? Border.all(color: const Color(0xFF6366F1), width: 1)
                              : null,
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Text(
                              '$dayNum',
                              style: TextStyle(
                                fontWeight: isSelected || isToday ? FontWeight.bold : FontWeight.normal,
                                color: isSelected
                                    ? Colors.white
                                    : isToday
                                        ? const Color(0xFF6366F1)
                                        : null,
                              ),
                            ),
                            // Dot indicators for tasks & reminders
                            if ((hasTasks || hasReminders) && !isSelected)
                              Positioned(
                                bottom: 4,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (hasTasks)
                                      Container(
                                        width: 5,
                                        height: 5,
                                        decoration: const BoxDecoration(
                                          color: Color(0xFF10B981),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    if (hasTasks && hasReminders)
                                      const SizedBox(width: 2),
                                    if (hasReminders)
                                      Container(
                                        width: 5,
                                        height: 5,
                                        decoration: const BoxDecoration(
                                          color: Color(0xFFF2B84B),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          // Legend
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              children: [
                Container(
                  width: 8, height: 8,
                  decoration: const BoxDecoration(color: Color(0xFF10B981), shape: BoxShape.circle),
                ),
                const SizedBox(width: 4),
                const Text('Tasks', style: TextStyle(fontSize: 11, color: Colors.grey)),
                const SizedBox(width: 12),
                Container(
                  width: 8, height: 8,
                  decoration: const BoxDecoration(color: Color(0xFFF2B84B), shape: BoxShape.circle),
                ),
                const SizedBox(width: 4),
                const Text('Reminders', style: TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
          ),

          const Divider(height: 1),

          // Daily agenda list header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Agenda for ${DateFormat('MMMM d, yyyy').format(_selectedDay)}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                Text(
                  '$totalAgendaItems items',
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ],
            ),
          ),

          // Daily agenda logs
          Expanded(
            child: totalAgendaItems == 0
                ? const Center(
                    child: Text('No tasks or reminders scheduled.', style: TextStyle(color: Colors.grey)),
                  )
                : ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      // Tasks section
                      if (dayTasks.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8, top: 4),
                          child: Row(
                            children: [
                              Container(
                                width: 8, height: 8,
                                decoration: const BoxDecoration(color: Color(0xFF10B981), shape: BoxShape.circle),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Tasks (${dayTasks.length})',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF10B981)),
                              ),
                            ],
                          ),
                        ),
                        ...dayTasks.map((task) => Card(
                              child: ListTile(
                                leading: Icon(
                                  task.isCompleted ? Icons.check_circle : Icons.radio_button_unchecked,
                                  color: task.isCompleted ? const Color(0xFF10B981) : const Color(0xFF6366F1),
                                ),
                                title: Text(
                                  task.title,
                                  style: TextStyle(
                                    decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                                    color: task.isCompleted ? Colors.grey : null,
                                  ),
                                ),
                                subtitle: Text(task.category.toUpperCase(), style: const TextStyle(fontSize: 10, letterSpacing: 0.5)),
                                trailing: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: _getPriorityColor(task.priority).withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    task.priority.toUpperCase(),
                                    style: TextStyle(color: _getPriorityColor(task.priority), fontSize: 9, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ),
                            )),
                      ],

                      // Reminders section
                      if (dayReminders.isNotEmpty) ...[
                        Padding(
                          padding: EdgeInsets.only(bottom: 8, top: dayTasks.isNotEmpty ? 16 : 4),
                          child: Row(
                            children: [
                              Container(
                                width: 8, height: 8,
                                decoration: const BoxDecoration(color: Color(0xFFF2B84B), shape: BoxShape.circle),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Reminders (${dayReminders.length})',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFFF2B84B)),
                              ),
                            ],
                          ),
                        ),
                        ...dayReminders.map((reminder) => Card(
                              child: ListTile(
                                leading: const Icon(
                                  Icons.notifications_active_outlined,
                                  color: Color(0xFFF2B84B),
                                ),
                                title: Text(reminder.title),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (reminder.message.isNotEmpty)
                                      Text(reminder.message, style: const TextStyle(fontSize: 12)),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${DateFormat('HH:mm').format(reminder.triggerTime)} • ${reminder.type.toUpperCase()}',
                                      style: const TextStyle(fontSize: 10, letterSpacing: 0.5, color: Colors.grey),
                                    ),
                                  ],
                                ),
                                trailing: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF2B84B).withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    reminder.type.toUpperCase(),
                                    style: const TextStyle(color: Color(0xFFF2B84B), fontSize: 9, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ),
                            )),
                      ],
                      const SizedBox(height: 16),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  int _daysInMonth(DateTime date) {
    var firstDayThisMonth = DateTime(date.year, date.month, 1);
    var firstDayNextMonth = DateTime(date.year, date.month + 1, 1);
    return firstDayNextMonth.difference(firstDayThisMonth).inDays;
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
