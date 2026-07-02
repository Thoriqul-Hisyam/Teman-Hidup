import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import '../providers/health_provider.dart';
import '../models/models.dart';
import '../core/theme.dart';

class HealthScreen extends StatefulWidget {
  const HealthScreen({super.key});

  @override
  State<HealthScreen> createState() => _HealthScreenState();
}

class _HealthScreenState extends State<HealthScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();

  // Logging Form State
  String _mood = 'Calm';
  int _waterIntake = 0;
  List<String> _symptoms = [];
  bool _isPeriodStart = false;
  bool _isPeriodEnd = false;

  final List<String> _allSymptoms = [
    'Cramps', 'Bloating', 'Headache', 'Fatigue',
    'Back Pain', 'Mood Swings', 'Acne', 'Cravings',
  ];

  final List<String> _moodOptions = [
    'Happy', 'Calm', 'Tired', 'Stressed', 'Sad', 'Energetic', 'Anxious',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<HealthProvider>().fetchHealthData().then((_) {
        if (!mounted) return;
        _loadLogForDay(_selectedDay);
      });
    });
  }

  void _loadLogForDay(DateTime day) {
    final health = context.read<HealthProvider>();
    final record = _getLogForDay(day, health.records);

    setState(() {
      if (record != null) {
        _mood = record.mood.isNotEmpty ? record.mood : 'Calm';
        _waterIntake = record.waterIntake;
        _symptoms = record.symptoms.isNotEmpty
            ? record.symptoms.split(', ').where((s) => s.trim().isNotEmpty).toList()
            : [];
        _isPeriodStart = record.startDate != null && _isSameDay(record.startDate, day);
        _isPeriodEnd = record.endDate != null && _isSameDay(record.endDate, day);
      } else {
        _mood = 'Calm';
        _waterIntake = 0;
        _symptoms = [];
        _isPeriodStart = false;
        _isPeriodEnd = false;
      }
    });
  }

  HealthRecord? _getLogForDay(DateTime day, List<HealthRecord> records) {
    for (var r in records) {
      if (r.date.year == day.year && r.date.month == day.month && r.date.day == day.day) {
        return r;
      }
    }
    return null;
  }

  bool _isSameDay(DateTime? a, DateTime? b) {
    if (a == null || b == null) return false;
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  bool _isDateInRange(DateTime date, DateTime start, DateTime end) {
    final d = DateTime(date.year, date.month, date.day);
    final s = DateTime(start.year, start.month, start.day);
    final e = DateTime(end.year, end.month, end.day);
    return d.isAtSameMomentAs(s) || d.isAtSameMomentAs(e) || (d.isAfter(s) && d.isBefore(e));
  }

  bool _isPredictedPeriodDay(DateTime day, Map<String, dynamic> prediction) {
    final startStr = prediction['next_period_start'];
    final endStr = prediction['next_period_end'];
    if (startStr == null || endStr == null) return false;
    final start = DateTime.tryParse(startStr.toString());
    final end = DateTime.tryParse(endStr.toString());
    if (start == null || end == null) return false;
    return _isDateInRange(day, start, end);
  }

  bool _isActualPeriodDay(DateTime day, List<HealthRecord> records) {
    for (var r in records) {
      if (r.startDate != null) {
        final start = r.startDate!;
        DateTime end = r.endDate ?? start.add(Duration(days: r.periodLength - 1));
        if (_isDateInRange(day, start, end)) {
          return true;
        }
      }
    }
    return false;
  }

  bool _isFertileDay(DateTime day, Map<String, dynamic> prediction) {
    final fertileWindow = prediction['fertile_window'];
    if (fertileWindow is! Map) return false;
    final startStr = fertileWindow['start'];
    final endStr = fertileWindow['end'];
    if (startStr == null || endStr == null) return false;
    final start = DateTime.tryParse(startStr.toString());
    final end = DateTime.tryParse(endStr.toString());
    if (start == null || end == null) return false;
    return _isDateInRange(day, start, end);
  }

  bool _isOvulationDay(DateTime day, Map<String, dynamic> prediction) {
    final ovulationStr = prediction['ovulation_date'];
    if (ovulationStr == null) return false;
    final ovulation = DateTime.tryParse(ovulationStr.toString());
    if (ovulation == null) return false;
    return _isSameDay(day, ovulation);
  }

  DateTime _parsePredictionDate(dynamic value, {required DateTime fallback}) {
    if (value is DateTime) {
      return value;
    }
    if (value is String && value.trim().isNotEmpty) {
      try {
        return DateTime.parse(value);
      } catch (_) {}
    }
    return fallback;
  }

  @override
  Widget build(BuildContext context) {
    final health = Provider.of<HealthProvider>(context);
    final prediction = health.prediction;
    final Map<String, dynamic> fertileWindow = prediction['fertile_window'] is Map
        ? Map<String, dynamic>.from(prediction['fertile_window'] as Map)
        : <String, dynamic>{};

    final lastPeriodStart = _parsePredictionDate(
      prediction['last_period_start'],
      fallback: DateTime.now().subtract(const Duration(days: 14)),
    );
    final cycleLength = prediction['avg_cycle_length'] is int
        ? prediction['avg_cycle_length'] as int
        : 28;
    final periodLength = prediction['avg_period_length'] is int
        ? prediction['avg_period_length'] as int
        : 5;

    final nextPeriodStart = _parsePredictionDate(
      prediction['next_period_start'],
      fallback: lastPeriodStart.add(Duration(days: cycleLength)),
    );
    final ovulationDate = _parsePredictionDate(
      prediction['ovulation_date'],
      fallback: nextPeriodStart.subtract(const Duration(days: 14)),
    );
    final fertileStart = _parsePredictionDate(
      fertileWindow['start'],
      fallback: ovulationDate.subtract(const Duration(days: 5)),
    );
    final fertileEnd = _parsePredictionDate(
      fertileWindow['end'],
      fallback: ovulationDate.add(const Duration(days: 1)),
    );

    final daysUntilPeriod = nextPeriodStart.difference(DateTime.now()).inDays;
    final hasHistory = prediction['has_history'] == true;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Women's Health", style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Cycle Settings',
            onPressed: () => _showCycleSettingsBottomSheet(
              context,
              health,
              lastPeriodStart,
              cycleLength,
              periodLength,
            ),
          )
        ],
      ),
      body: health.isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Cycle Status Banner
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFEC4899), Color(0xFFF472B6)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFEC4899).withOpacity(0.3),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              hasHistory ? 'Cycle Tracker' : 'Set Up Your Cycle',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.white24,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                daysUntilPeriod > 0
                                    ? '$daysUntilPeriod days left'
                                    : daysUntilPeriod == 0
                                        ? 'Period due today'
                                        : 'Period overdue',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Center(
                          child: SizedBox(
                            width: 120,
                            height: 120,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                SizedBox(
                                  width: 120,
                                  height: 120,
                                  child: CircularProgressIndicator(
                                    value: hasHistory
                                        ? (1.0 - (daysUntilPeriod.clamp(0, cycleLength) / cycleLength))
                                        : 0.0,
                                    strokeWidth: 8,
                                    backgroundColor: Colors.white24,
                                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                                  ),
                                ),
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      hasHistory
                                          ? 'Day ${cycleLength - daysUntilPeriod.clamp(0, cycleLength)}'
                                          : 'Day --',
                                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 22),
                                    ),
                                    Text(
                                      'of $cycleLength',
                                      style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 13),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Last: ${DateFormat('dd MMM yyyy').format(lastPeriodStart)}',
                              style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 13),
                            ),
                            if (!hasHistory)
                              Text(
                                'Tap ⚙️ to configure cycle parameters',
                                style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 12, fontStyle: FontStyle.italic),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Calendar Card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TableCalendar(
                            firstDay: DateTime.now().subtract(const Duration(days: 365)),
                            lastDay: DateTime.now().add(const Duration(days: 365)),
                            focusedDay: _focusedDay,
                            selectedDayPredicate: (day) => _isSameDay(_selectedDay, day),
                            calendarFormat: CalendarFormat.month,
                            headerStyle: const HeaderStyle(
                              formatButtonVisible: false,
                              titleCentered: true,
                              titleTextStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            onDaySelected: (selectedDay, focusedDay) {
                              setState(() {
                                _selectedDay = selectedDay;
                                _focusedDay = focusedDay;
                              });
                              _loadLogForDay(selectedDay);
                            },
                            calendarBuilders: CalendarBuilders(
                              todayBuilder: (context, day, focusedDay) {
                                return _buildCalendarDay(day, prediction, health.records, isToday: true);
                              },
                              selectedBuilder: (context, day, focusedDay) {
                                return _buildCalendarDay(day, prediction, health.records, isSelected: true);
                              },
                              defaultBuilder: (context, day, focusedDay) {
                                return _buildCalendarDay(day, prediction, health.records);
                              },
                              outsideBuilder: (context, day, focusedDay) {
                                return _buildCalendarDay(day, prediction, health.records, isOutside: true);
                              },
                            ),
                          ),
                          const SizedBox(height: 12),
                          // Calendar Legend
                          const Divider(height: 1),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 16,
                            runSpacing: 8,
                            children: [
                              _buildLegendItem(const Color(0xFFFCE7F3), const Color(0xFFEC4899), 'Predicted Period'),
                              _buildLegendItem(const Color(0xFFFFE4E6), const Color(0xFFF43F5E), 'Logged Period', isBordered: true),
                              _buildLegendItem(const Color(0xFFE0E7FF), const Color(0xFF4F8CFF), 'Fertile Window'),
                              _buildLegendItem(const Color(0xFFF3E8FF), const Color(0xFF8B5CF6), 'Ovulation Day'),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Prediction Details
                  const Text('Cycle Insights', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildPredictionCard(
                          'Next Period',
                          DateFormat('dd MMM yyyy').format(nextPeriodStart),
                          Icons.water_drop,
                          const Color(0xFFEC4899),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildPredictionCard(
                          'Ovulation Date',
                          DateFormat('dd MMM yyyy').format(ovulationDate),
                          Icons.egg_outlined,
                          const Color(0xFF8B5CF6),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE0F2FE),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.favorite, color: Color(0xFF0284C7), size: 22),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Fertile Window Range', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                const SizedBox(height: 2),
                                Text(
                                  '${DateFormat('dd MMM').format(fertileStart)} - ${DateFormat('dd MMM').format(fertileEnd)}',
                                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Log for Selected Day Form
                  Text(
                    'Wellness Log: ${DateFormat('dd MMMM yyyy').format(_selectedDay)}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),

                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Period Markers Checkboxes
                          Row(
                            children: [
                              Expanded(
                                child: CheckboxListTile(
                                  title: const Text('Period Started', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                                  value: _isPeriodStart,
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  onChanged: (val) {
                                    setState(() {
                                      _isPeriodStart = val ?? false;
                                      if (_isPeriodStart) _isPeriodEnd = false; // mutually exclusive
                                    });
                                  },
                                ),
                              ),
                              Expanded(
                                child: CheckboxListTile(
                                  title: const Text('Period Ended', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                                  value: _isPeriodEnd,
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  onChanged: (val) {
                                    setState(() {
                                      _isPeriodEnd = val ?? false;
                                      if (_isPeriodEnd) _isPeriodStart = false; // mutually exclusive
                                    });
                                  },
                                ),
                              ),
                            ],
                          ),
                          const Divider(),
                          const SizedBox(height: 8),

                          // Mood selection
                          const Text('Mood', style: TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _moodOptions.map((mood) {
                              final isSelected = _mood == mood;
                              return ChoiceChip(
                                label: Text(mood),
                                selected: isSelected,
                                selectedColor: const Color(0xFFEC4899).withOpacity(0.2),
                                onSelected: (val) {
                                  if (val) setState(() => _mood = mood);
                                },
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 16),

                          // Symptoms Selection
                          const Text('Symptoms', style: TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _allSymptoms.map((symptom) {
                              final isSelected = _symptoms.contains(symptom);
                              return FilterChip(
                                label: Text(symptom),
                                selected: isSelected,
                                selectedColor: const Color(0xFFF472B6).withOpacity(0.2),
                                onSelected: (val) {
                                  setState(() {
                                    if (val) {
                                      _symptoms.add(symptom);
                                    } else {
                                      _symptoms.remove(symptom);
                                    }
                                  });
                                },
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 16),

                          // Water Intake
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Water Intake', style: TextStyle(fontWeight: FontWeight.bold)),
                              Text('$_waterIntake / 2000 ml', style: const TextStyle(color: Colors.grey, fontSize: 13)),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: (_waterIntake / 2000).clamp(0.0, 1.0),
                              minHeight: 10,
                              backgroundColor: Colors.grey.withOpacity(0.12),
                              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF06B6D4)),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              IconButton(
                                onPressed: () => setState(() => _waterIntake = (_waterIntake - 250).clamp(0, 5000)),
                                icon: const Icon(Icons.remove_circle_outline),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton.icon(
                                onPressed: () => setState(() => _waterIntake = (_waterIntake + 250).clamp(0, 5000)),
                                icon: const Icon(Icons.water_drop_outlined),
                                label: const Text('+250ml'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF06B6D4),
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(120, 40),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                onPressed: () => setState(() => _waterIntake = 0),
                                icon: const Icon(Icons.restart_alt, color: Colors.grey),
                              ),
                            ],
                          ),

                          const SizedBox(height: 20),
                          // Save Action Button
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () async {
                                    final saved = await health.saveDailyLog(
                                      date: _selectedDay,
                                      startDate: _isPeriodStart ? _selectedDay : (_getLogForDay(_selectedDay, health.records)?.startDate),
                                      endDate: _isPeriodEnd ? _selectedDay : (_getLogForDay(_selectedDay, health.records)?.endDate),
                                      cycleLength: cycleLength,
                                      periodLength: periodLength,
                                      symptoms: _symptoms.join(', '),
                                      mood: _mood,
                                      waterIntake: _waterIntake,
                                    );
                                    if (saved && mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('Wellness log saved successfully')),
                                      );
                                      _loadLogForDay(_selectedDay);
                                    }
                                  },
                                  icon: const Icon(Icons.check_circle_outline),
                                  label: const Text('Save wellness log'),
                                  style: ElevatedButton.styleFrom(
                                    minimumSize: const Size.fromHeight(48),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                ),
                              ),
                              // Delete Button if log exists
                              if (_getLogForDay(_selectedDay, health.records) != null) ...[
                                const SizedBox(width: 12),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                                  onPressed: () async {
                                    final record = _getLogForDay(_selectedDay, health.records);
                                    if (record != null) {
                                      final success = await health.deleteHealthRecord(record.id);
                                      if (success && mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('Wellness log deleted')),
                                        );
                                        _loadLogForDay(_selectedDay);
                                      }
                                    }
                                  },
                                ),
                              ]
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // History Log Section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Logged History', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      Text('${health.records.length} items', style: const TextStyle(color: Colors.grey, fontSize: 13)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (health.records.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(Icons.history_toggle_off, size: 48, color: Colors.grey.withOpacity(0.5)),
                              const SizedBox(height: 12),
                              const Text('No logged logs yet', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                              const SizedBox(height: 4),
                              const Text(
                                'Select a day on the calendar above and add your symptoms, mood, and water intake to start tracking.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.grey, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: health.records.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final r = health.records[index];
                        final symptomList = r.symptoms.isNotEmpty
                            ? r.symptoms.split(', ').where((s) => s.isNotEmpty).toList()
                            : [];

                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      DateFormat('EEEE, dd MMM yyyy').format(r.date),
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                    ),
                                    Row(
                                      children: [
                                        if (r.startDate != null)
                                          Container(
                                            margin: const EdgeInsets.only(right: 6),
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFFCE7F3),
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: const Text('Start Period', style: TextStyle(color: Color(0xFFEC4899), fontSize: 11, fontWeight: FontWeight.bold)),
                                          ),
                                        if (r.endDate != null)
                                          Container(
                                            margin: const EdgeInsets.only(right: 6),
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF3E8FF),
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: const Text('End Period', style: TextStyle(color: Color(0xFF8B5CF6), fontSize: 11, fontWeight: FontWeight.bold)),
                                          ),
                                        IconButton(
                                          icon: const Icon(Icons.delete_outline, color: Colors.grey, size: 20),
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(),
                                          onPressed: () async {
                                            final success = await health.deleteHealthRecord(r.id);
                                            if (success && mounted) {
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                const SnackBar(content: Text('Wellness log deleted')),
                                              );
                                              _loadLogForDay(_selectedDay);
                                            }
                                          },
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    if (r.mood.isNotEmpty) ...[
                                      const Icon(Icons.mood, size: 16, color: Color(0xFFEC4899)),
                                      const SizedBox(width: 4),
                                      Text(r.mood, style: const TextStyle(fontSize: 13)),
                                      const SizedBox(width: 16),
                                    ],
                                    const Icon(Icons.water_drop, size: 16, color: Color(0xFF06B6D4)),
                                    const SizedBox(width: 4),
                                    Text('${r.waterIntake} ml', style: const TextStyle(fontSize: 13)),
                                  ],
                                ),
                                if (symptomList.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: symptomList.map((symptom) {
                                      return Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: Colors.grey.withOpacity(0.08),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(symptom.toString(), style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                      );
                                    }).toList(),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }

  Widget _buildLegendItem(Color bgColor, Color textColor, String label, {bool isBordered = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: bgColor,
            shape: BoxShape.circle,
            border: isBordered ? Border.all(color: textColor, width: 1.5) : null,
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }

  Widget _buildCalendarDay(
    DateTime day,
    Map<String, dynamic> prediction,
    List<HealthRecord> records, {
    bool isToday = false,
    bool isSelected = false,
    bool isOutside = false,
  }) {
    final bool predictedPeriod = _isPredictedPeriodDay(day, prediction);
    final bool actualPeriod = _isActualPeriodDay(day, records);
    final bool fertile = _isFertileDay(day, prediction);
    final bool ovulation = _isOvulationDay(day, prediction);
    final HealthRecord? record = _getLogForDay(day, records);

    Color? bgColor;
    Border? border;
    BoxShape shape = BoxShape.circle;
    double size = 36.0;

    if (actualPeriod) {
      bgColor = const Color(0xFFFFE4E6);
      border = Border.all(color: const Color(0xFFF43F5E), width: 1.5);
    } else if (predictedPeriod) {
      bgColor = const Color(0xFFFCE7F3);
    } else if (fertile) {
      bgColor = const Color(0xFFE0E7FF);
    } else if (ovulation) {
      bgColor = const Color(0xFFF3E8FF);
      border = Border.all(color: const Color(0xFF8B5CF6), width: 1.2);
    }

    if (isSelected) {
      border = Border.all(color: AppTheme.primaryBlue, width: 2.0);
    } else if (isToday) {
      border = Border.all(color: AppTheme.primaryBlue.withOpacity(0.5), width: 1.5);
    }

    final textColor = isOutside
        ? Colors.grey.withOpacity(0.4)
        : actualPeriod
            ? const Color(0xFFE11D48)
            : predictedPeriod
                ? const Color(0xFFDB2777)
                : fertile
                    ? const Color(0xFF3F51B5)
                    : ovulation
                        ? const Color(0xFF7C3AED)
                        : Colors.black;

    return Center(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: bgColor,
          border: border,
          shape: shape,
        ),
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${day.day}',
              style: TextStyle(
                color: textColor,
                fontSize: 13,
                fontWeight: (isToday || isSelected || actualPeriod || predictedPeriod)
                    ? FontWeight.bold
                    : FontWeight.normal,
              ),
            ),
            if (record != null && !actualPeriod)
              Container(
                margin: const EdgeInsets.only(top: 2),
                width: 4,
                height: 4,
                decoration: const BoxDecoration(
                  color: Color(0xFF06B6D4),
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPredictionCard(String label, String date, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 12),
            Text(date, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: color)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  void _showCycleSettingsBottomSheet(
    BuildContext context,
    HealthProvider provider,
    DateTime currentLastPeriod,
    int currentCycleLength,
    int currentPeriodLength,
  ) {
    DateTime selectedDate = currentLastPeriod;
    double selectedCycle = currentCycleLength.toDouble();
    double selectedPeriod = currentPeriodLength.toDouble();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Configure Cycle Settings',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      )
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text('Last Period Start Date', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: selectedDate,
                        firstDate: DateTime.now().subtract(const Duration(days: 180)),
                        lastDate: DateTime.now(),
                      );
                      if (picked != null) {
                        setModalState(() => selectedDate = picked);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.withOpacity(0.3)),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(DateFormat('dd MMMM yyyy').format(selectedDate)),
                          const Icon(Icons.calendar_today_outlined, size: 18),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Average Cycle Length', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      Text('${selectedCycle.toInt()} days', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFEC4899))),
                    ],
                  ),
                  Slider(
                    value: selectedCycle,
                    min: 21,
                    max: 45,
                    divisions: 24,
                    label: '${selectedCycle.toInt()} days',
                    activeColor: const Color(0xFFEC4899),
                    onChanged: (val) {
                      setModalState(() => selectedCycle = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Average Period Length', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      Text('${selectedPeriod.toInt()} days', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFEC4899))),
                    ],
                  ),
                  Slider(
                    value: selectedPeriod,
                    min: 3,
                    max: 14,
                    divisions: 11,
                    label: '${selectedPeriod.toInt()} days',
                    activeColor: const Color(0xFFEC4899),
                    onChanged: (val) {
                      setModalState(() => selectedPeriod = val);
                    },
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(context);
                      final saved = await provider.saveDailyLog(
                        date: DateTime.now(),
                        startDate: selectedDate,
                        cycleLength: selectedCycle.toInt(),
                        periodLength: selectedPeriod.toInt(),
                        symptoms: '',
                        mood: '',
                        waterIntake: 0,
                      );
                      if (saved && mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Cycle parameters successfully updated')),
                        );
                        _loadLogForDay(_selectedDay);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFEC4899),
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(48),
                    ),
                    child: const Text('Save Parameters'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
