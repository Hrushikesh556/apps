import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/splash_screen.dart';
import 'screens/dashboard_screen.dart';
import 'services/admob_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    await AdMobService.initialize();
    AdMobService.createInterstitialAd(); // Pre-load interstitial ad
  } catch (e) {
    print('AdMob initialization failed: $e');
    // Continue without ads
  }
  
  runApp(const MicroHabitTrackerApp());
}

class MicroHabitTrackerApp extends StatelessWidget {
  const MicroHabitTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Micro Habit Tracker',
      theme: ThemeData(
        primarySwatch: Colors.amber,
        primaryColor: const Color(0xFFFFEB00),
        scaffoldBackgroundColor: const Color(0xFFF8F9FA),
        fontFamily: 'Inter',
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Color(0xFF2D3748),
          elevation: 0,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFFEB00),
            foregroundColor: const Color(0xFF2D3748),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          ),
        ),
      ),
      home: const AppInitializer(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class AppInitializer extends StatefulWidget {
  const AppInitializer({super.key});

  @override
  State<AppInitializer> createState() => _AppInitializerState();
}

class _AppInitializerState extends State<AppInitializer> {
  bool _isLoading = true;
  bool _hasHabit = false;

  @override
  void initState() {
    super.initState();
    _checkHabitStatus();
  }

  Future<void> _checkHabitStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final hasHabit = prefs.getBool('has_habit') ?? false;
      
      setState(() {
        _hasHabit = hasHabit;
        _isLoading = false;
      });
    } catch (e) {
      print('Error checking habit status: $e');
      setState(() {
        _hasHabit = false;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (!_hasHabit) {
      return const SplashScreen();
    }

    return const DashboardScreen();
  }
}
