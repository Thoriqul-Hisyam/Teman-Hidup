import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/reminders_provider.dart';
import '../services/notification_service.dart';

class ReminderScreen extends StatefulWidget {
  const ReminderScreen({super.key});

  @override
  State<ReminderScreen> createState() => _ReminderScreenState();
}

class _ReminderScreenState extends State<ReminderScreen> {
  final _titleController = TextEditingController();
  final _messageController = TextEditingController();
  final _intervalController = TextEditingController(text: '0');
  String _reminderType = 'once';
  DateTime _triggerTime = DateTime.now().add(const Duration(hours: 1));

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    _intervalController.dispose();
    super.dispose();
  }

  Future<void> _testNotification() async {
    try {
      final scheduledTime = DateTime.now().add(const Duration(minutes: 1));
      
      debugPrint("=== NOTIFICATION DEBUG ===");
      debugPrint("Current time: ${DateTime.now()}");
      debugPrint("Scheduled for: $scheduledTime");
      debugPrint("Timezone: ${DateTime.now().timeZoneName} (UTC${DateTime.now().timeZoneOffset})");

      await NotificationService().scheduleNotification(
        id: 99999,
        title: '🔔 Test Scheduled',
        body: 'Notifikasi scheduled berhasil! Dijadwalkan pada ${DateFormat('HH:mm:ss').format(scheduledTime)}',
        scheduledDate: scheduledTime,
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Notification scheduled for ${DateFormat('HH:mm:ss').format(scheduledTime)} (1 min from now). Go to home screen and wait!'),
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      debugPrint("Notification test error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), duration: const Duration(seconds: 5)),
        );
      }
    }
  }

  void _showAddReminderSheet() {
    _titleController.clear();
    _messageController.clear();
    _intervalController.text = '0';
    _reminderType = 'once';
    _triggerTime = DateTime.now().add(const Duration(hours: 1));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Add Reminder', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    TextField(controller: _titleController, decoration: const InputDecoration(labelText: 'Title')),
                    const SizedBox(height: 12),
                    TextField(controller: _messageController, decoration: const InputDecoration(labelText: 'Message')),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: ['once', 'daily', 'weekly', 'monthly', 'yearly'].map((type) {
                        final isSelected = _reminderType == type;
                        return ChoiceChip(
                          label: Text(type.toUpperCase()),
                          selected: isSelected,
                          onSelected: (selected) {
                            if (selected) {
                              setSheetState(() => _reminderType = type);
                            }
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Trigger time'),
                      subtitle: Text(DateFormat('dd MMM yyyy, HH:mm').format(_triggerTime)),
                      trailing: const Icon(Icons.calendar_today_outlined),
                      onTap: () async {
                        final selectedDate = await showDatePicker(
                          context: context,
                          initialDate: _triggerTime,
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(const Duration(days: 3650)),
                        );
                        if (selectedDate == null) return;
                        final selectedTime = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_triggerTime));
                        if (selectedTime == null) return;
                        setSheetState(() {
                          _triggerTime = DateTime(selectedDate.year, selectedDate.month, selectedDate.day, selectedTime.hour, selectedTime.minute);
                        });
                      },
                    ),
                    TextField(
                      controller: _intervalController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Interval days (for recurring reminders)'),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () async {
                        if (_titleController.text.trim().isEmpty) return;
                        final provider = Provider.of<RemindersProvider>(context, listen: false);
                        await provider.addReminder(
                          title: _titleController.text.trim(),
                          message: _messageController.text.trim(),
                          type: _reminderType,
                          triggerTime: _triggerTime,
                          intervalDays: int.tryParse(_intervalController.text) ?? 0,
                        );
                        if (context.mounted) Navigator.pop(context);
                      },
                      child: const Text('Save Reminder'),
                    ),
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
    final reminders = Provider.of<RemindersProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reminders', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_active),
            tooltip: 'Test Notification',
            onPressed: _testNotification,
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: () => reminders.fetchReminders()),
        ],
      ),
      body: reminders.isLoading
          ? const Center(child: CircularProgressIndicator())
          : reminders.reminders.isEmpty
              ? const Center(child: Text('No reminders yet. Add your first one.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: reminders.reminders.length,
                  itemBuilder: (context, index) {
                    final reminder = reminders.reminders[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        title: Text(reminder.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (reminder.message.isNotEmpty) Text(reminder.message),
                            const SizedBox(height: 4),
                            Text('${reminder.type.toUpperCase()} • ${DateFormat('dd MMM yyyy, HH:mm').format(reminder.triggerTime)}'),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Switch(value: reminder.isActive, onChanged: (value) => reminders.toggleReminder(reminder.id, value)),
                            IconButton(icon: const Icon(Icons.delete_outline, color: Colors.redAccent), onPressed: () => reminders.deleteReminder(reminder.id)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddReminderSheet,
        child: const Icon(Icons.add),
      ),
    );
  }
}
