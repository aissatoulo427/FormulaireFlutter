// ============================================================
//  settings_page.dart — Configuration des providers (Features 3 & 5)
// ============================================================
//
//  Permet de :
//   - Modifier l'ordre de priorité des providers (drag & drop)
//   - Activer/désactiver la simulation de panne par provider
//   - Voir l'état de disponibilité (Firebase configuré ou non)
// ============================================================

import 'package:flutter/material.dart';
import '../core/provider_config.dart';
import '../core/providers/firebase_data_provider.dart';
import '../services/sync_service.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _config      = ProviderConfig();
  final _syncService = SyncService();

  late List<String> _order;
  late Map<String, bool> _failures;

  @override
  void initState() {
    super.initState();
    _order    = List.of(_config.order);
    _failures = Map.of(_config.failureSimulation);
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment.topCenter,
          radius: 1.0,
          colors: [Color(0xFFFFD89B), Color(0xFFFFF3E0), Colors.white],
          stops: [0.0, 0.5, 1.0],
        ),
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Paramètres',
                style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Colors.black87),
              ),
              const SizedBox(height: 24),

              // ── Ordre des providers ──────────────────────────────────
              _sectionTitle('Ordre des providers'),
              const SizedBox(height: 6),
              const Text(
                'Glissez pour modifier la priorité de lecture. '
                'Les écritures sont toujours envoyées aux deux.',
                style: TextStyle(fontSize: 13, color: Colors.black45),
              ),
              const SizedBox(height: 12),
              _buildProviderOrderList(),

              const SizedBox(height: 28),

              // ── Simulation de pannes ─────────────────────────────────
              _sectionTitle('Simulation de pannes'),
              const SizedBox(height: 6),
              const Text(
                'Activez pour simuler une panne sur un provider '
                'lors de la prochaine synchronisation.',
                style: TextStyle(fontSize: 13, color: Colors.black45),
              ),
              const SizedBox(height: 12),
              _buildFailureToggles(),

              const SizedBox(height: 28),

              // ── Sync manuelle ────────────────────────────────────────
              _sectionTitle('Synchronisation'),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.sync_rounded),
                  label: const Text('Forcer la synchronisation'),
                  onPressed: () async {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Synchronisation en cours…'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                    final messenger = ScaffoldMessenger.of(context);
                    await _syncService.syncPendingOperations();
                    if (!mounted) return;
                    final msg = _syncService.status == SyncStatus.synced
                        ? 'Synchronisation réussie !'
                        : 'Synchronisation partielle — voir logs';
                    messenger.showSnackBar(SnackBar(content: Text(msg)));
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFB347),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),

              const SizedBox(height: 28),

              // ── Firebase ─────────────────────────────────────────────
              _buildFirebaseStatus(),
            ],
          ),
        ),
      ),
    );
  }

  // ── Ordre des providers (drag & drop) ─────────────────────────────────────

  Widget _buildProviderOrderList() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black12, width: 1.2),
      ),
      child: ReorderableListView(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        onReorder: (oldIndex, newIndex) async {
          if (newIndex > oldIndex) newIndex--;
          final item = _order.removeAt(oldIndex);
          _order.insert(newIndex, item);
          setState(() {});
          await _config.setOrder(_order);
        },
        children: _order.asMap().entries.map((e) {
          final name = e.value;
          return ListTile(
            key: ValueKey(name),
            leading: _providerIcon(name),
            title: Text(
              _providerLabel(name),
              style: const TextStyle(
                  fontWeight: FontWeight.w600, fontSize: 15),
            ),
            subtitle: Text(
              e.key == 0 ? 'Priorité 1 (lecture en premier)' : 'Priorité ${e.key + 1}',
              style: const TextStyle(fontSize: 12, color: Colors.black38),
            ),
            trailing: const Icon(Icons.drag_handle_rounded,
                color: Colors.black26),
          );
        }).toList(),
      ),
    );
  }

  // ── Simulation de pannes ──────────────────────────────────────────────────

  Widget _buildFailureToggles() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black12, width: 1.2),
      ),
      child: Column(
        children: [
          ProviderConfig.supabaseName,
          ProviderConfig.firebaseName,
        ].map((name) {
          final isEnabled = _failures[name] ?? false;
          return SwitchListTile(
            value: isEnabled,
            activeThumbColor: Colors.red,
            secondary: _providerIcon(name),
            title: Text(
              _providerLabel(name),
              style: const TextStyle(
                  fontWeight: FontWeight.w600, fontSize: 15),
            ),
            subtitle: Text(
              isEnabled ? '⚠️ Panne simulée ACTIVE' : 'Normal',
              style: TextStyle(
                fontSize: 12,
                color: isEnabled ? Colors.red : Colors.black38,
              ),
            ),
            onChanged: (v) async {
              setState(() => _failures[name] = v);
              await _config.setFailureSimulation(name, v);
              if (mounted) {
                final label = _providerLabel(name);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(v
                        ? 'Panne simulée activée sur $label'
                        : 'Panne simulée désactivée sur $label'),
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            },
          );
        }).toList(),
      ),
    );
  }

  // ── Statut Firebase ───────────────────────────────────────────────────────

  Widget _buildFirebaseStatus() {
    final available = FirebaseDataProvider.available;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: available ? Colors.green.shade50 : Colors.orange.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: available ? Colors.green.shade200 : Colors.orange.shade200,
        ),
      ),
      child: Row(
        children: [
          Icon(
            available ? Icons.check_circle_rounded : Icons.warning_amber_rounded,
            color: available ? Colors.green : Colors.orange,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  available ? 'Firebase connecté' : 'Firebase non configuré',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text(
                  available
                      ? 'Toutes les écritures sont envoyées à Firestore.'
                      : 'Ajoutez google-services.json et lancez '
                        'flutterfire configure.',
                  style:
                      const TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  Widget _sectionTitle(String title) => Text(
        title,
        style: const TextStyle(
            fontSize: 17, fontWeight: FontWeight.w700, color: Colors.black87),
      );

  Widget _providerIcon(String name) {
    if (name == ProviderConfig.supabaseName) {
      return const CircleAvatar(
        radius: 18,
        backgroundColor: Color(0xFF3ECF8E),
        child: Text('S',
            style:
                TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      );
    }
    return const CircleAvatar(
      radius: 18,
      backgroundColor: Color(0xFFFF6D00),
      child: Text('F',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
    );
  }

  String _providerLabel(String name) =>
      name == ProviderConfig.supabaseName ? 'Supabase' : 'Firebase';
}
