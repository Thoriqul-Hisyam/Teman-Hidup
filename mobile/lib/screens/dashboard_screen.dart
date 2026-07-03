import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../providers/auth_provider.dart';
import '../providers/todo_provider.dart';
import '../providers/budget_provider.dart';
import '../providers/habit_provider.dart';
import '../providers/reminders_provider.dart';
import '../providers/health_provider.dart';
import '../providers/documents_provider.dart';
import '../providers/vehicles_provider.dart';

import '../models/models.dart';

import 'todo_screen.dart';
import 'notes_screen.dart';
import 'budget_screen.dart';
import 'settings_screen.dart';
import 'calendar_screen.dart';
import 'habit_screen.dart';
import 'vault_screen.dart';
import 'health_screen.dart';
import 'ai_assistant_screen.dart';
import 'reminders_screen.dart';
import 'vehicles_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIndex = 0;

  final List<Widget> _tabs = const [
    DashboardHubView(),
    TodoScreen(),
    NotesScreen(),
    BudgetScreen(),
    SettingsScreen(),
  ];

  final List<_NavItem> _navItems = const [
    _NavItem(icon: Icons.home_rounded, label: 'Home'),
    _NavItem(icon: Icons.task_alt_rounded, label: 'Tasks'),
    _NavItem(icon: Icons.note_alt_outlined, label: 'Notes'),
    _NavItem(icon: Icons.account_balance_wallet_rounded, label: 'Budget'),
    _NavItem(icon: Icons.settings_outlined, label: 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF090B12) : AppTheme.lightGray,
      body: Stack(
        children: [
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? [const Color(0xFF090B12), const Color(0xFF121722)]
                      : [AppTheme.lightGray, const Color(0xFFFDFEFF)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),
          IndexedStack(index: _currentIndex, children: _tabs),
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: SafeArea(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                decoration: AppTheme.premiumSurfaceDecoration(
                    context: context, radius: AppTheme.radiusExtra),
                child: Row(
                  children: List.generate(_navItems.length, (index) {
                    final item = _navItems[index];
                    final selected = index == _currentIndex;
                    return Expanded(
                      child: InkWell(
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusMedium),
                        onTap: () => setState(() => _currentIndex = index),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppTheme.primaryBlue.withOpacity(0.12)
                                : Colors.transparent,
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusMedium),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                item.icon,
                                color: selected
                                    ? AppTheme.primaryBlue
                                    : const Color(0xFF8A93A5),
                                size: 20,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.label,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: selected
                                      ? AppTheme.primaryBlue
                                      : const Color(0xFF8A93A5),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;

  const _NavItem({required this.icon, required this.label});
}

class DashboardHubView extends StatefulWidget {
  const DashboardHubView({Key? key}) : super(key: key);

  @override
  State<DashboardHubView> createState() => _DashboardHubViewState();
}

class _DashboardHubViewState extends State<DashboardHubView> {
  int _activeTab = 0; // 0 for Today, 1 for Tomorrow

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  bool _reminderFallsOnDay(Reminder reminder, DateTime day) {
    final trigger = reminder.triggerTime;
    switch (reminder.type) {
      case 'once':
        return _isSameDay(trigger, day);
      case 'daily':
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

  DateTime? _parseDate(dynamic val) {
    if (val == null) return null;
    try {
      return DateTime.parse(val.toString()).toLocal();
    } catch (_) {
      return null;
    }
  }

  bool _isDateInPeriod(DateTime date, DateTime? start, DateTime? end) {
    if (start == null || end == null) return false;
    final d = DateTime(date.year, date.month, date.day);
    final s = DateTime(start.year, start.month, start.day);
    final e = DateTime(end.year, end.month, end.day);
    return (d.isAtSameMomentAs(s) || d.isAfter(s)) && (d.isAtSameMomentAs(e) || d.isBefore(e));
  }

  String _formatRupiah(double amount) {
    if (amount >= 1000000) {
      return "Rp ${(amount / 1000000).toStringAsFixed(1)}jt";
    } else if (amount >= 1000) {
      return "Rp ${(amount / 1000).toStringAsFixed(0)}rb";
    }
    return "Rp ${amount.toStringAsFixed(0)}";
  }

  String _formatDateKey(DateTime d) {
    return "${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";
  }

  Widget _buildToggleButton(int tabIndex, String label) {
    final active = _activeTab == tabIndex;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: () {
        setState(() {
          _activeTab = tabIndex;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: active 
              ? (isDark ? Colors.white.withOpacity(0.15) : Colors.white) 
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: active && !isDark
              ? [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  )
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: active 
                ? (isDark ? Colors.white : AppTheme.primaryBlue) 
                : (isDark ? Colors.white60 : const Color(0xFF6B7280)),
          ),
        ),
      ),
    );
  }

  Widget _buildAgendaSummaryCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required Color backgroundColor,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.white.withOpacity(0.75),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? Colors.white.withOpacity(0.08) : Colors.white.withOpacity(0.5),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white.withOpacity(0.9) : AppTheme.primaryBlack.withOpacity(0.85),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: backgroundColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 16),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Expanded(
            child: Text(
              subtitle,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white.withOpacity(0.75) : const Color(0xFF6B7280),
                height: 1.35,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final auth = Provider.of<AuthProvider>(context);
    final todo = Provider.of<TodoProvider>(context);
    final budget = Provider.of<BudgetProvider>(context);
    final habit = Provider.of<HabitProvider>(context);
    final reminders = Provider.of<RemindersProvider>(context);
    final health = Provider.of<HealthProvider>(context);
    final documents = Provider.of<DocumentsProvider>(context);
    final vehicles = Provider.of<VehiclesProvider>(context);

    // Compute values for Today or Tomorrow
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final activeDate = _activeTab == 0 ? today : tomorrow;

    // 1. Tasks
    final dayTasks = todo.tasks.where((t) {
      if (t.dueDate == null) return false;
      return _isSameDay(t.dueDate!, activeDate);
    }).toList();
    final completedTasksCount = dayTasks.where((t) => t.isCompleted).length;
    final totalTasksCount = dayTasks.length;

    // 2. Habits
    final dateKey = _formatDateKey(activeDate);
    final habitsChecked = habit.habits.where((h) => h.logs.any((l) => l.date == dateKey)).length;
    final totalHabitsCount = habit.habits.length;

    // 3. Reminders
    final activeReminders = reminders.reminders.where((r) => _reminderFallsOnDay(r, activeDate)).toList();

    // 4. Health
    final hasHealthHistory = health.prediction['has_history'] == true;
    final nextPeriodStart = _parseDate(health.prediction['next_period_start']);
    final nextPeriodEnd = _parseDate(health.prediction['next_period_end']);
    final ovulationDate = _parseDate(health.prediction['ovulation_date']);
    final fertileStart = _parseDate(health.prediction['fertile_window']?['start']);
    final fertileEnd = _parseDate(health.prediction['fertile_window']?['end']);

    String healthStatus = "Normal Phase";
    if (hasHealthHistory) {
      if (_isDateInPeriod(activeDate, nextPeriodStart, nextPeriodEnd)) {
        healthStatus = "Predicted Period Cycle";
      } else if (ovulationDate != null && _isSameDay(activeDate, ovulationDate)) {
        healthStatus = "Ovulation Day!";
      } else if (_isDateInPeriod(activeDate, fertileStart, fertileEnd)) {
        healthStatus = "Fertile Window Phase";
      } else if (nextPeriodStart != null) {
        final diffDays = nextPeriodStart.difference(activeDate).inDays;
        if (diffDays == 0) {
          healthStatus = "Period starts today";
        } else if (diffDays == 1) {
          healthStatus = "Period starts tomorrow";
        } else if (diffDays > 1) {
          healthStatus = "Period starts in $diffDays days";
        }
      }
    } else {
      healthStatus = "Cycle history not set";
    }

    // 5. Finance
    final spentAmount = budget.transactions
        .where((t) => t.type == 'expense' && _isSameDay(t.date, activeDate))
        .fold(0.0, (sum, t) => sum + t.amount);
    final incomeAmount = budget.transactions
        .where((t) => t.type == 'income' && _isSameDay(t.date, activeDate))
        .fold(0.0, (sum, t) => sum + t.amount);

    return SafeArea(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 112),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Good morning',
                        style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(fontSize: 13),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        auth.currentUser?.name ?? 'Founder',
                        style: Theme.of(context)
                          .textTheme
                          .headlineMedium
                          ?.copyWith(fontSize: 24),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: AppTheme.premiumSurfaceDecoration(
                    context: context, radius: 18),
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    icon: const Icon(Icons.support_agent_rounded,
                      color: AppTheme.primaryBlue),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AiAssistantScreen()),
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: AppTheme.premiumSurfaceDecoration(
                context: context, radius: 28, highlighted: true),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Agenda Hub',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white : AppTheme.primaryBlack,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            _buildToggleButton(0, 'Today'),
                            _buildToggleButton(1, 'Tomorrow'),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.45,
                    children: [
                      _buildAgendaSummaryCard(
                        context,
                        title: 'Tasks & Habits',
                        subtitle: 'Tasks: $completedTasksCount/$totalTasksCount\nHabits: $habitsChecked/$totalHabitsCount',
                        icon: Icons.check_circle_outline_rounded,
                        iconColor: AppTheme.primaryBlue,
                        backgroundColor: AppTheme.primaryBlue.withOpacity(0.08),
                      ),
                      _buildAgendaSummaryCard(
                        context,
                        title: 'Reminders',
                        subtitle: activeReminders.isEmpty
                          ? 'No reminders'
                          : (activeReminders.length == 1
                            ? activeReminders[0].title
                            : '${activeReminders[0].title} (+${activeReminders.length - 1})'),
                        icon: Icons.notifications_active_outlined,
                        iconColor: const Color(0xFFF2B84B),
                        backgroundColor: const Color(0xFFF2B84B).withOpacity(0.08),
                      ),
                      _buildAgendaSummaryCard(
                        context,
                        title: 'Wellness',
                        subtitle: healthStatus,
                        icon: Icons.favorite_border_rounded,
                        iconColor: const Color(0xFFF26C9A),
                        backgroundColor: const Color(0xFFF26C9A).withOpacity(0.08),
                      ),
                      _buildAgendaSummaryCard(
                        context,
                        title: 'Financials',
                        subtitle: (spentAmount == 0 && incomeAmount == 0)
                          ? 'No transactions'
                          : 'Spent: ${_formatRupiah(spentAmount)}\nIn: ${_formatRupiah(incomeAmount)}',
                        icon: Icons.account_balance_wallet_outlined,
                        iconColor: AppTheme.successGreen,
                        backgroundColor: AppTheme.successGreen.withOpacity(0.08),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("How's it going?",
                    style: Theme.of(context).textTheme.titleLarge),
                TextButton(
                    onPressed: () {},
                    child: const Text('Explore',
                        style: TextStyle(color: AppTheme.primaryBlue))),
              ],
            ),
            const SizedBox(height: 12),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.5,
              children: [
                _buildLaunchpadCard(
                  context,
                  title: 'Calendar',
                  subtitle: 'Plan your day',
                  icon: Icons.calendar_month_outlined,
                  color: AppTheme.primaryBlue,
                  destination: const CalendarScreen(),
                ),
                _buildLaunchpadCard(
                  context,
                  title: 'Habits',
                  subtitle: '${habit.habits.length} habits logged',
                  icon: Icons.repeat_rounded,
                  color: AppTheme.successGreen,
                  destination: const HabitScreen(),
                ),
                _buildLaunchpadCard(
                  context,
                  title: 'Reminders',
                  subtitle:
                      '${reminders.activeReminders.length} active reminders',
                  icon: Icons.notifications_active_outlined,
                  color: const Color(0xFFF2B84B),
                  destination: const ReminderScreen(),
                ),
                _buildLaunchpadCard(
                  context,
                  title: 'Vault',
                  subtitle: '${documents.documents.length} documents stored',
                  icon: Icons.folder_shared_outlined,
                  color: const Color(0xFFF2B84B),
                  destination: const VaultScreen(),
                ),
                _buildLaunchpadCard(
                  context,
                  title: 'Women\'s Health',
                  subtitle: health.prediction['has_history'] == true
                      ? '${health.records.length} logs • Active cycle'
                      : 'Tap to set up cycle',
                  icon: Icons.favorite_border_rounded,
                  color: const Color(0xFFF26C9A),
                  destination: const HealthScreen(),
                ),
                _buildLaunchpadCard(
                  context,
                  title: 'Vehicles',
                  subtitle: vehicles.vehicles.isEmpty
                      ? 'Register vehicle'
                      : '${vehicles.vehicles.length} vehicle(s) registered',
                  icon: Icons.directions_car_filled_outlined,
                  color: const Color(0xFF3F51B5),
                  destination: const VehiclesScreen(),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text('Quick metrics',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: AppTheme.premiumSurfaceDecoration(
                        context: context, radius: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.check_circle_outline,
                            color: AppTheme.primaryBlue),
                        const SizedBox(height: 12),
                        Text('${todo.activeTasks.length}',
                            style: const TextStyle(
                                fontSize: 24, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text('Active tasks',
                            style: Theme.of(context).textTheme.bodyMedium),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: AppTheme.premiumSurfaceDecoration(
                        context: context, radius: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.account_balance_wallet_outlined,
                            color: AppTheme.successGreen),
                        const SizedBox(height: 12),
                        Text(
                          budget.netBalance >= 1000000
                              ? '${(budget.netBalance / 1000000).toStringAsFixed(1)}M'
                              : budget.netBalance.toStringAsFixed(0),
                          style: const TextStyle(
                              fontSize: 24, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text('Net balance',
                            style: Theme.of(context).textTheme.bodyMedium),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLaunchpadCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required Widget destination,
  }) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => destination),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration:
            AppTheme.premiumSurfaceDecoration(context: context, radius: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(fontSize: 11),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
