// ============================================================
//  home_tab.dart — Onglet Home du Dashboard
// ============================================================

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/profile.dart';
import '../models/weather_forecast.dart';
import '../services/weather_service.dart';
import 'edit_profile.page.dart';

class HomeTab extends StatefulWidget {
  final VoidCallback onGoToMap;
  final VoidCallback onSignOut;

  const HomeTab({
    super.key,
    required this.onGoToMap,
    required this.onSignOut,
  });

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  final _weatherService = WeatherService();

  List<WeatherForecast> _forecasts = [];
  bool _loadingWeather = true;
  String? _weatherError;

  // ── Profil utilisateur ───────────────────────────────────────────────────

  Profile get _profile {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return Profile.fromMetadata({}, '');
    return Profile.fromMetadata(user.userMetadata ?? {}, user.email ?? '');
  }

  // ── Cycle de vie ─────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _loadForecast();
  }

  Future<void> _loadForecast() async {
    setState(() {
      _loadingWeather = true;
      _weatherError   = null;
    });
    try {
      final data = await _weatherService.fetchForecast();
      if (mounted) setState(() => _forecasts = data);
    } catch (e) {
      if (mounted) setState(() => _weatherError = 'Prévisions indisponibles');
    } finally {
      if (mounted) setState(() => _loadingWeather = false);
    }
  }

  // ── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Container(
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
          child: Column(
            children: [
              // ── Header : nom + avatar ──────────────────────────────────
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Welcome back,',
                            style: TextStyle(
                                fontSize: 14, color: Colors.black45)),
                        Text(_profile.displayName,
                            style: const TextStyle(
                                fontSize: 22,
                                color: Colors.black87,
                                fontWeight: FontWeight.w800)),
                      ],
                    ),
                    GestureDetector(
                      onTap: () => _showProfileSheet(context),
                      child: CircleAvatar(
                        radius: 26,
                        backgroundColor: const Color(0xFFFFB347),
                        child: Text(_profile.initial,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Banner → ouvre l'onglet Map ──────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: GestureDetector(
                  onTap: widget.onGoToMap,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFB347),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.black, width: 1.5),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text('Track Your Parcel',
                                  style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white)),
                              SizedBox(height: 4),
                              Text('Voir la carte en temps réel →',
                                  style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.white70,
                                      height: 1.4)),
                            ],
                          ),
                        ),
                        const Icon(Icons.local_shipping_outlined,
                            size: 52, color: Colors.white),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // ── Prévisions météo ─────────────────────────────────────
              _buildWeatherSection(),

              const SizedBox(height: 24),

              // ── Titre Quick Actions ───────────────────────────────────
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Quick Actions',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Colors.black87)),
                ),
              ),
              const SizedBox(height: 14),

              // ── Grille 2x2 ────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: 1.15,
                  children: [
                    _ActionCard(
                      icon: Icons.map_rounded,
                      label: 'Track Order',
                      subtitle: 'Voir sur la carte',
                      onTap: widget.onGoToMap,
                    ),
                    const _ActionCard(
                      icon: Icons.add_box_outlined,
                      label: 'New Shipment',
                      subtitle: 'Send a package',
                    ),
                    const _ActionCard(
                      icon: Icons.history_rounded,
                      label: 'History',
                      subtitle: 'Past deliveries',
                    ),
                    const _ActionCard(
                      icon: Icons.support_agent_rounded,
                      label: 'Support',
                      subtitle: 'Get help',
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // ── Bouton Log Out ────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 16),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.logout_rounded,
                        color: Colors.black54),
                    label: const Text('Log Out',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.black54)),
                    onPressed: widget.onSignOut,
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(
                          color: Colors.black26, width: 1.5),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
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

  // ── Section prévisions ────────────────────────────────────────────────────

  Widget _buildWeatherSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Titre + bouton refresh
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Prévisions météo',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.black87)),
              IconButton(
                icon: const Icon(Icons.refresh_rounded,
                    color: Colors.black45, size: 20),
                onPressed: _loadForecast,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Contenu
          if (_loadingWeather)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: CircularProgressIndicator(
                    color: Color(0xFFFFB347), strokeWidth: 2.5),
              ),
            )
          else if (_weatherError != null)
            Center(
              child: Text(_weatherError!,
                  style: const TextStyle(
                      color: Colors.black45, fontSize: 14)),
            )
          else
            SizedBox(
              height: 120,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _forecasts.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, i) =>
                    _ForecastCard(forecast: _forecasts[i]),
              ),
            ),
        ],
      ),
    );
  }

  // ── Profile bottom sheet ──────────────────────────────────────────────────

  void _showProfileSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 36,
              backgroundColor: const Color(0xFFFFB347),
              child: Text(_profile.initial,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 12),
            Text(_profile.displayName,
                style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Colors.black87)),
            const SizedBox(height: 4),
            Text(_profile.email,
                style: const TextStyle(
                    fontSize: 14, color: Colors.black45)),
            const SizedBox(height: 24),

            // ── Bouton Modifier le profil ─────────────────────────────
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Modifier le profil',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600)),
                onPressed: () async {
                  Navigator.pop(context);
                  final updated = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const EditProfilePage()),
                  );
                  if (updated == true && mounted) setState(() {});
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFB347),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  side: const BorderSide(color: Colors.black, width: 1.5),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
            const SizedBox(height: 10),

            // ── Bouton Log Out ────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.logout_rounded,
                    color: Colors.black54),
                label: const Text('Log Out',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.black54)),
                onPressed: () {
                  Navigator.pop(context);
                  widget.onSignOut();
                },
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.black26, width: 1.5),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Card prévision ────────────────────────────────────────────────────────────

class _ForecastCard extends StatelessWidget {
  final WeatherForecast forecast;

  const _ForecastCard({required this.forecast});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 80,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black12, width: 1.2),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Jour
          Text(forecast.day,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.black54)),
          // Emoji météo
          Text(WeatherService.iconEmoji(forecast.icon),
              style: const TextStyle(fontSize: 20)),
          // Temp max
          Text('${forecast.tempMax.round()}°',
              style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Colors.black87)),
          // Temp min
          Text('${forecast.tempMin.round()}°',
              style: const TextStyle(
                  fontSize: 12,
                  color: Colors.black38)),
        ],
      ),
    );
  }
}

// ── Card d'action rapide ──────────────────────────────────────────────────────

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final VoidCallback? onTap;

  const _ActionCard({
    required this.icon,
    required this.label,
    required this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.black12, width: 1.2),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
                offset: const Offset(0, 4)),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFB347).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child:
                    Icon(icon, color: const Color(0xFFFFB347), size: 24),
              ),
              const SizedBox(height: 10),
              Text(label,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.black87)),
              const SizedBox(height: 2),
              Text(subtitle,
                  style: const TextStyle(
                      fontSize: 12, color: Colors.black45)),
            ],
          ),
        ),
      ),
    );
  }
}
