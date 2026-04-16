// ============================================================
//  data_provider.dart — Interface abstraite pour les providers
// ============================================================

import '../models/task.dart';

/// Exception levée quand un provider simule une panne.
/// Utilisée par [SupabaseDataProvider] et [FirebaseDataProvider].
class ProviderFailureException implements Exception {
  final String provider;
  final String message;

  const ProviderFailureException({
    required this.provider,
    required this.message,
  });

  @override
  String toString() => 'ProviderFailureException[$provider]: $message';
}

/// Contrat commun à tout provider de données de tâches.
///
/// Permet de switcher ou d'ajouter des providers sans toucher
/// au reste du code : il suffit d'implémenter cette interface.
abstract class DataProvider {
  /// Identifiant unique du provider (ex: 'supabase', 'firebase').
  String get name;

  Future<void> createTask(Task task);
  Future<void> updateTask(Task task);
  Future<void> deleteTask(String taskId);
  Future<List<Task>> getTasks(String userId);
}
