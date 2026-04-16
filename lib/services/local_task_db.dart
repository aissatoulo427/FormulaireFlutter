// ============================================================
//  local_task_db.dart — Base SQLite locale pour le mode offline
// ============================================================
//
//  Deux tables :
//   - tasks         : toutes les tâches (locales + synchronisées)
//   - pending_ops   : opérations en attente de sync avec les providers
//
//  Utilisé par TaskService et SyncService.
// ============================================================

import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/task.dart';

/// Types d'opérations pouvant être mises en file d'attente.
enum PendingOperation { create, update, delete }

/// Représente une opération en attente de synchronisation.
class PendingOp {
  final int? id;
  final PendingOperation operation;
  final String taskId;
  final Task? task;
  final DateTime createdAt;
  int retryCount;

  PendingOp({
    this.id,
    required this.operation,
    required this.taskId,
    this.task,
    DateTime? createdAt,
    this.retryCount = 0,
  }) : createdAt = createdAt ?? DateTime.now();
}

class LocalTaskDb {
  // Singleton
  static final LocalTaskDb _instance = LocalTaskDb._();
  factory LocalTaskDb() => _instance;
  LocalTaskDb._();

  Database? _db;

  Future<Database> get _database async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final dbPath = join(await getDatabasesPath(), 'transpox_tasks.db');
    return openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, _) async {
        // Table des tâches
        await db.execute('''
          CREATE TABLE tasks (
            id          TEXT PRIMARY KEY,
            user_id     TEXT NOT NULL,
            title       TEXT NOT NULL,
            description TEXT DEFAULT '',
            status      TEXT DEFAULT 'pending',
            created_at  TEXT NOT NULL,
            updated_at  TEXT NOT NULL,
            is_synced   INTEGER DEFAULT 0
          )
        ''');
        // File d'attente des opérations offline
        await db.execute('''
          CREATE TABLE pending_ops (
            id          INTEGER PRIMARY KEY AUTOINCREMENT,
            operation   TEXT NOT NULL,
            task_id     TEXT NOT NULL,
            task_data   TEXT,
            created_at  TEXT NOT NULL,
            retry_count INTEGER DEFAULT 0
          )
        ''');
      },
    );
  }

  // ── Tâches ────────────────────────────────────────────────────────────────

  Future<void> upsertTask(Task task) async {
    final db = await _database;
    await db.insert(
      'tasks',
      task.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteTask(String taskId) async {
    final db = await _database;
    await db.delete('tasks', where: 'id = ?', whereArgs: [taskId]);
  }

  Future<List<Task>> getTasks(String userId) async {
    final db = await _database;
    final rows = await db.query(
      'tasks',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
    );
    return rows.map(Task.fromMap).toList();
  }

  Future<void> markSynced(String taskId) async {
    final db = await _database;
    await db.update(
      'tasks',
      {'is_synced': 1},
      where: 'id = ?',
      whereArgs: [taskId],
    );
  }

  // ── File d'attente (pending_ops) ──────────────────────────────────────────

  Future<void> enqueue(PendingOp op) async {
    final db = await _database;
    await db.insert('pending_ops', {
      'operation':   op.operation.name,
      'task_id':     op.taskId,
      'task_data':   op.task != null ? jsonEncode(op.task!.toMap()) : null,
      'created_at':  op.createdAt.toIso8601String(),
      'retry_count': op.retryCount,
    });
  }

  Future<List<PendingOp>> getPendingOps() async {
    final db = await _database;
    final rows = await db.query('pending_ops', orderBy: 'id ASC');
    return rows.map((row) {
      final raw = row['task_data'] as String?;
      return PendingOp(
        id: row['id'] as int,
        operation: PendingOperation.values.firstWhere(
          (op) => op.name == row['operation'],
        ),
        taskId: row['task_id'] as String,
        task: raw != null
            ? Task.fromMap(jsonDecode(raw) as Map<String, dynamic>)
            : null,
        createdAt: DateTime.parse(row['created_at'] as String),
        retryCount: row['retry_count'] as int,
      );
    }).toList();
  }

  Future<void> deletePendingOp(int opId) async {
    final db = await _database;
    await db.delete('pending_ops', where: 'id = ?', whereArgs: [opId]);
  }

  Future<void> incrementRetry(int opId) async {
    final db = await _database;
    await db.rawUpdate(
      'UPDATE pending_ops SET retry_count = retry_count + 1 WHERE id = ?',
      [opId],
    );
  }

  Future<int> pendingCount() async {
    final db = await _database;
    final result =
        await db.rawQuery('SELECT COUNT(*) AS c FROM pending_ops');
    return Sqflite.firstIntValue(result) ?? 0;
  }
}
