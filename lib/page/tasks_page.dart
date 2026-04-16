// ============================================================
//  tasks_page.dart — CRUD tâches avec indicateur offline/sync
// ============================================================

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../models/task.dart';
import '../services/task_service.dart';
import '../services/sync_service.dart';
import '../services/error_reporter.dart';

class TasksPage extends StatefulWidget {
  const TasksPage({super.key});

  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  final _taskService  = TaskService();
  final _syncService  = SyncService();
  final _scrollCtrl   = ScrollController();

  static const _pageSize = 10;

  // StreamSubscription conservé pour être annulé dans dispose()
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  List<Task> _tasks        = [];
  bool _loading            = true;
  bool _loadingMore        = false;
  bool _hasMore            = true;
  bool _isOnline           = true;
  int  _pendingCount       = 0;
  SyncStatus _syncStatus   = SyncStatus.idle;

  String get _userId =>
      Supabase.instance.client.auth.currentUser?.id ?? '';

  @override
  void initState() {
    super.initState();
    _syncService.onStatusChanged = (s) {
      if (!mounted) return;
      setState(() => _syncStatus = s);
      if (s == SyncStatus.synced) _refreshTasks();
    };
    _checkConnectivity();
    _refreshTasks();

    // Scroll : charge plus de tâches quand on atteint le bas
    _scrollCtrl.addListener(() {
      if (_scrollCtrl.position.pixels >=
              _scrollCtrl.position.maxScrollExtent - 100 &&
          !_loadingMore &&
          _hasMore) {
        _loadMoreTasks();
      }
    });

    // Stocke la subscription pour pouvoir l'annuler dans dispose()
    _connectivitySub = Connectivity().onConnectivityChanged.listen((results) {
      if (!mounted) return;
      final online = results.isNotEmpty &&
          results.any((r) => r != ConnectivityResult.none);
      setState(() => _isOnline = online);
    });
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    _scrollCtrl.dispose();
    _syncService.onStatusChanged = null;
    super.dispose();
  }

  Future<void> _checkConnectivity() async {
    final results = await Connectivity().checkConnectivity();
    final online = results.isNotEmpty &&
        results.any((r) => r != ConnectivityResult.none);
    if (mounted) setState(() => _isOnline = online);
  }

