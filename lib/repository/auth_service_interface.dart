// ============================================================
//  auth_service_interface.dart — Contrat du service d'auth
// ============================================================

import 'package:supabase_flutter/supabase_flutter.dart';

abstract class AuthServiceInterface {
  // ── Getters utilisateur ──────────────────────────────────────────────────
  User?   get currentUser;
  String  get displayName;
  String  get email;
  String  get initial;

  // ── Authentification ─────────────────────────────────────────────────────
  Future<void> signInWithEmail(String email, String password);
  Future<bool> signInWithGoogle();

  // ── Inscription ──────────────────────────────────────────────────────────
  Future<void> signUp({
    required String email,
    required String password,
    required Map<String, dynamic> data,
  });

  // ── Déconnexion ──────────────────────────────────────────────────────────
  Future<void> signOut();

  // ── Modification du profil ───────────────────────────────────────────────
  Future<void> updateProfile({
    required String fullName,
    required String phone,
    required String address,
    required String country,
    required String state,
  });

  // ── Réinitialisation du mot de passe ─────────────────────────────────────
  Future<void> sendPasswordResetEmail(String email);
}
