import 'package:flutter/material.dart';
import '../services/habit_service.dart';
import 'habit_setup_screen.dart';

class HabitListScreen extends StatefulWidget {
  const HabitListScreen({super.key});

  @override
  State<HabitListScreen> createState() => _HabitListScreenState();
}

class _HabitListScreenState extends State<HabitListScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _habits = [];
  int _currentHabitId = 1;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
    });
    final habits = await HabitService.getAllHabits();
    final currentId = await HabitService.getCurrentHabitId();
    setState(() {
      _habits = habits;
      _currentHabitId = currentId;
      _isLoading = false;
    });
  }

  Future<void> _setCurrent(int habitId) async {
    await HabitService.setCurrentHabit(habitId);
    if (mounted) {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _editHabit(Map<String, dynamic> habit) async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => HabitSetupScreen(
          habitId: habit['id'] as int,
          initialName: habit['name'] as String,
          initialEmoji: habit['emoji'] as String,
        ),
      ),
    );
    if (result == true) {
      _load();
    }
  }

  Future<void> _addHabit() async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const HabitSetupScreen(),
      ),
    );
    if (result == true) {
      if (mounted) Navigator.of(context).pop(true);
    }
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
          'Your Habits',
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
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemBuilder: (context, index) {
                final habit = _habits[index];
                final bool isCurrent = habit['id'] == _currentHabitId;
                return ListTile(
                  tileColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: isCurrent ? const Color(0xFFFFEB00) : const Color(0xFFE2E8F0),
                    ),
                  ),
                  leading: Text(
                    habit['emoji'] as String? ?? '🔥',
                    style: const TextStyle(fontSize: 24),
                  ),
                  title: Text(
                    habit['name'] as String? ?? 'Habit',
                    style: const TextStyle(
                      color: Color(0xFF2D3748),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isCurrent)
                        const Padding(
                          padding: EdgeInsets.only(right: 8.0),
                          child: Icon(Icons.check_circle, color: Colors.green),
                        ),
                      IconButton(
                        tooltip: 'Edit',
                        icon: const Icon(Icons.edit, color: Color(0xFF4A5568)),
                        onPressed: () => _editHabit(habit),
                      ),
                    ],
                  ),
                  onTap: () => _setCurrent(habit['id'] as int),
                );
              },
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemCount: _habits.length,
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addHabit,
        backgroundColor: const Color(0xFFFFEB00),
        foregroundColor: const Color(0xFF2D3748),
        icon: const Icon(Icons.add),
        label: const Text('Add Habit'),
      ),
    );
  }
}