  /// Recharge depuis le début (pull-to-refresh ou après sync)
  Future<void> _refreshTasks() async {
    setState(() {
      _loading = true;
      _hasMore = true;
      _tasks   = [];
    });
    try {
      final allTasks = await _taskService.getTasks(_userId);
      final count    = await _taskService.pendingCount();
      if (mounted) {
        setState(() {
          _tasks        = allTasks.take(_pageSize).toList();
          _hasMore      = allTasks.length > _pageSize;
          _pendingCount = count;
          _loading      = false;
        });
      }
    } catch (e, stack) {
      ErrorReporter.captureException(e, stack, extras: {'action': 'loadTasks'});
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Charge la page suivante quand on atteint le bas de la liste
  Future<void> _loadMoreTasks() async {
    if (_loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    try {
      final allTasks = await _taskService.getTasks(_userId);
      final nextPage = allTasks.skip(_tasks.length).take(_pageSize).toList();
      if (mounted) {
        setState(() {
          _tasks.addAll(nextPage);
          _hasMore      = _tasks.length < allTasks.length;
          _loadingMore  = false;
        });
      }
    } catch (e, stack) {
      ErrorReporter.captureException(e, stack, extras: {'action': 'loadMoreTasks'});
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  // Alias pour garder la compatibilité avec les appels existants
  Future<void> _loadTasks() => _refreshTasks();

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.topCenter,
            radius: 1.0,
            colors: [Color(0xFFFFD89B), Color(0xFFFFF3E0), Colors.white],
            stops: [0.0, 0.5, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              _buildStatusBar(),
              Expanded(child: _buildBody()),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFFFFB347),
        foregroundColor: Colors.white,
        onPressed: () => _showTaskDialog(),
        child: const Icon(Icons.add_rounded),
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Mes Tâches',
            style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: Colors.black87),
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.black45),
            onPressed: _loadTasks,
          ),
        ],
      ),
    );
  }

  // ── Barre de statut (online / sync) ──────────────────────────────────────

  Widget _buildStatusBar() {
    if (_isOnline && _pendingCount == 0 && _syncStatus == SyncStatus.idle) {
      return const SizedBox.shrink();
    }

    Color bgColor;
    IconData icon;
    String text;

    if (!_isOnline) {
      bgColor = Colors.orange.shade100;
      icon    = Icons.cloud_off_rounded;
      text    = 'Mode hors ligne — $_pendingCount op. en attente';
    } else if (_syncStatus == SyncStatus.syncing) {
      bgColor = Colors.blue.shade50;
      icon    = Icons.sync_rounded;
      text    = 'Synchronisation en cours…';
    } else if (_syncStatus == SyncStatus.failed) {
      bgColor = Colors.red.shade50;
      icon    = Icons.sync_problem_rounded;
      text    = '$_pendingCount op. en échec — Retry au prochain retour réseau';
    } else if (_pendingCount > 0) {
      bgColor = Colors.amber.shade50;
      icon    = Icons.pending_rounded;
      text    = '$_pendingCount opération(s) en attente de sync';
    } else {
      bgColor = Colors.green.shade50;
      icon    = Icons.check_circle_rounded;
      text    = 'Synchronisé';
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: bgColor.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.black54),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                style: const TextStyle(fontSize: 13, color: Colors.black54)),
          ),
          if (!_isOnline && _pendingCount > 0)
            GestureDetector(
              onTap: () async {
                await _syncService.syncPendingOperations();
                _loadTasks();
              },
              child: const Text('Réessayer',
                  style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFFFFB347),
                      fontWeight: FontWeight.w600)),
            ),
        ],
      ),
    );
  }

  // ── Corps ─────────────────────────────────────────────────────────────────

  Widget _buildBody() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(
            color: Color(0xFFFFB347), strokeWidth: 2.5),
      );
    }

    if (_tasks.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.task_alt_rounded,
                size: 64, color: Colors.black.withValues(alpha: 0.15)),
            const SizedBox(height: 16),
            const Text('Aucune tâche',
                style: TextStyle(
                    fontSize: 16,
                    color: Colors.black38,
                    fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            const Text('Appuyez sur + pour créer',
                style: TextStyle(fontSize: 13, color: Colors.black26)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: const Color(0xFFFFB347),
      onRefresh: _refreshTasks,
      child: ListView.separated(
        controller: _scrollCtrl,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
        // +1 pour l'indicateur de chargement en bas
        itemCount: _tasks.length + (_hasMore ? 1 : 0),
        separatorBuilder: (context, index) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          // Dernier item = spinner si plus de données à charger
          if (i == _tasks.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: CircularProgressIndicator(
                    color: Color(0xFFFFB347), strokeWidth: 2.5),
              ),
            );
          }
          return _TaskCard(
            task: _tasks[i],
            onEdit: () => _showTaskDialog(task: _tasks[i]),
            onDelete: () => _deleteTask(_tasks[i]),
            onStatusChange: (status) => _changeStatus(_tasks[i], status),
          );
        },
      ),
    );
  }

  // ── Actions ───────────────────────────────────────────────────────────────

  void _showTaskDialog({Task? task}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => _TaskFormSheet(
        task: task,
        userId: _userId,
        onSave: (t) async {
          Navigator.pop(ctx);
          if (task == null) {
            await _taskService.createTask(t);
          } else {
            await _taskService.updateTask(t);
          }
          await _loadTasks();
        },
      ),
    );
  }

  Future<void> _deleteTask(Task task) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer la tâche'),
        content: Text('Supprimer « ${task.title} » ?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Supprimer',
                  style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm == true) {
      await _taskService.deleteTask(task.id);
      await _loadTasks();
    }
  }

  Future<void> _changeStatus(Task task, TaskStatus status) async {
    final updated = task.copyWith(status: status);
    await _taskService.updateTask(updated);
    await _loadTasks();
  }
}

// ── Carte de tâche ────────────────────────────────────────────────────────────

class _TaskCard extends StatelessWidget {
  final Task task;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<TaskStatus> onStatusChange;

