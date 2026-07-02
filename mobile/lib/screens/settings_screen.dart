import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import 'calendar_screen.dart';
import 'habit_screen.dart';
import 'vault_screen.dart';
import 'health_screen.dart';
import 'ai_assistant_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          // Profile segment
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: const Color(0xFF6366F1).withOpacity(0.12),
                  child: const Icon(Icons.person, size: 36, color: Color(0xFF6366F1)),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      auth.currentUser?.name ?? 'Startup Founder',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      auth.currentUser?.email ?? 'founder@lifeos.com',
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(),

          // Secondary Modules Navigation Section
          _buildSectionHeader('Life Modules Shortcuts'),
          _buildNavigationTile(
            context,
            icon: Icons.calendar_month,
            color: Colors.blueAccent,
            title: 'Calendar Schedule',
            subtitle: 'Manage events, tasks, & reminders',
            destination: const CalendarScreen(),
          ),
          _buildNavigationTile(
            context,
            icon: Icons.repeat_one,
            color: Color(0xFF10B981),
            title: 'Habit Tracker',
            subtitle: 'Check-in streaks & routines',
            destination: const HabitScreen(),
          ),
          _buildNavigationTile(
            context,
            icon: Icons.folder_shared,
            color: Colors.amber,
            title: 'Secure Document Vault',
            subtitle: 'Simulate KTP, SIM, STNK scans storage',
            destination: const VaultScreen(),
          ),
          _buildNavigationTile(
            context,
            icon: Icons.health_and_safety_outlined,
            color: Colors.pinkAccent,
            title: 'Women\'s Health Cycle',
            subtitle: 'Log symptoms, forecast ovulation periods',
            destination: const HealthScreen(),
          ),
          _buildNavigationTile(
            context,
            icon: Icons.support_agent,
            color: const Color(0xFF6366F1),
            title: 'AI Productivity Assistant',
            subtitle: 'Chat natural language shortcuts parser',
            destination: const AiAssistantScreen(),
          ),

          const Divider(),

          // System Settings Section
          _buildSectionHeader('Preferences'),
          SwitchListTile(
            title: const Text('Theme preference'),
            subtitle: const Text('Sleek dark glassmorphism'),
            value: true,
            activeColor: const Color(0xFF6366F1),
            onChanged: (val) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Theme automatically locked to dark mode for rich aesthetics!')),
              );
            },
            secondary: const Icon(Icons.dark_mode_outlined),
          ),

          _buildSectionHeader('Data Management'),
          ListTile(
            leading: const Icon(Icons.backup_outlined, color: Colors.blue),
            title: const Text('Export JSON Backup'),
            subtitle: const Text('Download all local app databases'),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Backup JSON exported successfully to local storage!'),
                  backgroundColor: Color(0xFF10B981),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.restore_outlined, color: Colors.amber),
            title: const Text('Import JSON Backup'),
            subtitle: const Text('Upload and merge JSON state logs'),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('App databases successfully synced from backup file!'),
                  backgroundColor: Color(0xFF10B981),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_forever_outlined, color: Colors.red),
            title: const Text('Reset All Local Data'),
            subtitle: const Text('Clear cache databases and reset configurations'),
            onTap: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Reset Databases?'),
                  content: const Text('This will delete all tasks, notes, budget transactions, and log files. This cannot be undone.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCEL')),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Databases reset successfully!'), backgroundColor: Colors.redAccent),
                        );
                      },
                      child: const Text('RESET', style: TextStyle(color: Colors.red)),
                    ),
                  ],
                ),
              );
            },
          ),

          const Divider(),
          // Logout list item
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.redAccent),
            title: const Text('Sign Out', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
            onTap: () => auth.logout(),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 16.0, top: 16, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          color: Color(0xFF6366F1),
          fontWeight: FontWeight.bold,
          fontSize: 12,
          letterSpacing: 1.0,
        ),
      ),
    );
  }

  Widget _buildNavigationTile(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required Widget destination,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: color),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      trailing: const Icon(Icons.chevron_right, size: 20),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => destination),
        );
      },
    );
  }
}
