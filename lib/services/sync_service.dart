// ============================================================
//  sync_service.dart — Synchronisation automatique (Feature 4 & 5)
// ============================================================
//
//  - Écoute les changements de connectivité.
//  - Dès qu'une connexion est détectée, rejoue les opérations
//    en attente (pending_ops) contre MultiProviderService.
//  - Gère les pannes provider (simulées ou réelles) :
//    opérations en échec → retry_count incrémenté.
//  - Rapporte chaque erreur à Sentry via ErrorReporter.
// ============================================================

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import '../core/multi_provider_service.dart';
import '../core/data_provider.dart';
import 'local_task_db.dart';
import 'error_reporter.dart';

/// États possibles de la synchronisation.
enum SyncStatus { idle, syncing, synced, failed }

class SyncService {
  // Singleton
  static final SyncService _instance = SyncService._();
  factory SyncService() => _instance;
  SyncService._();

  final _localDb      = LocalTaskDb();
  final _multiService = MultiProviderService();

  SyncStatus _status = SyncStatus.idle;
  SyncStatus get status => _status;

  /// Appelé à chaque changement de statut.
  ValueChanged<SyncStatus>? onStatusChanged;

  bool _listening = false;

  // ── Démarrage de l'écoute de connectivité ─────────────────────────────────

  void startListening() {
    if (_listening) return;
    _listening = true;

    Connectivity().onConnectivityChanged.listen(
      (List<ConnectivityResult> results) {
        final isOnline =
            results.isNotEmpty && results.any((r) => r != ConnectivityResult.none);
        if (isOnline) {
          debugPrint('[SyncService] Connexion détectée → synchronisation...');
          syncPendingOperations();
        }
      },
    );
  }

  // ── Synchronisation ───────────────────────────────────────────────────────

  Future<void> syncPendingOperations() async {
    final ops = await _localDb.getPendingOps();
    if (ops.isEmpty) {
      _setStatus(SyncStatus.idle);
      return;
    }

    _setStatus(SyncStatus.syncing);
    int ok = 0;
    int failed = 0;

    for (final op in ops) {
      try {
        MultiResult? result;

        switch (op.operation) {
          case PendingOperation.create:
            if (op.task != null) result = await _multiService.createTask(op.task!);
          case PendingOperation.update:
            if (op.task != null) result = await _multiService.updateTask(op.task!);
          case PendingOperation.delete:
            result = await _multiService.deleteTask(op.taskId);
        }

        if (result != null && result.anyOk) {
          await _localDb.deletePendingOp(op.id!);
          if (op.operation != PendingOperation.delete) {
            await _localDb.markSynced(op.taskId);
          }
          ok++;

          // Signale les providers en échec (simulé ou non)
          for (final failure in result.failures) {
            final msg = failure.isSimulated
                ? '[Sync] Panne simulée sur ${failure.provider}'
                : '[Sync] Échec sur ${failure.provider}: ${failure.error}';
            ErrorReporter.captureMessage(
              msg,
              level: failure.isSimulated ? ErrorLevel.warning : ErrorLevel.error,
            );
          }
        } else {
          // Tous les providers ont échoué
          await _localDb.incrementRetry(op.id!);
          failed++;
          ErrorReporter.captureMessage(
            '[Sync] Opération ${op.operation.name} échouée sur tous les providers',
            level: ErrorLevel.error,
          );
        }
      } on ProviderFailureException catch (e, stack) {
        ErrorReporter.captureException(e, stack, extras: {
          'provider': e.provider,
          'op': op.operation.name,
          'task_id': op.taskId,
        });
        await _localDb.incrementRetry(op.id!);
        failed++;
      } catch (e, stack) {
        ErrorReporter.captureException(e, stack, extras: {
          'op_id': op.id.toString(),
          'op': op.operation.name,
        });
        await _localDb.incrementRetry(op.id!);
        failed++;
      }
    }

    debugPrint('[SyncService] Terminé : $ok réussies, $failed en échec');
    _setStatus(failed == 0 ? SyncStatus.synced : SyncStatus.failed);
  }

  void _setStatus(SyncStatus s) {
    _status = s;
    onStatusChanged?.call(s);
  }
}
