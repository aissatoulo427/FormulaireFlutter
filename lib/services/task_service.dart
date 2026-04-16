// ============================================================
//  task_service.dart — CRUD tâches avec support offline
// ============================================================
//
//  Stratégie :
//   1. TOUJOURS écrire localement d'abord (SQLite → disponible offline).
//   2. Si en ligne → écrire aussi sur les providers distants.
//   3. Si hors ligne ou échec → mettre l'op en file d'attente (pending_ops).
//   4. SyncService replay les pending_ops quand la connexion revient.
// ============================================================

import 'package:connectivity_plus/connectivity_plus.dart';
import '../core/multi_provider_service.dart';
import '../models/task.dart';
import 'local_task_db.dart';
import 'error_reporter.dart';

class TaskService {
  // Singleton
  static final TaskService _instance = TaskService._();
  factory TaskService() => _instance;
  TaskService._();

  final _localDb      = LocalTaskDb();
  final _multiService = MultiProviderService();

  // ── Vérification de la connectivité ──────────────────────────────────────

  Future<bool> get _isOnline async {
    final results = await Connectivity().checkConnectivity();
    return results.isNotEmpty &&
        results.any((r) => r != ConnectivityResult.none);
  }

  // ── Lecture ───────────────────────────────────────────────────────────────

  /// Retourne les tâches depuis la base locale (toujours disponible).
  Future<List<Task>> getTasks(String userId) =>
      _localDb.getTasks(userId);

  /// Nombre d'opérations en attente de synchronisation.
  Future<int> pendingCount() => _localDb.pendingCount();

  // ── Création ─────────────────────────────────────────────────────────────

  Future<void> createTask(Task task) async {
    // 1. Sauvegarde locale (mode offline garanti)
    await _localDb.upsertTask(task);

    if (await _isOnline) {
      // 2. Envoi aux providers distants
      final result = await _multiService.createTask(task);
      if (result.anyOk) {
        await _localDb.markSynced(task.id);
      } else {
        // Tous les providers ont échoué → file d'attente
        await _localDb.enqueue(PendingOp(
          operation: PendingOperation.create,
          taskId: task.id,
          task: task,
        ));
        _logFailures(result, 'createTask');
      }
    } else {
      // Hors ligne → file d'attente
      await _localDb.enqueue(PendingOp(
        operation: PendingOperation.create,
        taskId: task.id,
        task: task,
      ));
    }
  }

  // ── Mise à jour ───────────────────────────────────────────────────────────

  Future<void> updateTask(Task task) async {
    await _localDb.upsertTask(task);

    if (await _isOnline) {
      final result = await _multiService.updateTask(task);
      if (result.anyOk) {
        await _localDb.markSynced(task.id);
      } else {
        await _localDb.enqueue(PendingOp(
          operation: PendingOperation.update,
          taskId: task.id,
          task: task,
        ));
        _logFailures(result, 'updateTask');
      }
    } else {
      await _localDb.enqueue(PendingOp(
        operation: PendingOperation.update,
        taskId: task.id,
        task: task,
      ));
    }
  }

  // ── Suppression ───────────────────────────────────────────────────────────

  Future<void> deleteTask(String taskId) async {
    await _localDb.deleteTask(taskId);

    if (await _isOnline) {
      final result = await _multiService.deleteTask(taskId);
      if (!result.anyOk) {
        await _localDb.enqueue(PendingOp(
          operation: PendingOperation.delete,
          taskId: taskId,
        ));
        _logFailures(result, 'deleteTask');
      }
    } else {
      await _localDb.enqueue(PendingOp(
        operation: PendingOperation.delete,
        taskId: taskId,
      ));
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  void _logFailures(MultiResult result, String action) {
    for (final f in result.failures) {
      ErrorReporter.captureMessage(
        '[$action] Provider ${f.provider} en échec: ${f.error}',
        level: f.isSimulated ? ErrorLevel.warning : ErrorLevel.error,
      );
    }
  }
}
