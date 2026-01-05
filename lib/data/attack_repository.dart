import 'package:sqflite/sqflite.dart';
import 'dart:convert';

import '../models/attack.dart';
import 'database_helper.dart';

abstract class AttackRepository {
  Future<void> insertAttack(Attack attack);
  Future<List<Attack>> getAllAttacks();
  Future<Attack?> getLastAttack();
  Future<int> getMonthCount(DateTime month);
  Future<void> updateAttack(Attack attack);
  Future<List<Attack>> getAttacksOfMonth(DateTime month);
  Future<Attack?> getOngoingAttack();
  Future<void> deleteAttack(String id);
  Future<void> clearAll();
}

class SqliteAttackRepository implements AttackRepository {
  final _dbHelper = DatabaseHelper.instance;

  @override
  Future<void> insertAttack(Attack attack) async {
    final db = await _dbHelper.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.insert(
      'attacks',
      {
        'id': attack.id,
        'start_time': attack.startTime.millisecondsSinceEpoch,
        'intensity': attack.intensity,
        'end_time': attack.endTime?.millisecondsSinceEpoch,
        'symptoms': attack.symptoms != null ? jsonEncode(attack.symptoms) : null,
        'triggers': attack.triggers != null ? jsonEncode(attack.triggers) : null,
        'created_at': now,
        'updated_at': now,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<List<Attack>> getAllAttacks() async {
    final db = await _dbHelper.database;
    final result = await db.query('attacks', orderBy: 'start_time DESC');
    return result.map((e) => Attack.fromMap(e)).toList();
  }

  @override
  Future<Attack?> getLastAttack() async {
    final db = await _dbHelper.database;
    final result = await db.query('attacks', orderBy: 'start_time DESC', limit: 1);
    if (result.isEmpty) return null;
    return Attack.fromMap(result.first);
  }

  @override
  Future<int> getMonthCount(DateTime month) async {
    final db = await _dbHelper.database;
    final start = DateTime(month.year, month.month, 1);
    final end = DateTime(month.year, month.month + 1, 1);
    final res = await db.rawQuery(
      'SELECT COUNT(*) as count FROM attacks WHERE start_time >= ? AND start_time < ?',
      [start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
    );
    final row = res.first;
    final count = row['count'];
    if (count is int) return count;
    if (count is num) return count.toInt();
    return 0;
  }

  @override
  Future<void> updateAttack(Attack attack) async {
    final db = await _dbHelper.database;
    final map = attack.toUpdateMap();
    await db.update('attacks', map, where: 'id = ?', whereArgs: [attack.id]);
  }

  @override
  Future<List<Attack>> getAttacksOfMonth(DateTime month) async {
    final db = await _dbHelper.database;
    final start = DateTime(month.year, month.month, 1);
    final end = DateTime(month.year, month.month + 1, 1);
    final result = await db.query(
      'attacks',
      where: 'start_time >= ? AND start_time < ?',
      whereArgs: [start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
      orderBy: 'start_time DESC',
    );
    return result.map((e) => Attack.fromMap(e)).toList();
  }

  @override
  Future<Attack?> getOngoingAttack() async {
    final db = await _dbHelper.database;
    final result = await db.query(
      'attacks',
      where: 'end_time IS NULL',
      orderBy: 'start_time DESC',
      limit: 1,
    );
    if (result.isEmpty) return null;
    return Attack.fromMap(result.first);
  }

  @override
  Future<void> deleteAttack(String id) async {
    final db = await _dbHelper.database;
    await db.delete('attacks', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> clearAll() async {
    final db = await _dbHelper.database;
    await db.delete('attacks');
    // Optionally reclaim space
    await db.execute('VACUUM');
  }
}

// Global repository for MVP simplicity
final AttackRepository attackRepository = SqliteAttackRepository();
