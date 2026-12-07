import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  Database? _db;

  Future<Database> get db async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'aquatrack.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE water_usage (
            id            TEXT PRIMARY KEY,
            type          TEXT NOT NULL,
            date          TEXT NOT NULL,
            minutes       INTEGER,
            loads         INTEGER,
            measured_litres REAL,
            note          TEXT NOT NULL DEFAULT ''
          )
        ''');
      },
    );
  }
}