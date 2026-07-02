import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/habit_provider.dart';
import '../models/models.dart';

class HabitScreen extends StatefulWidget {
  const HabitScreen({Key? key}) : super(key: key);

  @override
  State<HabitScreen> createState() => _HabitScreenState();
}

class _HabitScreenState extends State<HabitScreen> {
  final _nameController = TextEditingController();
  String _frequency = 'daily';

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _showAddHabitSheet() {
    _nameController.clear();
    _frequency = 'daily';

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
                left: 20, right: 20, top: 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('New Habit', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Habit Name',
                      prefixIcon: Icon(Icons.repeat),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Text('Frequency: ', style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Daily'),
                        selected: _frequency == 'daily',
                        selectedColor: const Color(0xFF6366F1),
                        onSelected: (val) {
                          if (val) setSheetState(() => _frequency = 'daily');
                        },
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Weekly'),
                        selected: _frequency == 'weekly',
                        selectedColor: const Color(0xFF6366F1),
                        onSelected: (val) {
                          if (val) setSheetState(() => _frequency = 'weekly');
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () {
                      if (_nameController.text.trim().isEmpty) return;
                      Provider.of<HabitProvider>(context, listen: false)
                          .addHabit(_nameController.text.trim(), _frequency);
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6366F1),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Create Habit', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final habitProvider = Provider.of<HabitProvider>(context);
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Habit Tracker', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: () => habitProvider.fetchHabits()),
        ],
      ),
      body: habitProvider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : habitProvider.habits.isEmpty
              ? const Center(child: Text('No habits yet. Tap + to start building routines!', style: TextStyle(color: Colors.grey)))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: habitProvider.habits.length,
                  itemBuilder: (context, index) {
                    final habit = habitProvider.habits[index];
                    final completedToday = habit.logs.any((l) => l.date == todayStr);

                    return Card(
                      margin: const EdgeInsets.only(bottom: 16),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Header row
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    habit.name,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                                  onPressed: () => habitProvider.deleteHabit(habit.id),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),

                            // Streak stats row
                            Row(
                              children: [
                                _buildStreakBadge('🔥 Streak', habit.streak, const Color(0xFFEF4444)),
                                const SizedBox(width: 12),
                                _buildStreakBadge('🏆 Best', habit.bestStreak, const Color(0xFFF59E0B)),
                                const SizedBox(width: 12),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    habit.frequency.toUpperCase(),
                                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // Last 7 days grid
                            _buildWeekGrid(habit, habitProvider),
                            const SizedBox(height: 16),

                            // Today's check-in button
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  if (completedToday) {
                                    habitProvider.unlogHabit(habit.id, DateTime.now());
                                  } else {
                                    habitProvider.logHabit(habit.id, DateTime.now());
                                  }
                                },
                                icon: Icon(completedToday ? Icons.check_circle : Icons.radio_button_unchecked),
                                label: Text(completedToday ? 'Completed Today ✓' : 'Mark Complete for Today'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: completedToday
                                      ? const Color(0xFF10B981).withOpacity(0.15)
                                      : const Color(0xFF6366F1),
                                  foregroundColor: completedToday ? const Color(0xFF10B981) : Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  elevation: completedToday ? 0 : 2,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddHabitSheet,
        backgroundColor: const Color(0xFF6366F1),
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildStreakBadge(String label, int count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$label $count',
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color),
      ),
    );
  }

  Widget _buildWeekGrid(Habit habit, HabitProvider provider) {
    final today = DateTime.now();
    final logDates = habit.logs.map((l) => l.date).toSet();

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: List.generate(7, (i) {
        final day = today.subtract(Duration(days: 6 - i));
        final dayStr = DateFormat('yyyy-MM-dd').format(day);
        final isLogged = logDates.contains(dayStr);
        final isToday = i == 6;

        return GestureDetector(
          onTap: () {
            if (isLogged) {
              provider.unlogHabit(habit.id, day);
            } else {
              provider.logHabit(habit.id, day);
            }
          },
          child: Column(
            children: [
              Text(
                DateFormat('E').format(day).substring(0, 2),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                  color: isToday ? const Color(0xFF6366F1) : Colors.grey,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: isLogged
                      ? const Color(0xFF10B981)
                      : Colors.grey.withOpacity(0.1),
                  shape: BoxShape.circle,
                  border: isToday
                      ? Border.all(color: const Color(0xFF6366F1), width: 2)
                      : null,
                ),
                child: isLogged
                    ? const Icon(Icons.check, color: Colors.white, size: 16)
                    : null,
              ),
            ],
          ),
        );
      }),
    );
  }
}
