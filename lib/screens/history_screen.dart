import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/habit_service.dart';
import '../services/admob_service.dart';
import '../widgets/banner_ad_widget.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  DateTime _currentMonth = DateTime.now();
  Map<String, bool> _habitEntries = {};
  bool _isLoading = true;
  int _completedDays = 0;
  int _missedDays = 0;

  @override
  void initState() {
    super.initState();
    _loadHabitHistory();
    AdMobService.createInterstitialAd();
  }

  Future<void> _loadHabitHistory() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final history = await HabitService.getHabitHistory();
      final stats = await HabitService.getMonthlyStats(_currentMonth);
      
      final Map<String, bool> entries = {};
      for (var entry in history) {
        final date = entry['date'] as String;
        final completed = entry['completed'] == 1;
        entries[date] = completed;
      }

      setState(() {
        _habitEntries = entries;
        _completedDays = stats['completed'] ?? 0;
        _missedDays = stats['missed'] ?? 0;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _previousMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1);
    });
    _loadHabitHistory();
    // Show interstitial ad occasionally when navigating months
    if (DateTime.now().day % 5 == 0) {
      Future.delayed(const Duration(seconds: 1), () {
        AdMobService.showInterstitialAd();
      });
    }
  }

  void _nextMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1);
    });
    _loadHabitHistory();
    // Show interstitial ad occasionally when navigating months
    if (DateTime.now().day % 5 == 0) {
      Future.delayed(const Duration(seconds: 1), () {
        AdMobService.showInterstitialAd();
      });
    }
  }

  List<Widget> _buildCalendarDays() {
    final firstDayOfMonth = DateTime(_currentMonth.year, _currentMonth.month, 1);
    final lastDayOfMonth = DateTime(_currentMonth.year, _currentMonth.month + 1, 0);
    final firstWeekday = firstDayOfMonth.weekday;
    
    final List<Widget> days = [];
    
    // Add empty cells for days before the first day of the month
    for (int i = 1; i < firstWeekday; i++) {
      days.add(const SizedBox(height: 40));
    }
    
    // Add days of the month
    for (int day = 1; day <= lastDayOfMonth.day; day++) {
      final date = DateTime(_currentMonth.year, _currentMonth.month, day);
      final dateString = DateFormat('yyyy-MM-dd').format(date);
      final isCompleted = _habitEntries[dateString] ?? false;
      final isToday = date.day == DateTime.now().day && 
                     date.month == DateTime.now().month && 
                     date.year == DateTime.now().year;
      
      days.add(_buildCalendarDay(day, isCompleted, isToday));
    }
    
    return days;
  }

  Widget _buildCalendarDay(int day, bool isCompleted, bool isToday) {
    Widget? statusIcon;
    Color backgroundColor = Colors.transparent;
    
    if (isCompleted) {
      statusIcon = const Icon(
        Icons.local_fire_department,
        color: Colors.orange,
        size: 16,
      );
    } else if (_habitEntries.containsKey(DateFormat('yyyy-MM-dd').format(
      DateTime(_currentMonth.year, _currentMonth.month, day)
    ))) {
      statusIcon = const Icon(
        Icons.star,
        color: Colors.amber,
        size: 16,
      );
    }
    
    if (isToday) {
      backgroundColor = const Color(0xFFFFEB00);
    }
    
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '$day',
            style: TextStyle(
              fontSize: 14,
              fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
              color: isToday ? const Color(0xFF2D3748) : const Color(0xFF4A5568),
            ),
          ),
          if (statusIcon != null) ...[
            const SizedBox(height: 2),
            statusIcon,
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF2D3748)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Habit History',
          style: TextStyle(
            color: Color(0xFF2D3748),
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                children: [
                  // Calendar header
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // Month navigation
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              onPressed: _previousMonth,
                              icon: const Icon(
                                Icons.chevron_left,
                                color: Color(0xFF2D3748),
                              ),
                            ),
                            Text(
                              DateFormat('MMMM yyyy').format(_currentMonth),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF2D3748),
                              ),
                            ),
                            IconButton(
                              onPressed: _nextMonth,
                              icon: const Icon(
                                Icons.chevron_right,
                                color: Color(0xFF2D3748),
                              ),
                            ),
                          ],
                        ),
                        
                        const SizedBox(height: 20),
                        
                        // Days of week header
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Text('S', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF4A5568))),
                            Text('M', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF4A5568))),
                            Text('T', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF4A5568))),
                            Text('W', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF4A5568))),
                            Text('T', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF4A5568))),
                            Text('F', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF4A5568))),
                            Text('S', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF4A5568))),
                          ],
                        ),
                        
                        const SizedBox(height: 10),
                        
                        // Calendar grid
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 7,
                            childAspectRatio: 1,
                            crossAxisSpacing: 4,
                            mainAxisSpacing: 4,
                          ),
                          itemCount: _buildCalendarDays().length,
                          itemBuilder: (context, index) {
                            return _buildCalendarDays()[index];
                          },
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // Monthly summary
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${DateFormat('MMMM yyyy').format(_currentMonth)} Summary',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2D3748),
                          ),
                        ),
                        
                        const SizedBox(height: 16),
                        
                        // Completed days
                        Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: const BoxDecoration(
                                color: Colors.green,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.local_fire_department,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              'Completed',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF2D3748),
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '$_completedDays days',
                              style: const TextStyle(
                                fontSize: 16,
                                color: Color(0xFF4A5568),
                              ),
                            ),
                          ],
                        ),
                        
                        const SizedBox(height: 16),
                        
                        // Missed days
                        Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: const BoxDecoration(
                                color: Colors.amber,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.star,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              'Missed',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF2D3748),
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '$_missedDays days',
                              style: const TextStyle(
                                fontSize: 16,
                                color: Color(0xFF4A5568),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const BannerAdWidget(
            height: 50,
            margin: EdgeInsets.zero,
          ),
          BottomNavigationBar(
            currentIndex: 1, // History tab is selected
            onTap: (index) {
              if (index == 0) {
                Navigator.of(context).pop(); // Go back to dashboard
              } else if (index == 2) {
                // Stats tab - you can implement this later
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Stats feature coming soon!')),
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
        ],
      ),
    );
  }
}
