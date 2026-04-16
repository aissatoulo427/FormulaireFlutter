// ============================================================
//  auth_service.dart — Service d'authentification
// ============================================================
//
//  Centralise toute la logique Supabase Auth :
//  - Connexion email / mot de passe
//  - Connexion Google (OAuth)
//  - Inscription
//  - Déconnexion
//  - Réinitialisation du mot de passe
// ============================================================

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../repository/auth_service_interface.dart';

class AuthService implements AuthServiceInterface {
  final _supabase = Supabase.instance.client;

  // ── Getters sur l'utilisateur connecté ──────────────────────────────────

  /// Utilisateur Supabase actuellement connecté (null si déconnecté)
  User? get currentUser => _supabase.auth.currentUser;

  /// Nom affiché : full_name des métadonnées, sinon partie locale de l'email
  String get displayName =>
      currentUser?.userMetadata?['full_name'] ??
      currentUser?.email?.split('@').first ??
      'User';

  /// Email de l'utilisateur connecté
  String get email => currentUser?.email ?? '';

  /// Initiale du nom pour l'avatar circulaire
  String get initial =>
      displayName.isNotEmpty ? displayName[0].toUpperCase() : 'U';

  /// Rôle de l'utilisateur connecté ('admin' ou 'user')
  String get role =>
      currentUser?.userMetadata?['role'] as String? ?? 'user';

  /// Vrai si l'utilisateur connecté est administrateur
  bool get isAdmin => role == 'admin';

  // ── Connexion email / mot de passe ───────────────────────────────────────

  /// Lance une connexion Supabase avec email et mot de passe.
  ///
  /// Lance une [AuthException] si les credentials sont invalides.
  Future<void> signInWithEmail(String email, String password) async {
    await _supabase.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  // ── Connexion Google ─────────────────────────────────────────────────────

  /// Lance le flux OAuth Google puis authentifie auprès de Supabase.
  ///
  /// Retourne false si l'utilisateur a fermé la fenêtre Google sans choisir.
  /// Lance une [AuthException] en cas d'erreur Supabase.
  Future<bool> signInWithGoogle() async {
    final googleWebClientId = dotenv.env['GOOGLE_WEB_CLIENT_ID'] ?? '';
    final googleSignIn = GoogleSignIn(serverClientId: googleWebClientId);
    final googleUser = await googleSignIn.signIn();

    if (googleUser == null) return false; // Annulé par l'utilisateur

    final googleAuth = await googleUser.authentication;
    final idToken = googleAuth.idToken;
    if (idToken == null) throw Exception('Impossible de récupérer le token Google.');

    await _supabase.auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
      accessToken: googleAuth.accessToken,
    );

    return true;
  }

  // ── Inscription ──────────────────────────────────────────────────────────

  /// Crée un nouveau compte Supabase.
  ///
  /// [data] est stocké dans raw_user_meta_data et recopié dans la table
  /// profiles via le trigger SQL on_auth_user_created.
  ///
  /// Lance une [AuthException] si l'email est déjà utilisé ou si la
  /// limite d'envoi d'emails est atteinte.
  Future<void> signUp({
    required String email,
    required String password,
    required Map<String, dynamic> data,
  }) async {
    await _supabase.auth.signUp(
      email: email.trim(),
      password: password,
      data: data,
    );
  }

  // ── Déconnexion ──────────────────────────────────────────────────────────

  /// Invalide la session Supabase et déconnecte l'utilisateur.
  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }

  // ── Modification du profil ───────────────────────────────────────────────

  /// Met à jour les métadonnées du profil dans Supabase Auth.
  Future<void> updateProfile({
    required String fullName,
    required String phone,
    required String address,
    required String country,
    required String state,
  }) async {
    await _supabase.auth.updateUser(
      UserAttributes(
        data: {
          'full_name': fullName.trim(),
          'phone':     phone.trim(),
          'address':   address.trim(),
          'country':   country,
          'state':     state,
        },
      ),
    );
  }

  // ── Réinitialisation du mot de passe ─────────────────────────────────────

  /// Envoie un email contenant un lien de réinitialisation.
  ///
  /// L'email est envoyé même si aucun compte n'existe pour cette adresse
  /// (comportement sécurisé anti-énumération de Supabase).
  Future<void> sendPasswordResetEmail(String email) async {
    await _supabase.auth.resetPasswordForEmail(email.trim());
  }
}
