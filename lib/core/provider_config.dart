// ============================================================
//  provider_config.dart — Configuration des providers
// ============================================================
//
//  Persisté dans SharedPreferences.
//  Gère :
//   - L'ordre de priorité des providers (lecture en priorité)
//   - La simulation de pannes par provider (Feature 5)
// ============================================================

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class ProviderConfig {
  // ── Clés SharedPreferences ────────────────────────────────────────────────
  static const _orderKey   = 'provider_order';
  static const _failureKey = 'provider_failure_simulation';

  // ── Noms de providers ─────────────────────────────────────────────────────
  static const supabaseName = 'supabase';
  static const firebaseName = 'firebase';

  // ── Singleton ─────────────────────────────────────────────────────────────
  static final ProviderConfig _instance = ProviderConfig._();
  factory ProviderConfig() => _instance;
  ProviderConfig._();

  // ── État interne ─────────────────────────────────────────────────────────
  List<String> _order = [supabaseName, firebaseName];
  Map<String, bool> _failureSimulation = {
    supabaseName: false,
    firebaseName: false,
  };

  List<String> get order => List.unmodifiable(_order);
  Map<String, bool> get failureSimulation =>
      Map.unmodifiable(_failureSimulation);

  // ── Chargement depuis SharedPreferences ──────────────────────────────────

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();

    final orderJson = prefs.getString(_orderKey);
    if (orderJson != null) {
      _order = List<String>.from(jsonDecode(orderJson) as List);
    }

    final failureJson = prefs.getString(_failureKey);
    if (failureJson != null) {
      final decoded = Map<String, dynamic>.from(jsonDecode(failureJson) as Map);
      _failureSimulation = decoded.map((k, v) => MapEntry(k, v as bool));
    }
  }

  // ── Modification de l'ordre ───────────────────────────────────────────────

  /// Modifie l'ordre de priorité et persiste.
  /// Exemple : [firebaseName, supabaseName] → Firebase en premier.
  Future<void> setOrder(List<String> order) async {
    _order = List.of(order);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_orderKey, jsonEncode(order));
  }

  // ── Simulation de panne ───────────────────────────────────────────────────

  /// Active ou désactive la simulation de panne pour un provider.
  Future<void> setFailureSimulation(String provider, bool simulate) async {
    _failureSimulation = Map.of(_failureSimulation)..[provider] = simulate;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_failureKey, jsonEncode(_failureSimulation));
  }

  bool isFailureSimulated(String provider) =>
      _failureSimulation[provider] ?? false;
}
