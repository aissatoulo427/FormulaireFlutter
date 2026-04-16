// ============================================================
//  signup.page.dart — Page d'inscription
// ============================================================

import 'package:country_state_city/country_state_city.dart' as csc;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/auth_service.dart';
import '../services/location_service.dart';

class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key});

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  // ── Services ─────────────────────────────────────────────────────────────
  final _authService     = AuthService();
  final _locationService = LocationService();

  // ── Contrôleurs ───────────────────────────────────────────────────────────
  final _formKey                   = GlobalKey<FormState>();
  final _nameController            = TextEditingController();
  final _emailController           = TextEditingController();
  final _phoneController           = TextEditingController();
  final _addressController         = TextEditingController();
  final _passwordController        = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // ── États de l'interface ──────────────────────────────────────────────────
  bool _passwordVisible        = false;
  bool _confirmPasswordVisible = false;
  bool _isConditionAccepted    = false;
  bool _isLoading              = false;
  bool _loadingCountries       = true;
  bool _loadingStates          = false;

  // ── Données des dropdowns ─────────────────────────────────────────────────
  List<csc.Country> _countries     = [];
  List<csc.State>   _states        = [];
  csc.Country?      _selectedCountry;
  csc.State?        _selectedState;

  @override
  void initState() {
    super.initState();
    _fetchCountries();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
    );
  }

  // ── Actions ──────────────────────────────────────────────────────────────

  Future<void> _fetchCountries() async {
    setState(() => _loadingCountries = true);
    try {
      final countries = await _locationService.loadCountries();
      if (mounted) setState(() => _countries = countries);
    } catch (e) {
      debugPrint('Erreur chargement pays : $e');
    } finally {
      if (mounted) setState(() => _loadingCountries = false);
    }
  }

  Future<void> _fetchStates(csc.Country country) async {
    setState(() {
      _loadingStates = true;
      _states = [];
      _selectedState = null;
    });
    try {
      final states = await _locationService.loadStates(country.isoCode);
      if (mounted) setState(() => _states = states);
    } catch (e) {
      debugPrint('Erreur chargement états : $e');
    } finally {
      if (mounted) setState(() => _loadingStates = false);
    }
  }

  Future<void> _createAccount() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      await _authService.signUp(
        email: _emailController.text,
        password: _passwordController.text,
        data: {
          'full_name': _nameController.text.trim(),
          'phone':     _phoneController.text.trim(),
          'country':   _selectedCountry?.name ?? '',
          'state':     _selectedState?.name ?? '',
          'address':   _addressController.text.trim(),
          'role':      'user',
        },
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Compte créé ! Vérifiez votre email pour confirmer.'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 3),
        ),
      );
      Navigator.pushNamedAndRemoveUntil(context, '/signin', (_) => false);
    } on AuthException catch (e) {
      if (e.message.toLowerCase().contains('rate limit') ||
          e.message.toLowerCase().contains('email rate')) {
        _showError('Trop d\'emails envoyés. Attendez quelques minutes.');
      } else if (e.message.toLowerCase().contains('already registered')) {
        _showError('Un compte existe déjà avec cet email.');
      } else {
        _showError(e.message);
      }
    } catch (_) {
      _showError('Une erreur est survenue.');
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
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // ── Titre ────────────────────────────────────────────
                    const Text("Sign Up",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 35, fontWeight: FontWeight.w900,
                            color: Colors.black, height: 3)),
                    const Text(
                        "Please provide the details below to \n create your account",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 15,
                            color: Colors.black45,
                            height: 1.5)),
                    const SizedBox(height: 35),

                    // ── Nom complet ───────────────────────────────────────
                    TextFormField(
                      controller: _nameController,
                      keyboardType: TextInputType.name,
                      decoration: const InputDecoration(
                        prefixIcon:
                            Icon(Icons.person, color: Colors.black45),
                        hintText: 'Full Name',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty)
                          return 'Ce champ est obligatoire';
                        if (value.trim().length < 2)
                          return 'Minimum 2 caractères';
                        if (!RegExp(r"^[a-zA-ZÀ-ÿ\s\-']+$")
                            .hasMatch(value.trim()))
                          return 'Lettres uniquement';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),

                    // ── Email ─────────────────────────────────────────────
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.email_outlined,
                            color: Colors.black45),
                        hintText: 'Email Address',
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty)
                          return 'Ce champ est obligatoire';
                        if (!RegExp(
                                r'^[\w.+\-]+@[a-zA-Z0-9\-]+\.[a-zA-Z]{2,}$')
                            .hasMatch(value.trim()))
                          return 'Adresse email invalide';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),

                    // ── Téléphone ─────────────────────────────────────────
                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.phone_outlined,
                            color: Colors.black45),
                        hintText: 'Phone Number',
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty)
                          return 'Ce champ est obligatoire';
                        if (!RegExp(r'^\+?[0-9]{8,15}$')
                            .hasMatch(value.trim()))
                          return 'Numéro invalide (8 à 15 chiffres)';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),

                    // ── Dropdowns Pays / État ─────────────────────────────
                    Row(
                      children: [
                        Expanded(
                          child: _loadingCountries
                              ? const _DropdownLoader(hint: 'Country')
                              : DropdownButtonFormField<csc.Country>(
                                  value: _selectedCountry,
                                  isExpanded: true,
                                  decoration: InputDecoration(
                                    hintText: 'Country',
                                    prefixIcon: const Icon(Icons.public,
                                        color: Colors.black45),
                                    border: OutlineInputBorder(
                                        borderRadius:
                                            BorderRadius.circular(10)),
                                  ),
                                  items: _countries.map((country) {
                                    return DropdownMenuItem(
                                      value: country,
                                      child: Text(country.name,
                                          overflow: TextOverflow.ellipsis),
                                    );
                                  }).toList(),
                                  onChanged: (value) {
                                    if (value != null) {
                                      setState(() {
                                        _selectedCountry = value;
                                        _selectedState = null;
                                        _states = [];
                                      });
                                      _fetchStates(value);
                                    }
                                  },
                                  validator: (value) {
                                    if (value == null)
                                      return 'Sélectionnez un pays';
                                    return null;
                                  },
                                ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _loadingStates
                              ? const _DropdownLoader(hint: 'State')
                              : DropdownButtonFormField<csc.State>(
                                  value: _selectedState,
                                  isExpanded: true,
                                  decoration: InputDecoration(
                                    hintText: _selectedCountry == null
                                        ? 'State'
                                        : _states.isEmpty
                                            ? 'No states'
                                            : 'State',
                                    prefixIcon: const Icon(
                                        Icons.location_city,
                                        color: Colors.black45),
                                    border: OutlineInputBorder(
                                        borderRadius:
                                            BorderRadius.circular(10)),
                                  ),
                                  items: _states.map((state) {
                                    return DropdownMenuItem(
                                      value: state,
                                      child: Text(state.name,
                                          overflow: TextOverflow.ellipsis),
                                    );
                                  }).toList(),
                                  onChanged:
                                      (_selectedCountry == null ||
                                              _states.isEmpty)
                                          ? null
                                          : (value) {
                                              if (value != null)
                                                setState(() =>
                                                    _selectedState = value);
                                            },
                                  validator: (value) {
                                    if (_selectedCountry != null &&
                                        _states.isNotEmpty &&
                                        value == null)
                                      return 'Sélectionnez un état';
                                    return null;
                                  },
                                ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // ── Adresse ───────────────────────────────────────────
                    TextFormField(
                      controller: _addressController,
                      keyboardType: TextInputType.streetAddress,
                      decoration: const InputDecoration(
                        prefixIcon:
                            Icon(Icons.map, color: Colors.black45),
                        hintText: 'Home Address',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty)
                          return 'Ce champ est obligatoire';
                        if (value.trim().length < 5)
                          return 'Adresse trop courte (min. 5 caractères)';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),

                    // ── Mot de passe ──────────────────────────────────────
                    TextFormField(
                      controller: _passwordController,
                      obscureText: !_passwordVisible,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.lock,
                            color: Colors.black45),
                        hintText: 'New Password',
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10)),
                        suffixIcon: IconButton(
                          icon: Icon(_passwordVisible
                              ? Icons.visibility
                              : Icons.visibility_off),
                          onPressed: () => setState(
                              () => _passwordVisible = !_passwordVisible),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty)
                          return 'Ce champ est obligatoire';
                        if (value.length < 8) return 'Minimum 8 caractères';
                        if (!RegExp(r'[A-Z]').hasMatch(value))
                          return 'Au moins 1 lettre majuscule';
                        if (!RegExp(r'[0-9]').hasMatch(value))
                          return 'Au moins 1 chiffre';
                        if (!RegExp(r'[!@#\$%^&*(),.?":{}|<>]')
                            .hasMatch(value))
                          return 'Au moins 1 caractère spécial (!@#\$%...)';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),

                    // ── Confirmation mot de passe ─────────────────────────
                    TextFormField(
                      controller: _confirmPasswordController,
                      obscureText: !_confirmPasswordVisible,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.lock,
                            color: Colors.black45),
                        hintText: 'Confirm Password',
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10)),
                        suffixIcon: IconButton(
                          icon: Icon(_confirmPasswordVisible
                              ? Icons.visibility
                              : Icons.visibility_off),
                          onPressed: () => setState(() =>
                              _confirmPasswordVisible =
                                  !_confirmPasswordVisible),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty)
                          return 'Veuillez confirmer votre mot de passe';
                        if (value != _passwordController.text)
                          return 'Les mots de passe ne correspondent pas';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),

                    // ── Checkbox CGU ──────────────────────────────────────
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Checkbox(
                          shape: const CircleBorder(),
                          value: _isConditionAccepted,
                          activeColor: const Color(0xFFFFB347),
                          onChanged: (value) => setState(() =>
                              _isConditionAccepted = !_isConditionAccepted),
                        ),
                        Expanded(
                          child: RichText(
                            text: TextSpan(
                              style: const TextStyle(
                                  fontSize: 14,
                                  color: Colors.black87,
                                  height: 1.5),
                              children: [
                                const TextSpan(text: "I agree with the "),
                                TextSpan(
                                    text: "Terms and Conditions",
                                    style: const TextStyle(
                                        color: Color(0xFFFFB347),
                                        decoration:
                                            TextDecoration.underline,
                                        decorationColor:
                                            Color(0xFFFFB347))),
                                const TextSpan(text: " and "),
                                TextSpan(
                                    text: "Privacy Policy",
                                    style: const TextStyle(
                                        color: Color(0xFFFFB347),
                                        decoration:
                                            TextDecoration.underline,
                                        decorationColor:
                                            Color(0xFFFFB347))),
                                const TextSpan(text: " of TranspoX"),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 25),

                    // ── Bouton Create Account ─────────────────────────────
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: (_isConditionAccepted && !_isLoading)
                            ? _createAccount
                            : null,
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
                                    color: Colors.white, strokeWidth: 2.5))
                            : const Text('Create Account',
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600)),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // ── Lien vers la connexion ────────────────────────────
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text("Have an account?",
                            style: TextStyle(
                                color: Colors.black45, fontSize: 16)),
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                            Navigator.pushNamed(context, "/signin");
                          },
                          child: const Text("Sign in",
                              style: TextStyle(
                                color: Color(0xFFFFB347),
                                decoration: TextDecoration.underline,
                                decorationColor: Color(0xFFFFB347),
                                fontSize: 16,
                              )),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Placeholder affiché pendant le chargement des dropdowns
class _DropdownLoader extends StatelessWidget {
  final String hint;
  const _DropdownLoader({required this.hint});

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(
        hintText: hint,
        border:
            OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: const SizedBox(
        height: 20,
        width: 20,
        child: Center(
          child: SizedBox(
            height: 16,
            width: 16,
            child: CircularProgressIndicator(
                strokeWidth: 2, color: Color(0xFFFFB347)),
          ),
        ),
      ),
    );
  }
}
