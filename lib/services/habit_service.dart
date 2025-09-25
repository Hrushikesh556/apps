import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:csv/csv.dart';
import 'package:intl/intl.dart';

class HabitService {
  static Database? _database;
  static const String _tableName = 'habit_entries';

  static Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  static Future<Database> _initDatabase() async {
    try {
      final databasesPath = await getDatabasesPath();
      final path = join(databasesPath, 'habit_tracker.db');

      return await openDatabase(
        path,
        version: 2,
        onCreate: (db, version) {
          return db.execute(
            'CREATE TABLE $_tableName(id INTEGER PRIMARY KEY AUTOINCREMENT, date TEXT, habit_id INTEGER, completed INTEGER)',
          );
        },
        onUpgrade: (db, oldVersion, newVersion) {
          if (oldVersion < 2) {
            // Migrate existing data to new structure
            db.execute('DROP TABLE IF EXISTS $_tableName');
            db.execute(
              'CREATE TABLE $_tableName(id INTEGER PRIMARY KEY AUTOINCREMENT, date TEXT, habit_id INTEGER, completed INTEGER)',
            );
          }
        },
      );
    } catch (e) {
      print('Database initialization failed: $e');
      rethrow;
    }
  }

  static Future<void> markHabitDone(DateTime date, {int? habitId}) async {
    final db = await database;
    final dateString = DateFormat('yyyy-MM-dd').format(date);
    final currentHabitId = habitId ?? await _getCurrentHabitId();
    
    await db.insert(
      _tableName,
      {
        'date': dateString,
        'habit_id': currentHabitId,
        'completed': 1,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<void> markHabitMissed(DateTime date, {int? habitId}) async {
    final db = await database;
    final dateString = DateFormat('yyyy-MM-dd').format(date);
    final currentHabitId = habitId ?? await _getCurrentHabitId();
    
    await db.insert(
      _tableName,
      {
        'date': dateString,
        'habit_id': currentHabitId,
        'completed': 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<bool> isHabitCompleted(DateTime date, {int? habitId}) async {
    final db = await database;
    final dateString = DateFormat('yyyy-MM-dd').format(date);
    final currentHabitId = habitId ?? await _getCurrentHabitId();
    
    final result = await db.query(
      _tableName,
      where: 'date = ? AND habit_id = ?',
      whereArgs: [dateString, currentHabitId],
    );

    if (result.isEmpty) return false;
    return result.first['completed'] == 1;
  }

  static Future<int> getCurrentStreak() async {
    final db = await database;
    final today = DateTime.now();
    final currentHabitId = await _getCurrentHabitId();

    int streak = 0;
    DateTime currentDate = today;

    while (true) {
      final dateString = DateFormat('yyyy-MM-dd').format(currentDate);
      final result = await db.query(
        _tableName,
        where: 'date = ? AND habit_id = ?',
        whereArgs: [dateString, currentHabitId],
      );

      if (result.isEmpty) break;

      if (result.first['completed'] == 1) {
        streak++;
        currentDate = currentDate.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }

    return streak;
  }

  static Future<List<Map<String, dynamic>>> getHabitHistory() async {
    final db = await database;
    final currentHabitId = await _getCurrentHabitId();
    return await db.query(
      _tableName,
      where: 'habit_id = ?',
      whereArgs: [currentHabitId],
      orderBy: 'date DESC',
    );
  }

  static Future<void> saveHabitData(String name, String emoji) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('habit_name', name);
    await prefs.setString('habit_emoji', emoji);
    await prefs.setBool('has_habit', true);
  }

  static Future<Map<String, String>> getHabitData() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'name': prefs.getString('habit_name') ?? '',
      'emoji': prefs.getString('habit_emoji') ?? '🔥',
    };
  }

  static Future<void> resetHabit() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    
    final db = await database;
    await db.delete(_tableName);
  }

  static Future<String> exportToCSV() async {
    final history = await getHabitHistory();
    final habitData = await getHabitData();
    
    List<List<dynamic>> csvData = [
      ['Date', 'Status', 'Habit Name', 'Emoji'],
    ];
    
    for (var entry in history) {
      final status = entry['completed'] == 1 ? 'Done' : 'Missed';
      csvData.add([
        entry['date'],
        status,
        habitData['name'],
        habitData['emoji'],
      ]);
    }
    
    final csvString = const ListToCsvConverter().convert(csvData);
    
    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/habit-history-${DateTime.now().millisecondsSinceEpoch}.csv');
    await file.writeAsString(csvString);
    
    return file.path;
  }

  static Future<Map<String, int>> getMonthlyStats(DateTime month) async {
    final db = await database;
    final startOfMonth = DateTime(month.year, month.month, 1);
    final endOfMonth = DateTime(month.year, month.month + 1, 0);

    final startString = DateFormat('yyyy-MM-dd').format(startOfMonth);
    final endString = DateFormat('yyyy-MM-dd').format(endOfMonth);
    final currentHabitId = await _getCurrentHabitId();

    final result = await db.query(
      _tableName,
      where: 'date >= ? AND date <= ? AND habit_id = ?',
      whereArgs: [startString, endString, currentHabitId],
    );

    int completed = 0;
    int missed = 0;

    for (var entry in result) {
      if (entry['completed'] == 1) {
        completed++;
      } else {
        missed++;
      }
    }

    return {'completed': completed, 'missed': missed};
  }

  // New methods for multiple habits support
  static Future<int> _getCurrentHabitId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('current_habit_id') ?? 1;
  }

  static Future<void> addNewHabit(String name, String emoji) async {
    final prefs = await SharedPreferences.getInstance();
    final habits = await getAllHabits();
    
    // Add new habit to the list
    habits.add({
      'id': habits.length + 1,
      'name': name,
      'emoji': emoji,
    });
    
    // Save updated habits list
    final habitsJson = habits.map((h) => '${h['id']}:${h['name']}:${h['emoji']}').join('|');
    await prefs.setString('all_habits', habitsJson);
    
    // Set as current habit
    await prefs.setInt('current_habit_id', habits.length);
    await prefs.setString('habit_name', name);
    await prefs.setString('habit_emoji', emoji);
    await prefs.setBool('has_habit', true);
  }

  static Future<List<Map<String, dynamic>>> getAllHabits() async {
    final prefs = await SharedPreferences.getInstance();
    final habitsString = prefs.getString('all_habits') ?? '';
    
    if (habitsString.isEmpty) {
      // Return default habit if none exist
      final habitData = await getHabitData();
      return [{
        'id': 1,
        'name': habitData['name'] ?? 'My Habit',
        'emoji': habitData['emoji'] ?? '🔥',
      }];
    }
    
    final habits = <Map<String, dynamic>>[];
    final habitParts = habitsString.split('|');
    
    for (var part in habitParts) {
      final parts = part.split(':');
      if (parts.length >= 3) {
        habits.add({
          'id': int.parse(parts[0]),
          'name': parts[1],
          'emoji': parts[2],
        });
      }
    }
    
    return habits;
  }

  static Future<void> setCurrentHabit(int habitId) async {
    final prefs = await SharedPreferences.getInstance();
    final habits = await getAllHabits();
    final habit = habits.firstWhere((h) => h['id'] == habitId);
    
    await prefs.setInt('current_habit_id', habitId);
    await prefs.setString('habit_name', habit['name']);
    await prefs.setString('habit_emoji', habit['emoji']);
  }

  static Future<void> updateHabit({required int habitId, required String name, required String emoji}) async {
    final prefs = await SharedPreferences.getInstance();
    final habits = await getAllHabits();

    for (var habit in habits) {
      if (habit['id'] == habitId) {
        habit['name'] = name;
        habit['emoji'] = emoji;
        break;
      }
    }

    final habitsJson = habits.map((h) => '${h['id']}:${h['name']}:${h['emoji']}').join('|');
    await prefs.setString('all_habits', habitsJson);

    // If editing the current habit, update the displayed name/emoji
    final currentHabitId = await _getCurrentHabitId();
    if (currentHabitId == habitId) {
      await prefs.setString('habit_name', name);
      await prefs.setString('habit_emoji', emoji);
    }
  }

  static Future<int> getCurrentHabitId() async {
    return _getCurrentHabitId();
  }

  static Future<List<Map<String, dynamic>>> getHabitsForDate(DateTime date) async {
    final db = await database;
    final dateString = DateFormat('yyyy-MM-dd').format(date);
    final habits = await getAllHabits();
    
    final result = await db.query(
      _tableName,
      where: 'date = ?',
      whereArgs: [dateString],
    );
    
    final habitsForDate = <Map<String, dynamic>>[];
    
    for (var habit in habits) {
      final entry = result.firstWhere(
        (e) => e['habit_id'] == habit['id'],
        orElse: () => {'completed': 0},
      );
      
      habitsForDate.add({
        'id': habit['id'],
        'name': habit['name'],
        'emoji': habit['emoji'],
        'completed': entry['completed'] == 1,
      });
    }
    
    return habitsForDate;
  }
}

