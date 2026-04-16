// ============================================================
//  location_service.dart — Service de géolocalisation
// ============================================================
//
//  Centralise le chargement des pays et états depuis le package
//  country_state_city (données embarquées, sans appel réseau).
// ============================================================

import 'package:country_state_city/country_state_city.dart' as csc;

class LocationService {
  // ── Pays ────────────────────────────────────────────────────────────────

  /// Charge la liste complète des pays du monde, triée A→Z.
  ///
  /// Utilise le package [country_state_city] qui embarque les données
  /// directement dans l'app — fonctionne hors ligne.
  Future<List<csc.Country>> loadCountries() async {
    final countries = await csc.getAllCountries();
    countries.sort((a, b) => a.name.compareTo(b.name));
    return countries;
  }

  // ── États / Régions ──────────────────────────────────────────────────────

  /// Charge les états/régions du pays identifié par son code ISO (ex: "FR", "US").
  ///
  /// Certains pays n'ont pas d'états (ex: Monaco) → retourne une liste vide.
  Future<List<csc.State>> loadStates(String countryIsoCode) async {
    final states = await csc.getStatesOfCountry(countryIsoCode);
    states.sort((a, b) => a.name.compareTo(b.name));
    return states;
  }
}
