// ============================================================
//  edit_profile.page.dart — Modification du profil utilisateur
// ============================================================

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;
import '../models/profile.dart';
import '../services/auth_service.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _authService = AuthService();
  final _formKey     = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;
  late final TextEditingController _countryController;
  late final TextEditingController _stateController;

  bool _isLoading = false;

  // ── Profil actuel ────────────────────────────────────────────────────────

  Profile get _profile {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return Profile.fromMetadata({}, '');
    return Profile.fromMetadata(user.userMetadata ?? {}, user.email ?? '');
  }

  @override
  void initState() {
    super.initState();
    final p        = _profile;
    _nameController    = TextEditingController(text: p.fullName);
    _phoneController   = TextEditingController(text: p.phone);
    _addressController = TextEditingController(text: p.address);
    _countryController = TextEditingController(text: p.country);
    _stateController   = TextEditingController(text: p.state);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _countryController.dispose();
    _stateController.dispose();
    super.dispose();
  }

  // ── Sauvegarde ───────────────────────────────────────────────────────────

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      await _authService.updateProfile(
        fullName: _nameController.text,
        phone:    _phoneController.text,
        address:  _addressController.text,
        country:  _countryController.text,
        state:    _stateController.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profil mis à jour !'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context, true); // true = profil modifié
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur : $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ── Interface ─────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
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
              // ── AppBar custom ────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 8),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new_rounded,
                          color: Colors.black87),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Expanded(
                      child: Text('Modifier le profil',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Colors.black87)),
                    ),
                    // Espace pour centrer le titre
                    const SizedBox(width: 48),
                  ],
                ),
              ),

              // ── Formulaire ───────────────────────────────────────────
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        const SizedBox(height: 16),

                        // Avatar
                        CircleAvatar(
                          radius: 42,
                          backgroundColor: const Color(0xFFFFB347),
                          child: Text(
                            _profile.initial,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 34,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(height: 8),

                        // Email (non modifiable)
                        Text(_profile.email,
                            style: const TextStyle(
                                fontSize: 14, color: Colors.black45)),

                        const SizedBox(height: 28),

                        // ── Nom complet ──────────────────────────────
                        _buildField(
                          controller: _nameController,
                          hint: 'Nom complet',
                          icon: Icons.person_outline,
                          validator: (v) {
                            if (v == null || v.trim().isEmpty)
                              return 'Champ obligatoire';
                            if (v.trim().length < 2)
                              return 'Minimum 2 caractères';
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),

                        // ── Téléphone ────────────────────────────────
                        _buildField(
                          controller: _phoneController,
                          hint: 'Téléphone',
                          icon: Icons.phone_outlined,
                          keyboardType: TextInputType.phone,
                          validator: (v) {
                            if (v == null || v.trim().isEmpty)
                              return 'Champ obligatoire';
                            if (!RegExp(r'^\+?[0-9]{8,15}$')
                                .hasMatch(v.trim()))
                              return 'Numéro invalide (8 à 15 chiffres)';
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),

                        // ── Pays ─────────────────────────────────────
                        _buildField(
                          controller: _countryController,
                          hint: 'Pays',
                          icon: Icons.public_outlined,
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Champ obligatoire'
                              : null,
                        ),
                        const SizedBox(height: 14),

                        // ── État / Région ─────────────────────────────
                        _buildField(
                          controller: _stateController,
                          hint: 'État / Région',
                          icon: Icons.location_city_outlined,
                        ),
                        const SizedBox(height: 14),

                        // ── Adresse ───────────────────────────────────
                        _buildField(
                          controller: _addressController,
                          hint: 'Adresse',
                          icon: Icons.home_outlined,
                          validator: (v) {
                            if (v == null || v.trim().isEmpty)
                              return 'Champ obligatoire';
                            if (v.trim().length < 5)
                              return 'Adresse trop courte';
                            return null;
                          },
                        ),
                        const SizedBox(height: 36),

                        // ── Bouton Enregistrer ────────────────────────
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _save,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFFFB347),
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: Colors.black12,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14)),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    height: 24,
                                    width: 24,
                                    child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2.5))
                                : const Text('Enregistrer',
                                    style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600)),
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        prefixIcon: Icon(icon, color: Colors.black45),
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        border:
            OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.black12),
        ),
      ),
      validator: validator,
    );
  }
}
