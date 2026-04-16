// ============================================================
//  home.page.dart — Onboarding (Feature 1 : affiché une seule fois)
// ============================================================
//
//  À la fin du carousel, l'utilisateur peut se connecter ou créer
//  un compte. Au moment où il appuie sur un de ces boutons, on
//  enregistre le flag 'onboarding_done' dans SharedPreferences.
//  Lors des prochains lancements, main.dart redirige directement
//  vers SignInPage sans passer par ici.
// ============================================================

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _pageController = PageController();
  int _currentPage = 0;

  // Contenu des étapes du onboarding
  static const _steps = [
    _OnboardingStep(
      title: 'Track Your Parcel',
      subtitle:
          'See a real-time view of your package\non our Map and the day of delivery',
      image: 'assets/images/img.png',
    ),
    _OnboardingStep(
      title: 'Fast Delivery',
      subtitle:
          'Get your package delivered on time\nand stay notified every step of the way',
      image: 'assets/images/img.png',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _next() {
    _pageController.nextPage(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
  }

  /// Marque le onboarding comme terminé puis navigue.
  Future<void> _finishOnboarding(String route) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_done', true);
    if (mounted) Navigator.pushNamed(context, route);
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _currentPage == _steps.length - 1;

    return Scaffold(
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
              // ── PageView ──────────────────────────────────────────────
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _steps.length,
                  onPageChanged: (i) => setState(() => _currentPage = i),
                  itemBuilder: (context, i) => _StepView(step: _steps[i]),
                ),
              ),

              // ── Indicateurs ───────────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_steps.length, (i) {
                  final active = i == _currentPage;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: active ? 24 : 8,
                    height: 6,
                    decoration: BoxDecoration(
                      color: active ? const Color(0xFFFFB347) : Colors.black26,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  );
                }),
              ),

              const SizedBox(height: 32),

              // ── Boutons ───────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: isLast
                    ? _buildAuthButtons(context)
                    : _buildNextButton(),
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNextButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _next,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFFFB347),
          foregroundColor: Colors.white,
          elevation: 0,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: const Text('Next',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      ),
    );
  }

  Widget _buildAuthButtons(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            // ← marque onboarding terminé avant de naviguer
            onPressed: () => _finishOnboarding('/signin'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFFB347),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            child: const Text('Log In',
                style:
                    TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 56,
          child: OutlinedButton(
            // ← marque onboarding terminé avant de naviguer
            onPressed: () => _finishOnboarding('/signup'),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFFFB347),
              side: const BorderSide(color: Color(0xFFFFB347), width: 1.5),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            child: const Text('Sign Up',
                style:
                    TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          ),
        ),
      ],
    );
  }
}

// ── Modèle étape ─────────────────────────────────────────────────────────────

class _OnboardingStep {
  final String title;
  final String subtitle;
  final String image;

  const _OnboardingStep({
    required this.title,
    required this.subtitle,
    required this.image,
  });
}

// ── Vue d'une étape ───────────────────────────────────────────────────────────

class _StepView extends StatelessWidget {
  final _OnboardingStep step;

  const _StepView({required this.step});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.38,
            child: Image.asset(step.image, fit: BoxFit.contain),
          ),
          const SizedBox(height: 40),
          Text(
            step.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            step.subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w400,
              color: Colors.black45,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
