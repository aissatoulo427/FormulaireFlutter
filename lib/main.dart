// ============================================================
//  main.dart — Point d'entrée de l'application TranspoX
// ============================================================
//
//  Ordre d'initialisation :
//   1. Supabase (backend principal)
//   2. ProviderConfig (ordre des providers, depuis SharedPreferences)
//   3. Firebase (optionnel — désactivé si non configuré)
//   4. SyncService (écoute de connectivité pour sync auto)
//   5. Sentry (error reporting — wrapping de runApp)
//   6. Vérification du flag onboarding (SharedPreferences)
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';
// Généré par : flutterfire configure --project=tdflutter-eae34
// ignore: depend_on_referenced_packages
import 'firebase_options.dart';

import 'core/provider_config.dart';
import 'core/providers/firebase_data_provider.dart';
import 'services/error_reporter.dart';

import 'page/dashboard.page.dart';
import 'page/home.page.dart';
import 'page/reset_password.page.dart';
import 'page/signin.page.dart';
import 'page/signup.page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ── 1. Variables d'environnement ─────────────────────────────────────────
  await dotenv.load(fileName: '.env');

  // ── 2. Supabase ──────────────────────────────────────────────────────────
  await Supabase.initialize(
    url:     dotenv.env['SUPABASE_URL']!,
    anonKey: dotenv.env['SUPABASE_ANON_KEY']!,
  );

  // ── 3. Configuration des providers ───────────────────────────────────────
  await ProviderConfig().load();

  // ── 4. Firebase (optionnel) ───────────────────────────────────────────────
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    FirebaseDataProvider.available = true;
    debugPrint('[main] Firebase initialisé avec succès.');
  } catch (e) {
    FirebaseDataProvider.available = false;
    debugPrint('[main] Firebase non disponible : $e');
  }

  // ── 5. Onboarding : a-t-il déjà été vu ? ─────────────────────────────────
  final prefs = await SharedPreferences.getInstance();
  final onboardingDone = prefs.getBool('onboarding_done') ?? false;

  // ── 6. Sentry + runApp ────────────────────────────────────────────────────
  await ErrorReporter.init(
    dsn: dotenv.env['SENTRY_DSN'] ?? '',
    appRunner: () async => runApp(MyApp(onboardingDone: onboardingDone)),
  );
}

// ── Widget racine ─────────────────────────────────────────────────────────────

class MyApp extends StatelessWidget {
  /// true si l'utilisateur a déjà vu le onboarding.
  final bool onboardingDone;

  const MyApp({super.key, this.onboardingDone = false});

  @override
  Widget build(BuildContext context) {
    final session = Supabase.instance.client.auth.currentSession;

    // Logique de page d'accueil :
    //  - Onboarding jamais vu   → HomePage (carousel)
    //  - Onboarding vu + connecté → Dashboard
    //  - Onboarding vu + déconnecté → SignIn (sans repasser par le carousel)
    final Widget home;
    if (!onboardingDone) {
      home = const HomePage();
    } else if (session != null) {
      home = const DashboardPage();
    } else {
      home = const SignInPage();
    }

    return MaterialApp(
      title: 'TranspoX',
      debugShowCheckedModeBanner: false,
      home: home,
      routes: <String, WidgetBuilder>{
        '/home':           (context) => const HomePage(),
        '/signin':         (context) => const SignInPage(),
        '/signup':         (context) => const SignUpPage(),
        '/reset_password': (context) => const ResetPasswordPage(),
        '/dashboard':      (context) => const DashboardPage(),
      },
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFFFB347)),
      ),
    );
  }
}
