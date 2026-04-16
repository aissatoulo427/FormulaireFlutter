// ============================================================
//  firebase_data_provider.dart — Provider Firebase (Firestore)
// ============================================================
//
//  PRÉREQUIS pour activer Firebase :
//  1. Créer un projet sur https://console.firebase.google.com
//  2. Ajouter une app Android au projet
//  3. Télécharger google-services.json → android/app/
//  4. Lancer : flutterfire configure
//     (installe firebase_options.dart automatiquement)
//  5. Dans Firestore, créer une collection "tasks"
//
//  Sans configuration, Firebase est désactivé automatiquement
//  et toutes les opérations reviennent sur Supabase.
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import '../data_provider.dart';
import '../provider_config.dart';
import '../../models/task.dart';

class FirebaseDataProvider implements DataProvider {
  static const _collection = 'tdflutter';

  // ── Disponibilité ─────────────────────────────────────────────────────────

  /// Mis à true dans main() si Firebase.initializeApp() réussit.
  static bool available = false;

  @override
  String get name => ProviderConfig.firebaseName;

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  void _checkAvailable() {
    if (!available) {
      throw ProviderFailureException(
        provider: name,
        message: 'Firebase non configuré (google-services.json manquant)',
      );
    }
  }

  /// Lève [ProviderFailureException] si la panne est simulée.
  void _checkFailure() {
    _checkAvailable();
    if (ProviderConfig().isFailureSimulated(name)) {
      throw ProviderFailureException(
        provider: name,
        message: 'Panne simulée sur le provider Firebase',
      );
    }
  }

  @override
  Future<void> createTask(Task task) async {
    _checkFailure();
    await _db.collection(_collection).doc(task.id).set({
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
    await _db.collection(_collection).doc(task.id).update({
      'title':       task.title,
      'description': task.description,
      'status':      task.status.name,
      'updated_at':  task.updatedAt.toIso8601String(),
    });
  }

  @override
  Future<void> deleteTask(String taskId) async {
    _checkFailure();
    await _db.collection(_collection).doc(taskId).delete();
  }

  @override
  Future<List<Task>> getTasks(String userId) async {
    _checkFailure();
    final snapshot = await _db
        .collection(_collection)
        .where('user_id', isEqualTo: userId)
        .orderBy('created_at', descending: true)
        .get();
    return snapshot.docs
        .map((doc) => Task.fromMap({...doc.data(), 'is_synced': 1}))
        .toList();
  }
}
