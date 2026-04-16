// ============================================================
//  task.dart — Modèle de données pour une tâche
// ============================================================

import 'package:uuid/uuid.dart';

/// Statuts possibles d'une tâche.
enum TaskStatus { pending, inProgress, completed }

extension TaskStatusLabel on TaskStatus {
  String get label {
    switch (this) {
      case TaskStatus.pending:    return 'En attente';
      case TaskStatus.inProgress: return 'En cours';
      case TaskStatus.completed:  return 'Terminée';
    }
  }
}

/// Modèle représentant une tâche (shipment / livraison).
///
/// [isSynced] indique si la tâche a été synchronisée avec
/// au moins un provider distant.
class Task {
  final String id;
  final String userId;
  final String title;
  final String description;
  final TaskStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isSynced;

  Task({
    String? id,
    required this.userId,
    required this.title,
    this.description = '',
    this.status = TaskStatus.pending,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.isSynced = false,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  /// Sérialise vers une Map (SQLite ou Supabase/Firestore).
  Map<String, dynamic> toMap() => {
        'id': id,
        'user_id': userId,
        'title': title,
        'description': description,
        'status': status.name,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
        'is_synced': isSynced ? 1 : 0,
      };

  /// Désérialise depuis une Map.
  factory Task.fromMap(Map<String, dynamic> map) => Task(
        id: map['id'] as String,
        userId: map['user_id'] as String? ?? '',
        title: map['title'] as String,
        description: map['description'] as String? ?? '',
        status: TaskStatus.values.firstWhere(
          (s) => s.name == (map['status'] as String?),
          orElse: () => TaskStatus.pending,
        ),
        createdAt: map['created_at'] != null
            ? DateTime.parse(map['created_at'] as String)
            : null,
        updatedAt: map['updated_at'] != null
            ? DateTime.parse(map['updated_at'] as String)
            : null,
        isSynced: map['is_synced'] == 1 || map['is_synced'] == true,
      );

  Task copyWith({
    String? title,
    String? description,
    TaskStatus? status,
    bool? isSynced,
  }) =>
      Task(
        id: id,
        userId: userId,
        title: title ?? this.title,
        description: description ?? this.description,
        status: status ?? this.status,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
        isSynced: isSynced ?? this.isSynced,
      );
}
