// ============================================================
//  map_tab.dart — Onglet Map du Dashboard (OpenStreetMap + météo)
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

class MapTab extends StatefulWidget {
  const MapTab({super.key});

  @override
  State<MapTab> createState() => _MapTabState();
}

class _MapTabState extends State<MapTab> {
  static final _owmKey = dotenv.env['OWM_API_KEY'] ?? '';

  final _mapController = MapController();

  // Position par défaut : Paris
  LatLng _userPosition = const LatLng(48.8566, 2.3522);
  bool _locating = false;

  final List<Map<String, String>> _weatherLayers = const [
    {'label': 'Température',    'layer': 'temp_new'},
    {'label': 'Précipitations', 'layer': 'precipitation_new'},
    {'label': 'Nuages',         'layer': 'clouds_new'},
    {'label': 'Vent',           'layer': 'wind_new'},
  ];

  int _selectedLayer = 0;

  // ── Géolocalisation ───────────────────────────────────────────────────────

  Future<void> _goToMyLocation() async {
    setState(() => _locating = true);
    try {
      // Vérifie si le service GPS est actif
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _showSnack('Activez le GPS sur votre appareil');
        return;
      }

      // Vérifie / demande la permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _showSnack('Permission de localisation refusée');
          return;
        }
      }
      if (permission == LocationPermission.deniedForever) {
        _showSnack('Permission refusée définitivement — activez-la dans les paramètres');
        return;
      }

      // Récupère la position (timeout 10s, fallback sur dernière position connue)
      Position? pos;
      try {
        pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 10),
          ),
        );
      } catch (_) {
        pos = await Geolocator.getLastKnownPosition();
      }

      if (pos == null) {
        // Fallback sur la position par défaut
        _showSnack('GPS indisponible — position par défaut utilisée');
        _mapController.move(_userPosition, 10);
        return;
      }

      final target = LatLng(pos.latitude, pos.longitude);
      setState(() => _userPosition = target);
      _mapController.move(target, 13);
    } catch (e) {
      debugPrint('Géolocalisation erreur : $e');
      _showSnack('Erreur GPS : $e');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.black87),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final layer = _weatherLayers[_selectedLayer]['layer']!;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Carte',
            style: TextStyle(
                fontWeight: FontWeight.w700, color: Colors.black87)),
        backgroundColor: const Color(0xFFFFD89B),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: Stack(
        children: [
          // ── Carte ────────────────────────────────────────────────────
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _userPosition,
              initialZoom: 5,
            ),
            children: [
              TileLayer(
                urlTemplate:
                    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.formulaire',
              ),
              Opacity(
                opacity: 0.6,
                child: TileLayer(
                  urlTemplate:
                      'https://tile.openweathermap.org/map/$layer/{z}/{x}/{y}.png?appid=$_owmKey',
                  userAgentPackageName: 'com.example.formulaire',
                ),
              ),
              MarkerLayer(
                markers: [
                  // Marqueur position utilisateur
                  Marker(
                    point: _userPosition,
                    width: 50,
                    height: 50,
                    child: const Icon(
                      Icons.local_shipping,
                      color: Color(0xFFFFB347),
                      size: 36,
                    ),
                  ),
                ],
              ),
            ],
          ),

          // ── Sélecteur de couche météo ─────────────────────────────────
          Positioned(
            top: 12,
            left: 12,
            right: 60,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(_weatherLayers.length, (i) {
                  final selected = i == _selectedLayer;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedLayer = i),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: selected
                              ? const Color(0xFFFFB347)
                              : Colors.white.withOpacity(0.9),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color:
                                selected ? Colors.black : Colors.black26,
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          _weatherLayers[i]['label']!,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: selected
                                ? Colors.white
                                : Colors.black87,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),

          // ── Bouton Ma position ────────────────────────────────────────
          Positioned(
            top: 8,
            right: 12,
            child: GestureDetector(
              onTap: _locating ? null : _goToMyLocation,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.15),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: _locating
                    ? const Padding(
                        padding: EdgeInsets.all(10),
                        child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFFFFB347)),
                      )
                    : const Icon(Icons.my_location_rounded,
                        color: Color(0xFFFFB347), size: 22),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
