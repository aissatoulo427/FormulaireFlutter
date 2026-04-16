// ============================================================
//  supabase_data_provider.dart — Provider Supabase pour les tâches
// ============================================================
//
//  SQL à exécuter dans Supabase (Table Editor → SQL Editor) :
//
//  CREATE TABLE tasks (
//    id           TEXT PRIMARY KEY,
//    user_id      UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
//    title        TEXT NOT NULL,
//    description  TEXT DEFAULT '',
//    status       TEXT DEFAULT 'pending',
//    created_at   TIMESTAMPTZ DEFAULT NOW(),
//    updated_at   TIMESTAMPTZ DEFAULT NOW()
//  );
//  ALTER TABLE tasks ENABLE ROW LEVEL SECURITY;
//  CREATE POLICY "Users manage own tasks" ON tasks
//    USING (auth.uid() = user_id);
// ============================================================

import 'package:supabase_flutter/supabase_flutter.dart';
import '../data_provider.dart';
import '../provider_config.dart';
import '../../models/task.dart';

class SupabaseDataProvider implements DataProvider {
  static const _table = 'tasks';

  @override
  String get name => ProviderConfig.supabaseName;

  SupabaseClient get _client => Supabase.instance.client;

  /// Lève [ProviderFailureException] si la panne est simulée.
  void _checkFailure() {
    if (ProviderConfig().isFailureSimulated(name)) {
      throw ProviderFailureException(
        provider: name,
        message: 'Panne simulée sur le provider Supabase',
      );
    }
  }

  @override
  Future<void> createTask(Task task) async {
    _checkFailure();
    await _client.from(_table).insert({
      'id':          task.id,
      'user_id':     task.userId,
      'title':       task.title,
      'description': task.description,
      'status':      task.status.name,
      'created_at':  task.createdAt.toIso8601String(),
      'updated_at':  task.updatedAt.toIso8601String(),
    });
  }

  @override
  Future<void> updateTask(Task task) async {
    _checkFailure();
    await _client.from(_table).update({
      'title':       task.title,
      'description': task.description,
      'status':      task.status.name,
      'updated_at':  task.updatedAt.toIso8601String(),
    }).eq('id', task.id);
  }

  @override
  Future<void> deleteTask(String taskId) async {
    _checkFailure();
    await _client.from(_table).delete().eq('id', taskId);
  }

  @override
  Future<List<Task>> getTasks(String userId) async {
    _checkFailure();
    final response = await _client
        .from(_table)
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false);
    return (response as List<dynamic>)
        .map((row) => Task.fromMap({
              ...Map<String, dynamic>.from(row as Map),
              'is_synced': 1,
            }))
        .toList();
  }
}
