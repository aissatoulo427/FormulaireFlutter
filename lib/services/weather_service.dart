// ============================================================
//  weather_service.dart — Prévisions météo via OpenWeatherMap
// ============================================================

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import '../models/weather_forecast.dart';

class WeatherService {
  static final _apiKey = dotenv.env['OWM_API_KEY'] ?? '';

  /// Retourne les prévisions sur 5 jours (1 entrée par jour).
  ///
  /// [lat] et [lon] : coordonnées GPS de la ville.
  /// L'API OWM /forecast retourne des tranches de 3h — on regroupe par jour.
  Future<List<WeatherForecast>> fetchForecast({
    double lat = 48.8566,
    double lon = 2.3522,
  }) async {
    final uri = Uri.parse(
      'https://api.openweathermap.org/data/2.5/forecast'
      '?lat=$lat&lon=$lon&appid=$_apiKey&units=metric&lang=fr&cnt=40',
    );

    final response = await http.get(uri);

    if (response.statusCode != 200) {
      throw Exception('Erreur API météo : ${response.statusCode}');
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final list  = json['list'] as List<dynamic>;

    // ── Regroupement par jour ─────────────────────────────────────────────
    // Clé = "2024-05-10", valeur = liste des tranches du jour
    final Map<String, List<dynamic>> byDay = {};
    for (final item in list) {
      final date = (item['dt_txt'] as String).split(' ').first;
      byDay.putIfAbsent(date, () => []).add(item);
    }

    final forecasts = <WeatherForecast>[];
    final dayNames  = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];

    for (final entry in byDay.entries.take(5)) {
      final slices = entry.value;

      // Temp min/max sur toutes les tranches du jour
      final temps = slices
          .map((s) => (s['main']['temp'] as num).toDouble())
          .toList();
      final tempMin = temps.reduce((a, b) => a < b ? a : b);
      final tempMax = temps.reduce((a, b) => a > b ? a : b);

      // Prendre la tranche de midi (ou la première disponible) pour icône/desc
      final midday = slices.firstWhere(
        (s) => (s['dt_txt'] as String).contains('12:00'),
        orElse: () => slices.first,
      );

      final weather     = midday['weather'][0];
      final description = weather['description'] as String;
      final icon        = weather['icon'] as String;

      // Nom du jour depuis la date
      final date    = DateTime.parse(entry.key);
      final dayName = dayNames[date.weekday - 1];

      forecasts.add(WeatherForecast(
        day: dayName,
        tempMin: tempMin,
        tempMax: tempMax,
        description: description,
        icon: icon,
      ));
    }

    return forecasts;
  }

  /// Retourne l'URL de l'icône OWM pour un code donné.
  static String iconUrl(String code) =>
      'https://openweathermap.org/img/wn/$code@2x.png';

  /// Retourne un emoji selon le code icône OWM (fallback si pas d'image).
  static String iconEmoji(String code) {
    if (code.startsWith('01')) return '☀️';
    if (code.startsWith('02')) return '🌤️';
    if (code.startsWith('03') || code.startsWith('04')) return '☁️';
    if (code.startsWith('09') || code.startsWith('10')) return '🌧️';
    if (code.startsWith('11')) return '⛈️';
    if (code.startsWith('13')) return '❄️';
    if (code.startsWith('50')) return '🌫️';
    return '🌡️';
  }
}
