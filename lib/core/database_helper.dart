import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  static Database? _database;
  static const _databaseName = 'staff_attendance.db';
  static const _databaseVersion = 1;

  static Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  static Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _databaseName);

    return await openDatabase(
      path,
      version: _databaseVersion,
      onCreate: _onCreate,
    );
  }

  static Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT NOT NULL UNIQUE,
        password TEXT NOT NULL,
        role TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE staff (
        id TEXT PRIMARY KEY,
        staffId TEXT NOT NULL,
        fullName TEXT NOT NULL,
        department TEXT NOT NULL,
        mobile TEXT NOT NULL,
        isActive INTEGER NOT NULL,
        faceImagePath TEXT,
        faceEmbedding TEXT,
        shiftId TEXT,
        shiftName TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE attendance (
        id TEXT PRIMARY KEY,
        staffId TEXT NOT NULL,
        staffName TEXT NOT NULL,
        department TEXT NOT NULL,
        dateTime TEXT NOT NULL,
        attendanceType TEXT NOT NULL,
        method TEXT NOT NULL,
        reason TEXT NOT NULL,
        shiftId TEXT,
        shiftName TEXT,
        shiftDate TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE shifts (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        startTime TEXT NOT NULL,
        endTime TEXT NOT NULL,
        isOvernight INTEGER NOT NULL,
        isActive INTEGER NOT NULL
      )
    ''');

    await db.insert('users', {
      'username': 'admin',
      'password': 'admin123',
      'role': 'admin',
    });

    await db.insert('users', {
      'username': 'operator',
      'password': '1234',
      'role': 'operator',
    });
  }
}