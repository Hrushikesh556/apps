import 'package:flutter/material.dart';
import '../services/habit_service.dart';
import 'dashboard_screen.dart';

class HabitSetupScreen extends StatefulWidget {
  final bool initialSetup; // true when launched from splash
  final int? habitId; // if provided, we are editing this habit
  final String? initialName;
  final String? initialEmoji;

  const HabitSetupScreen({
    super.key,
    this.initialSetup = false,
    this.habitId,
    this.initialName,
    this.initialEmoji,
  });

  @override
  State<HabitSetupScreen> createState() => _HabitSetupScreenState();
}

class _HabitSetupScreenState extends State<HabitSetupScreen> {
  final TextEditingController _habitController = TextEditingController();
  final TextEditingController _emojiController = TextEditingController();
  String _selectedEmoji = '🔥';
  bool _isLoading = false;

  final List<String> _popularEmojis = [
    '🔥', '💧', '📚', '🏃', '🧘', '🍎', '💪', '🌱',
    '☀️', '🌙', '⭐', '💎', '🎯', '🚀', '❤️', '✨'
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialEmoji != null && widget.initialEmoji!.isNotEmpty) {
      _selectedEmoji = widget.initialEmoji!;
    }
    _emojiController.text = _selectedEmoji;
    if (widget.initialName != null && widget.initialName!.isNotEmpty) {
      _habitController.text = widget.initialName!;
    }
  }

  @override
  void dispose() {
    _habitController.dispose();
    _emojiController.dispose();
    super.dispose();
  }

  Future<void> _saveHabit() async {
    if (_habitController.text.trim().isEmpty) {
      _showErrorSnackBar('Please enter a habit name');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final String name = _habitController.text.trim();
      final String emoji = _selectedEmoji;

      if (widget.habitId != null) {
        await HabitService.updateHabit(
          habitId: widget.habitId!,
          name: name,
          emoji: emoji,
        );
      } else if (widget.initialSetup) {
        await HabitService.saveHabitData(name, emoji);
      } else {
        await HabitService.addNewHabit(name, emoji);
      }

      if (mounted) {
        if (widget.initialSetup) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => const DashboardScreen(),
            ),
          );
        } else {
          Navigator.of(context).pop(true); // indicate success to caller
        }
      }
    } catch (e) {
      if (mounted) {
        _showErrorSnackBar('Failed to save habit. Please try again.');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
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

  void _showEmojiPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Choose an emoji',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2D3748),
              ),
            ),
            const SizedBox(height: 20),
            GridView.builder(
              shrinkWrap: true,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 8,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              itemCount: _popularEmojis.length,
              itemBuilder: (context, index) {
                final emoji = _popularEmojis[index];
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedEmoji = emoji;
                      _emojiController.text = emoji;
                    });
                    Navigator.pop(context);
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: _selectedEmoji == emoji
                          ? const Color(0xFFFFEB00).withOpacity(0.3)
                          : Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                      border: _selectedEmoji == emoji
                          ? Border.all(color: const Color(0xFFFFEB00), width: 2)
                          : null,
                    ),
                    child: Center(
                      child: Text(
                        emoji,
                        style: const TextStyle(fontSize: 24),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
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
          icon: const Icon(Icons.close, color: Color(0xFF2D3748)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.habitId != null ? 'Edit Habit' : (widget.initialSetup ? 'New Habit' : 'Add Habit'),
          style: const TextStyle(
            color: Color(0xFF2D3748),
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Spacer(),
            
            // What habit do you want to track?
            const Text(
              'What habit do you want to track?',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Color(0xFF2D3748),
              ),
            ),
            const SizedBox(height: 12),
            
            TextField(
              controller: _habitController,
              decoration: InputDecoration(
                hintText: 'e.g. Meditate for 10 minutes',
                hintStyle: const TextStyle(
                  color: Color(0xFFA0AEC0),
                  fontSize: 16,
                ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFFFEB00), width: 2),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
              ),
              style: const TextStyle(
                fontSize: 16,
                color: Color(0xFF2D3748),
              ),
            ),
            
            const SizedBox(height: 32),
            
            // Choose an emoji (optional)
            const Text(
              'Choose an emoji (optional)',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Color(0xFF2D3748),
              ),
            ),
            const SizedBox(height: 12),
            
            TextField(
              controller: _emojiController,
              readOnly: true,
              onTap: _showEmojiPicker,
              decoration: InputDecoration(
                hintText: 'Pick an emoji',
                hintStyle: const TextStyle(
                  color: Color(0xFFA0AEC0),
                  fontSize: 16,
                ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFFFEB00), width: 2),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                suffixIcon: GestureDetector(
                  onTap: _showEmojiPicker,
                  child: const Icon(
                    Icons.emoji_emotions_outlined,
                    color: Color(0xFFA0AEC0),
                  ),
                ),
              ),
              style: const TextStyle(
                fontSize: 24,
                color: Color(0xFF2D3748),
              ),
            ),
            
            const Spacer(),
            
            // Daily Reminders section
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Daily Reminders',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2D3748),
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Get notifications to help you stay on track.',
                          style: TextStyle(
                            fontSize: 14,
                            color: Color(0xFF4A5568),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: false, // This would be connected to settings
                    onChanged: (value) {
                      // Future feature
                    },
                    activeThumbColor: const Color(0xFFFFEB00),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 32),
            
            // Confirm button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _saveHabit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFEB00),
                  foregroundColor: const Color(0xFF2D3748),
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
                    : const Text(
                        'Confirm',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
            
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

