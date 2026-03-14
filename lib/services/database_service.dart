import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/profile.dart';
import '../models/split_history.dart';

class DatabaseService {
  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }

  Future<Database> _initDB() async {
    final path = join(await getDatabasesPath(), 'bill_split.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE profiles(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            members TEXT NOT NULL,
            isFavorite INTEGER NOT NULL DEFAULT 0,
            createdAt INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE split_history(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            groupName TEXT NOT NULL,
            members TEXT NOT NULL,
            subtotal REAL NOT NULL,
            tax REAL NOT NULL,
            tipAmount REAL NOT NULL,
            tipPercentage REAL NOT NULL,
            total REAL NOT NULL,
            personTotals TEXT NOT NULL,
            timestamp INTEGER NOT NULL,
            receiptImagePath TEXT,
            itemsJson TEXT
          )
        ''');
      },
    );
  }

  // Profile CRUD
  Future<int> insertProfile(Profile profile) async {
    final db = await database;
    return await db.insert('profiles', profile.toMap());
  }

  Future<List<Profile>> getProfiles() async {
    final db = await database;
    final maps = await db.query('profiles', orderBy: 'isFavorite DESC, createdAt DESC');
    return maps.map((m) => Profile.fromMap(m)).toList();
  }

  Future<void> updateProfile(Profile profile) async {
    final db = await database;
    await db.update('profiles', profile.toMap(),
        where: 'id = ?', whereArgs: [profile.id]);
  }

  Future<void> deleteProfile(int id) async {
    final db = await database;
    await db.delete('profiles', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> toggleFavorite(int id, bool isFavorite) async {
    final db = await database;
    await db.update('profiles', {'isFavorite': isFavorite ? 1 : 0},
        where: 'id = ?', whereArgs: [id]);
  }

  // History CRUD
  Future<int> insertHistory(SplitHistory history) async {
    final db = await database;
    return await db.insert('split_history', history.toMap());
  }

  Future<List<SplitHistory>> getHistory() async {
    final db = await database;
    final maps = await db.query('split_history', orderBy: 'timestamp DESC');
    return maps.map((m) => SplitHistory.fromMap(m)).toList();
  }

  Future<void> updateHistory(SplitHistory history) async {
    final db = await database;
    await db.update('split_history', history.toMap(),
        where: 'id = ?', whereArgs: [history.id]);
  }

  Future<void> deleteHistory(int id) async {
    final db = await database;
    await db.delete('split_history', where: 'id = ?', whereArgs: [id]);
  }
}
