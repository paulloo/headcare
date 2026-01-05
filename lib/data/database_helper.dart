import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'migrations.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'headcare.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute(createAttacksTable);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Example future migration:
    // if (oldVersion < 2) {
    //   await db.execute('ALTER TABLE attacks ADD COLUMN medication_used INTEGER;');
    //   await db.execute('ALTER TABLE attacks ADD COLUMN relief_level INTEGER;');
    // }
  }
}
