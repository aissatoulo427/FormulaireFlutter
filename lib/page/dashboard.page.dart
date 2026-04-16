// ============================================================
//  dashboard.page.dart — Shell de navigation (4 onglets)
// ============================================================
//
//  Onglets :
//   0 - Home      : météo, actions rapides
//   1 - Map       : carte temps réel
//   2 - Tâches    : CRUD tâches avec support offline
//   3 - Paramètres: ordre providers, simulation de pannes
// ============================================================

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/auth_service.dart';
import '../services/sync_service.dart';
import 'home_tab.dart';
import 'map_tab.dart';
import 'tasks_page.dart';
import 'settings_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int _currentIndex = 0;
  final _authService = AuthService();

  @override
  void initState() {
    super.initState();
    // Démarré ici (après runApp) pour ne pas bloquer le démarrage
    SyncService().startListening();
  }

  Future<void> _signOut() async {
    await Supabase.instance.client.auth.signOut();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/signin', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = _authService.isAdmin;

    // Construction dynamique des pages et des onglets selon le rôle
    final pages = <Widget>[
      HomeTab(
        onGoToMap: () => setState(() => _currentIndex = 1),
        onSignOut: _signOut,
      ),
      const MapTab(),
      const TasksPage(),
      if (isAdmin) const SettingsPage(),
    ];

    final navItems = <BottomNavigationBarItem>[
      const BottomNavigationBarItem(
        icon: Icon(Icons.home_rounded),
        label: 'Home',
      ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.map_rounded),
        label: 'Map',
      ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.task_alt_rounded),
        label: 'Tâches',
      ),
      if (isAdmin)
        const BottomNavigationBarItem(
          icon: Icon(Icons.settings_rounded),
          label: 'Params',
        ),
    ];

    // S'assurer que l'index courant reste valide après un changement de rôle
    final safeIndex = _currentIndex.clamp(0, pages.length - 1);

    return Scaffold(
      body: IndexedStack(
        index: safeIndex,
        children: pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: safeIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        type: BottomNavigationBarType.fixed,
        selectedItemColor:   const Color(0xFFFFB347),
        unselectedItemColor: Colors.black38,
        items: navItems,
      ),
    );
  }
}
