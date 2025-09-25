import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/habit_service.dart';
import 'history_screen.dart';
import 'habit_setup_screen.dart';
import 'habit_list_screen.dart';
import 'settings_screen.dart';
import '../services/admob_service.dart';
import '../widgets/native_ad_widget.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with TickerProviderStateMixin {
  String _habitName = '';
  String _habitEmoji = '🔥';
  int _currentStreak = 0;
  bool _isTodayCompleted = false;
  bool _isLoading = true;
  int _selectedIndex = 0;

  late AnimationController _flameController;
  late AnimationController _starController;
  late Animation<double> _flameAnimation;
  late Animation<double> _starAnimation;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _loadHabitData();
  }

  void _initializeAnimations() {
    _flameController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    
    _starController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _flameAnimation = Tween<double>(
      begin: 1.0,
      end: 1.2,
    ).animate(CurvedAnimation(
      parent: _flameController,
      curve: Curves.elasticOut,
    ));

    _starAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _starController,
      curve: Curves.elasticOut,
    ));
  }

  Future<void> _loadHabitData() async {
    try {
      final habitData = await HabitService.getHabitData();
      final streak = await HabitService.getCurrentStreak();
      final isCompleted = await HabitService.isHabitCompleted(DateTime.now());

      setState(() {
        _habitName = habitData['name'] ?? 'My Habit';
        _habitEmoji = habitData['emoji'] ?? '🔥';
        _currentStreak = streak;
        _isTodayCompleted = isCompleted;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading habit data: $e');
      setState(() {
        _habitName = 'My Habit';
        _habitEmoji = '🔥';
        _currentStreak = 0;
        _isTodayCompleted = false;
        _isLoading = false;
      });
    }
  }

  Future<void> _openAddHabit() async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const HabitSetupScreen(),
      ),
    );
    if (result == true) {
      _loadHabitData();
    }
  }

  Future<void> _openEditHabit() async {
    final currentHabitId = await HabitService.getCurrentHabitId();
    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => HabitSetupScreen(
          habitId: currentHabitId,
          initialName: _habitName,
          initialEmoji: _habitEmoji,
        ),
      ),
    );
    if (result == true) {
      _loadHabitData();
    }
  }

  Future<void> _openHabitList() async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const HabitListScreen(),
      ),
    );
    if (result == true) {
      _loadHabitData();
    }
  }

  Future<void> _markAsDone() async {
    if (_isTodayCompleted) return;

    setState(() {
      _isLoading = true;
    });

    try {
      await HabitService.markHabitDone(DateTime.now());
      final newStreak = await HabitService.getCurrentStreak();
      
      setState(() {
        _isTodayCompleted = true;
        _currentStreak = newStreak;
        _isLoading = false;
      });

      // Trigger animations
      _flameController.forward().then((_) {
        _flameController.reverse();
      });

      // Check for milestone
      if (_currentStreak % 7 == 0 && _currentStreak > 0) {
        _starController.forward().then((_) {
          _starController.reverse();
        });
      }

      // Show interstitial ad after marking as done
      AdMobService.showInterstitialAd();
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showErrorSnackBar('Failed to mark habit as done');
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  List<Widget> _buildRecentHistory() {
    final List<Widget> historyWidgets = [];
    final today = DateTime.now();
    
    for (int i = 6; i >= 0; i--) {
      final date = today.subtract(Duration(days: i));
      final dayName = DateFormat('E').format(date);
      
      historyWidgets.add(
        FutureBuilder<bool>(
          future: HabitService.isHabitCompleted(date),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return _buildHistoryDay(dayName, null);
            }
            
            final isCompleted = snapshot.data ?? false;
            return _buildHistoryDay(dayName, isCompleted);
          },
        ),
      );
    }
    
    return historyWidgets;
  }

  Widget _buildHistoryDay(String dayName, bool? isCompleted) {
    Color backgroundColor = Colors.grey[200]!;
    Widget? icon;
    
    if (isCompleted == true) {
      backgroundColor = Colors.green;
      icon = const Icon(Icons.check, color: Colors.white, size: 16);
    } else if (isCompleted == false) {
      backgroundColor = Colors.red[200]!;
      icon = const Icon(Icons.close, color: Colors.white, size: 16);
    }
    
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            dayName,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF2D3748),
            ),
          ),
          if (icon != null) ...[
            const SizedBox(height: 2),
            icon,
          ],
        ],
      ),
    );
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

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Streak',
          style: TextStyle(
            color: Color(0xFF2D3748),
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Add Habit',
            icon: const Icon(Icons.add, color: Color(0xFF2D3748)),
            onPressed: _openAddHabit,
          ),
          IconButton(
            tooltip: 'Edit Habit',
            icon: const Icon(Icons.edit, color: Color(0xFF2D3748)),
            onPressed: _openEditHabit,
          ),
          IconButton(
            tooltip: 'Switch Habit',
            icon: const Icon(Icons.swap_horiz, color: Color(0xFF2D3748)),
            onPressed: _openHabitList,
          ),
          IconButton(
            icon: const Icon(Icons.settings, color: Color(0xFF2D3748)),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const SettingsScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            const SizedBox(height: 20),
            
            // Habit emoji and name
            AnimatedBuilder(
              animation: _flameAnimation,
              builder: (context, child) {
                return Transform.scale(
                  scale: _flameAnimation.value,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE3F2FD),
                      borderRadius: BorderRadius.circular(60),
                    ),
                    child: Center(
                      child: Text(
                        _habitEmoji,
                        style: const TextStyle(fontSize: 60),
                      ),
                    ),
                  ),
                );
              },
            ),
            
            const SizedBox(height: 20),
            
            // Habit name
            Text(
              _habitName,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2D3748),
              ),
              textAlign: TextAlign.center,
            ),
            
            const SizedBox(height: 20),
            
            // Streak count with flame
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.local_fire_department,
                  color: Colors.orange,
                  size: 32,
                ),
                const SizedBox(width: 8),
                Text(
                  '$_currentStreak',
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2D3748),
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Day Streak',
                  style: TextStyle(
                    fontSize: 16,
                    color: Color(0xFF4A5568),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 40),
            
            // Mark Today as Done button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _isTodayCompleted || _isLoading ? null : _markAsDone,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isTodayCompleted 
                      ? Colors.green 
                      : const Color(0xFFFFEB00),
                  foregroundColor: _isTodayCompleted 
                      ? Colors.white 
                      : const Color(0xFF2D3748),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(28),
                  ),
                  elevation: 4,
                  shadowColor: const Color(0xFFFFEB00).withOpacity(0.3),
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Color(0xFF2D3748),
                          ),
                        ),
                      )
                    : Text(
                        _isTodayCompleted ? 'Completed Today!' : 'Mark Today as Done',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
            
            const SizedBox(height: 40),
            
            // Recent History section
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Recent History',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D3748),
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: _buildRecentHistory(),
            ),

            const SizedBox(height: 40),

            // Native Ad Widget
            const NativeAdWidget(),
            
            // Star animation overlay
            if (_starController.isAnimating)
              AnimatedBuilder(
                animation: _starAnimation,
                builder: (context, child) {
                  return Positioned.fill(
                    child: Center(
                      child: Transform.scale(
                        scale: _starAnimation.value,
                        child: const Icon(
                          Icons.star,
                          color: Colors.amber,
                          size: 100,
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
          
          if (index == 1) {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const HistoryScreen(),
              ),
            );
          }
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: Colors.orange,
        unselectedItemColor: const Color(0xFF4A5568),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_today),
            label: 'History',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart),
            label: 'Stats',
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _flameController.dispose();
    _starController.dispose();
    AdMobService.disposeNativeAd(); // Dispose native ad if it was loaded
    super.dispose();
  }
}
