// ============================================================
//  signin.page.dart — Page de connexion
// ============================================================

import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/auth_service.dart';
import 'reset_password.page.dart';

class SignInPage extends StatefulWidget {
  const SignInPage({super.key});

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final _formKey         = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _authService     = AuthService();

  String _selected       = 'email';
  bool   _passwordVisible = false;
  bool   _isChecked      = false;
  bool   _isLoading      = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
    );
  }

  // ── Actions ─────────────────────────────────────────────────────────────

  Future<void> _signInWithEmail() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      await _authService.signInWithEmail(
        _emailController.text,
        _passwordController.text,
      );
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/dashboard', (_) => false);
    } on AuthException catch (e) {
      _showError(e.message);
    } catch (_) {
      _showError('Une erreur est survenue.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() => _isLoading = true);
    try {
      final success = await _authService.signInWithGoogle();
      if (!success) return; // Annulé par l'utilisateur
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/dashboard', (_) => false);
    } on AuthException catch (e) {
      _showError(e.message);
    } catch (_) {
      _showError('Erreur Google : vérifiez la configuration OAuth.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ── Interface ────────────────────────────────────────────────────────────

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

                    // ── Titre ──────────────────────────────────────────────
                    const Text("Login",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 35, fontWeight: FontWeight.w900,
                            color: Colors.black, height: 3)),
                    const Text("Please provide the details below to log in",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 15, color: Colors.black45, height: 1.5)),
                    const SizedBox(height: 12),

                    // ── Toggle Email / Phone ───────────────────────────────
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _ToggleButton(
                          label: 'Email',
                          selected: _selected == 'email',
                          onTap: () => setState(() => _selected = 'email'),
                        ),
                        const SizedBox(width: 8),
                        _ToggleButton(
                          label: 'Phone',
                          selected: _selected == 'phone',
                          onTap: () => setState(() => _selected = 'phone'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 30),

                    // ── Champ Email / Téléphone ────────────────────────────
                    TextFormField(
                      controller: _emailController,
                      keyboardType: _selected == 'email'
                          ? TextInputType.emailAddress
                          : TextInputType.phone,
                      decoration: InputDecoration(
                        prefixIcon: Icon(
                          _selected == 'email'
                              ? Icons.email_outlined
                              : Icons.phone_outlined,
                          color: Colors.black45,
                        ),
                        hintText: _selected == 'email'
                            ? 'Enter Your Email'
                            : 'Enter Your Number',
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty)
                          return 'Ce champ est obligatoire';
                        if (_selected == 'email') {
                          if (!RegExp(r'^[\w.+\-]+@[a-zA-Z0-9\-]+\.[a-zA-Z]{2,}$')
                              .hasMatch(value.trim()))
                            return 'Adresse email invalide';
                        } else {
                          if (!RegExp(r'^\+?[0-9]{8,15}$').hasMatch(value.trim()))
                            return 'Numéro invalide (8 à 15 chiffres)';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),

                    // ── Champ Mot de passe ─────────────────────────────────
                    TextFormField(
                      controller: _passwordController,
                      obscureText: !_passwordVisible,
                      decoration: InputDecoration(
                        prefixIcon:
                            const Icon(Icons.lock, color: Colors.black45),
                        hintText: 'Enter Your Password',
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
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),

                    // ── Remember me + Mot de passe oublié ─────────────────
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Checkbox(
                              shape: const CircleBorder(),
                              value: _isChecked,
                              activeColor: const Color(0xFFFFB347),
                              onChanged: (value) =>
                                  setState(() => _isChecked = !_isChecked),
                            ),
                            const Text("Remember me",
                                style: TextStyle(fontSize: 16)),
                          ],
                        ),
                        TextButton(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) =>
                                    const ResetPasswordPage()),
                          ),
                          child: const Text("Forget Password?",
                              style: TextStyle(
                                  color: Color(0xFFFFB347), fontSize: 16)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // ── Bouton Log In ──────────────────────────────────────
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _signInWithEmail,
                        style: ElevatedButton.styleFrom(
                          side: const BorderSide(
                              color: Colors.black, width: 1.5),
                          backgroundColor: const Color(0xFFFFB347),
                          foregroundColor: Colors.white,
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
                            : const Text('Log In',
                                style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w600)),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // ── Séparateur ─────────────────────────────────────────
                    Row(
                      children: const [
                        Expanded(
                            child: Divider(
                                color: Colors.black26, thickness: 1)),
                        SizedBox(width: 8),
                        Text("Or Continue With",
                            style: TextStyle(
                                color: Colors.black45, fontSize: 18)),
                        SizedBox(width: 8),
                        Expanded(
                            child: Divider(
                                color: Colors.black26, thickness: 1)),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // ── Boutons Google / Apple ─────────────────────────────
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            icon: const FaIcon(FontAwesomeIcons.google,
                                size: 20),
                            onPressed:
                                _isLoading ? null : _signInWithGoogle,
                            style: ElevatedButton.styleFrom(
                              side: const BorderSide(
                                  color: Colors.black26, width: 1.5),
                              fixedSize: const Size(120, 56),
                              backgroundColor: Colors.white,
                              foregroundColor: Colors.black,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8)),
                            ),
                            label: const Text('Google',
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Tooltip(
                            message: 'Disponible sur iOS uniquement',
                            child: ElevatedButton.icon(
                              icon: const FaIcon(FontAwesomeIcons.apple,
                                  size: 22),
                              onPressed: null,
                              style: ElevatedButton.styleFrom(
                                fixedSize: const Size(120, 56),
                                side: const BorderSide(
                                    color: Colors.black12, width: 1.5),
                                backgroundColor: Colors.white,
                                foregroundColor: Colors.black38,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8)),
                              ),
                              label: const Text('Apple',
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 35),

                    // ── Lien vers l'inscription ────────────────────────────
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text("Don't have an account?",
                            style: TextStyle(
                                color: Colors.black45, fontSize: 16)),
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                            Navigator.pushNamed(context, "/signup");
                          },
                          child: const Text("Sign up",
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

/// Bouton toggle Email / Phone
class _ToggleButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ToggleButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: selected ? Colors.black : Colors.black45,
        backgroundColor:
            selected ? const Color(0xFFFFB347) : Colors.white,
        side: selected
            ? const BorderSide(color: Colors.black, width: 1.5)
            : const BorderSide(color: Colors.transparent),
        fixedSize: const Size(116, 44),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(7)),
      ),
      child: Text(label,
          style: const TextStyle(
              fontSize: 16, fontWeight: FontWeight.w600)),
    );
  }
}
