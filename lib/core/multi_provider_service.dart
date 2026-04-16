// ============================================================
//  multi_provider_service.dart — Fan-out vers tous les providers
// ============================================================
//
//  Stratégies :
//   - ÉCRITURE : envoyée simultanément à TOUS les providers
//     (peu importe l'ordre). Si un provider échoue, l'erreur
//     est loggée mais les autres continuent.
//   - LECTURE  : retournée par le PREMIER provider disponible
//     dans l'ordre de priorité configuré (Feature 3).
//
//  L'ordre est modifiable sans toucher ce fichier :
//  il suffit de changer ProviderConfig.
// ============================================================

import '../models/task.dart';
import 'data_provider.dart';
import 'provider_config.dart';
import 'providers/supabase_data_provider.dart';
import 'providers/firebase_data_provider.dart';
import '../services/error_reporter.dart';

// ── Résultats ─────────────────────────────────────────────────────────────────

/// Résultat d'une opération sur un seul provider.
class ProviderOpResult {
  final String provider;
  final bool success;
  final String? error;
  final bool isSimulated;

  const ProviderOpResult._({
    required this.provider,
    required this.success,
    this.error,
    this.isSimulated = false,
  });

  factory ProviderOpResult.ok(String provider) =>
      ProviderOpResult._(provider: provider, success: true);

  factory ProviderOpResult.fail(String provider, String error,
          {bool isSimulated = false}) =>
      ProviderOpResult._(
          provider: provider,
          success: false,
          error: error,
          isSimulated: isSimulated);

  @override
  String toString() =>
      success ? '$provider: ✓' : '$provider: ✗ $error';
}

/// Résultat agrégé d'une opération fan-out.
class MultiResult {
  final Map<String, ProviderOpResult> results;

  MultiResult(this.results);

  bool get allOk  => results.values.every((r) => r.success);
  bool get anyOk  => results.values.any((r) => r.success);

  List<ProviderOpResult> get failures =>
      results.values.where((r) => !r.success).toList();

  @override
  String toString() => results.values.join(', ');
}

// ── Service ───────────────────────────────────────────────────────────────────

class MultiProviderService {
  // Singleton
  static final MultiProviderService _instance = MultiProviderService._();
  factory MultiProviderService() => _instance;
  MultiProviderService._();

  final _supabase = SupabaseDataProvider();
  final _firebase = FirebaseDataProvider();
  final _config   = ProviderConfig();

  /// Providers dans l'ordre de priorité configuré.
  List<DataProvider> get _ordered {
    final map = <String, DataProvider>{
      ProviderConfig.supabaseName: _supabase,
      ProviderConfig.firebaseName: _firebase,
    };
    return _config.order
        .map((n) => map[n])
        .whereType<DataProvider>()
        .toList();
  }

  // ── Écritures → simultanées sur TOUS les providers ───────────────────────

  Future<MultiResult> createTask(Task task) =>
      _fanOut((p) => p.createTask(task));

  Future<MultiResult> updateTask(Task task) =>
      _fanOut((p) => p.updateTask(task));

  Future<MultiResult> deleteTask(String taskId) =>
      _fanOut((p) => p.deleteTask(taskId));

  // ── Lecture → premier provider disponible ────────────────────────────────

  Future<List<Task>> getTasks(String userId) async {
    for (final provider in _ordered) {
      try {
        return await provider.getTasks(userId);
      } on ProviderFailureException catch (e, stack) {
        ErrorReporter.captureException(e, stack, extras: {
          'provider': provider.name,
          'action': 'getTasks',
          'simulated': '${e.message.contains("simulée")}',
        });
        // Essaie le provider suivant
      } catch (e, stack) {
        ErrorReporter.captureException(e, stack, extras: {
          'provider': provider.name,
          'action': 'getTasks',
        });
        // Essaie le provider suivant
      }
    }
    return [];
  }

  // ── Fan-out interne ───────────────────────────────────────────────────────

  Future<MultiResult> _fanOut(
      Future<void> Function(DataProvider) action) async {
    final results = <String, ProviderOpResult>{};

    await Future.wait(_ordered.map((provider) async {
      try {
        await action(provider);
        results[provider.name] = ProviderOpResult.ok(provider.name);
      } on ProviderFailureException catch (e, stack) {
        final isSimulated = e.message.contains('simulée');
        ErrorReporter.captureException(e, stack, extras: {
          'provider': provider.name,
          'simulated': '$isSimulated',
        });
        results[provider.name] = ProviderOpResult.fail(
          provider.name,
          e.message,
          isSimulated: isSimulated,
        );
      } catch (e, stack) {
        ErrorReporter.captureException(e, stack, extras: {
          'provider': provider.name,
        });
        results[provider.name] =
            ProviderOpResult.fail(provider.name, e.toString());
      }
    }));

    return MultiResult(results);
  }
}
