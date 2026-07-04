import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/theme.dart';
import 'providers/auth_provider.dart';
import 'providers/todo_provider.dart';
import 'providers/budget_provider.dart';
import 'providers/habit_provider.dart';
import 'providers/notes_provider.dart';
import 'providers/reminders_provider.dart';
import 'providers/vehicles_provider.dart';
import 'providers/health_provider.dart';
import 'providers/documents_provider.dart';
import 'providers/theme_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/login_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/onboarding_screen.dart';
import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService().init();
  runApp(buildApp());
}

Widget buildApp() {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => AuthProvider()),
      ChangeNotifierProvider(create: (_) => TodoProvider()..fetchTasks()),
      ChangeNotifierProvider(create: (_) => BudgetProvider()..fetchTransactions()),
      ChangeNotifierProvider(create: (_) => HabitProvider()..fetchHabits()),
      ChangeNotifierProvider(create: (_) => NotesProvider()..fetchNotes()),
      ChangeNotifierProvider(create: (_) => RemindersProvider()..fetchReminders()),
      ChangeNotifierProvider(create: (_) => VehiclesProvider()..fetchVehicles()),
      ChangeNotifierProvider(create: (_) => HealthProvider()..fetchHealthData()),
      ChangeNotifierProvider(create: (_) => DocumentsProvider()..fetchDocuments()),
      ChangeNotifierProvider(create: (_) => ThemeProvider()),
    ],
    child: const TemanHidupApp(),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return buildApp();
  }
}

class TemanHidupApp extends StatelessWidget {
  const TemanHidupApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    return MaterialApp(
      title: 'Teman Hidup',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeProvider.themeMode,
      home: const MainAppLoader(),
    );
  }
}

class MainAppLoader extends StatefulWidget {
  const MainAppLoader({super.key});

  @override
  State<MainAppLoader> createState() => _MainAppLoaderState();
}

class _MainAppLoaderState extends State<MainAppLoader> {
  bool _ready = false;
  bool _seenOnboarding = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    // Wait a moment for framework to settle
    await Future.delayed(const Duration(milliseconds: 100));

    try {
      await Provider.of<AuthProvider>(context, listen: false)
          .tryAutoLogin()
          .timeout(const Duration(seconds: 5));
    } catch (_) {}

    try {
      final prefs = await SharedPreferences.getInstance();
      _seenOnboarding = prefs.getBool('seen_onboarding') ?? false;
    } catch (_) {}

    try {
      await NotificationService().requestPermissions();
    } catch (_) {}

    // Small delay to show the beautiful theme-matched splash screen
    await Future.delayed(const Duration(seconds: 2));

    if (mounted) {
      setState(() {
        _ready = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const SplashScreen();
    }

    final auth = Provider.of<AuthProvider>(context);
    if (auth.currentUser != null) {
      return const DashboardScreen();
    }

    if (!_seenOnboarding) {
      return OnboardingScreen(
        onFinish: () {
          setState(() {
            _seenOnboarding = true;
          });
        },
      );
    }

    return const LoginScreen();
  }
}
