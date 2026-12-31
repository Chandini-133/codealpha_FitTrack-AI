import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Singleton wrapper around the SQLite database used by FitTrack AI.
///
/// Schema (version 1):
///  - user_profile
///  - fitness_activities
///  - workout_records
///  - fitness_goals
class DatabaseService {
  DatabaseService._();

  static final DatabaseService instance = DatabaseService._();

  static const String _databaseName = 'fittrack_ai.db';
  static const int _databaseVersion = 1;

  Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final String databasesPath = await getDatabasesPath();
    final String path = p.join(databasesPath, _databaseName);
    return openDatabase(
      path,
      version: _databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE user_profile (
        user_id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        age INTEGER NOT NULL DEFAULT 0,
        daily_step_goal INTEGER NOT NULL DEFAULT 8000,
        daily_calorie_goal REAL NOT NULL DEFAULT 300,
        daily_duration_goal INTEGER NOT NULL DEFAULT 45
      )
    ''');

    await db.execute('''
      CREATE TABLE fitness_activities (
        activity_id INTEGER PRIMARY KEY AUTOINCREMENT,
        activity_type TEXT NOT NULL,
        steps INTEGER NOT NULL DEFAULT 0,
        calories REAL NOT NULL DEFAULT 0,
        duration INTEGER NOT NULL DEFAULT 0,
        activity_date TEXT NOT NULL,
        note TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE workout_records (
        workout_id INTEGER PRIMARY KEY AUTOINCREMENT,
        workout_name TEXT NOT NULL,
        category TEXT NOT NULL,
        duration INTEGER NOT NULL DEFAULT 0,
        calories REAL NOT NULL DEFAULT 0,
        workout_date TEXT NOT NULL,
        note TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE fitness_goals (
        goal_id INTEGER PRIMARY KEY AUTOINCREMENT,
        goal_type TEXT NOT NULL UNIQUE,
        target_value REAL NOT NULL,
        current_value REAL NOT NULL DEFAULT 0,
        created_date TEXT NOT NULL
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_activities_date ON fitness_activities(activity_date)',
    );
    await db.execute(
      'CREATE INDEX idx_workouts_date ON workout_records(workout_date)',
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Schema migrations for future versions go here.
  }

  /// Drops every table and recreates the schema. Used by "Reset all data".
  Future<void> resetDatabase() async {
    final Database db = await database;
    await db.transaction((Transaction txn) async {
      await txn.delete('fitness_activities');
      await txn.delete('workout_records');
      await txn.delete('fitness_goals');
      await txn.delete('user_profile');
    });
  }
}
