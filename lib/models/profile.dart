// ============================================================
//  profile.dart — Modèle du profil utilisateur
// ============================================================

class Profile {
  final String fullName;
  final String email;
  final String phone;
  final String country;
  final String state;
  final String address;
  final String role; // 'admin' ou 'user'

  const Profile({
    required this.fullName,
    required this.email,
    required this.phone,
    required this.country,
    required this.state,
    required this.address,
    this.role = 'user',
  });

  bool get isAdmin => role == 'admin';

  /// Construit un Profile depuis les métadonnées Supabase.
  factory Profile.fromMetadata(Map<String, dynamic> meta, String email) {
    return Profile(
      fullName: (meta['full_name'] as String?) ?? '',
      email:    email,
      phone:    (meta['phone']     as String?) ?? '',
      country:  (meta['country']   as String?) ?? '',
      state:    (meta['state']     as String?) ?? '',
      address:  (meta['address']   as String?) ?? '',
      role:     (meta['role']      as String?) ?? 'user',
    );
  }

  /// Initiale du nom pour l'avatar circulaire.
  String get initial =>
      fullName.isNotEmpty ? fullName[0].toUpperCase() : 'U';

  /// Nom affiché : fullName si disponible, sinon partie locale de l'email.
  String get displayName =>
      fullName.isNotEmpty ? fullName : email.split('@').first;
}