  const _TaskCard({
    required this.task,
    required this.onEdit,
    required this.onDelete,
    required this.onStatusChange,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(task.status);

    return Dismissible(
      key: Key(task.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: Colors.red.shade100,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_rounded, color: Colors.red),
      ),
      confirmDismiss: (_) async {
        onDelete();
        return false; // L'UI est gérée dans _deleteTask
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.black12, width: 1.2),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 4)),
          ],
        ),
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: Container(
            width: 10,
            decoration: BoxDecoration(
              color: statusColor,
              borderRadius: BorderRadius.circular(5),
            ),
          ),
          title: Text(
            task.title,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 15,
              color: Colors.black87,
              decoration: task.status == TaskStatus.completed
                  ? TextDecoration.lineThrough
                  : null,
            ),
          ),
          subtitle: task.description.isNotEmpty
              ? Text(task.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: Colors.black45))
              : null,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Indicateur sync
              Icon(
                task.isSynced
                    ? Icons.cloud_done_rounded
                    : Icons.cloud_off_outlined,
                size: 16,
                color: task.isSynced ? Colors.green : Colors.orange,
              ),
              const SizedBox(width: 4),
              // Menu
              PopupMenuButton<TaskStatus>(
                icon: const Icon(Icons.more_vert_rounded,
                    size: 20, color: Colors.black45),
                onSelected: onStatusChange,
                itemBuilder: (_) => TaskStatus.values
                    .map((s) => PopupMenuItem(
                          value: s,
                          child: Text(s.label,
                              style: TextStyle(
                                  fontWeight: task.status == s
                                      ? FontWeight.bold
                                      : FontWeight.normal)),
                        ))
                    .toList(),
              ),
              IconButton(
                icon: const Icon(Icons.edit_outlined,
                    size: 18, color: Colors.black38),
                onPressed: onEdit,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _statusColor(TaskStatus s) {
    switch (s) {
      case TaskStatus.pending:    return Colors.orange;
      case TaskStatus.inProgress: return Colors.blue;
      case TaskStatus.completed:  return Colors.green;
    }
  }
}

// ── Formulaire de tâche (BottomSheet) ─────────────────────────────────────────

class _TaskFormSheet extends StatefulWidget {
  final Task? task;
  final String userId;
  final Future<void> Function(Task) onSave;

  const _TaskFormSheet({
    required this.task,
    required this.userId,
    required this.onSave,
  });

  @override
  State<_TaskFormSheet> createState() => _TaskFormSheetState();
}

class _TaskFormSheetState extends State<_TaskFormSheet> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  late TaskStatus _status;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.task?.title ?? '');
    _descCtrl  = TextEditingController(text: widget.task?.description ?? '');
    _status    = widget.task?.status ?? TaskStatus.pending;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.task != null;
    return Padding(
      padding: EdgeInsets.only(
        left: 24, right: 24, top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isEdit ? 'Modifier la tâche' : 'Nouvelle tâche',
            style: const TextStyle(
                fontSize: 20, fontWeight: FontWeight.w800, color: Colors.black87),
          ),
          const SizedBox(height: 20),

          // Titre
          TextField(
            controller: _titleCtrl,
            decoration: InputDecoration(
              labelText: 'Titre *',
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12)),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: Color(0xFFFFB347), width: 2),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Description
          TextField(
            controller: _descCtrl,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: 'Description (optionnel)',
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12)),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: Color(0xFFFFB347), width: 2),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Statut
          DropdownButtonFormField<TaskStatus>(
            initialValue: _status,
            decoration: InputDecoration(
              labelText: 'Statut',
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            items: TaskStatus.values
                .map((s) =>
                    DropdownMenuItem(value: s, child: Text(s.label)))
                .toList(),
            onChanged: (s) => setState(() => _status = s ?? _status),
          ),
          const SizedBox(height: 20),

          // Bouton Enregistrer
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _saving ? null : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFB347),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2.5),
                    )
                  : Text(isEdit ? 'Mettre à jour' : 'Créer la tâche',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Le titre est requis')),
      );
      return;
    }

    setState(() => _saving = true);
    final task = widget.task == null
        ? Task(
            userId: widget.userId,
            title: title,
            description: _descCtrl.text.trim(),
            status: _status,
          )
        : widget.task!.copyWith(
            title: title,
            description: _descCtrl.text.trim(),
            status: _status,
          );

    await widget.onSave(task);
  }
}
