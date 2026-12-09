import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/household.dart';
import '../models/water_usage.dart';

/// The ONLY file in the app that contains SQL / database calls.
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();
  static Database? _db;

  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'aquatrack_v2.db');    return openDatabase(
      path,
      version: 1,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE households (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            members INTEGER NOT NULL,
            daily_limit_per_person REAL NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE water_usage (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            household_id INTEGER NOT NULL,
            category TEXT NOT NULL,
            quantity REAL NOT NULL,
            litres REAL NOT NULL,
            date TEXT NOT NULL,
            note TEXT,
            FOREIGN KEY (household_id) REFERENCES households(id) ON DELETE CASCADE
          )
        ''');
        // One default household so usage records always have a parent.
        await db.insert(
          'households',
          const Household(name: 'My Home', members: 4, dailyLimitPerPerson: 200).toMap(),
        );
      },
    );
  }

  // ---------------- Households ----------------

  Future<Household> getDefaultHousehold() async {
    final db = await database;
    final rows = await db.query('households', orderBy: 'id ASC', limit: 1);
    if (rows.isNotEmpty) return Household.fromMap(rows.first);
    const h = Household(name: 'My Home', members: 4, dailyLimitPerPerson: 200);
    final id = await db.insert('households', h.toMap());
    return Household(id: id, name: h.name, members: h.members, dailyLimitPerPerson: h.dailyLimitPerPerson);
  }

  Future<int> updateHousehold(Household h) async {
    final db = await database;
    return db.update('households', h.toMap(), where: 'id = ?', whereArgs: [h.id]);
  }

  // ---------------- Water usage: CRUD ----------------

  // CREATE
  Future<int> insertUsage(WaterUsage u) async {
    final db = await database;
    final map = u.toMap()..remove('id'); // let SQLite generate the id
    return db.insert('water_usage', map);
  }

  // READ (all)
  Future<List<WaterUsage>> getAllUsages() async {
    final db = await database;
    final rows = await db.query('water_usage', orderBy: 'date DESC, id DESC');
    return rows.map(WaterUsage.fromMap).toList();
  }

  // READ (one day) - parameterised range query
  Future<List<WaterUsage>> getUsagesForDay(DateTime day) async {
    final db = await database;
    final start = DateTime(day.year, day.month, day.day);
    final end = start.add(const Duration(days: 1));
    final rows = await db.query(
      'water_usage',
      where: 'date >= ? AND date < ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: 'date ASC',
    );
    return rows.map(WaterUsage.fromMap).toList();
  }

  // UPDATE
  Future<int> updateUsage(WaterUsage u) async {
    final db = await database;
    return db.update('water_usage', u.toMap(), where: 'id = ?', whereArgs: [u.id]);
  }

  // DELETE
  Future<int> deleteUsage(int id) async {
    final db = await database;
    return db.delete('water_usage', where: 'id = ?', whereArgs: [id]);
  }
}