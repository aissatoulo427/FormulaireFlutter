// ============================================================
//  weather_forecast.dart — Modèle de prévision météo
// ============================================================

class WeatherForecast {
  final String day;       // "Lun", "Mar", etc.
  final double tempMin;
  final double tempMax;
  final String description;
  final String icon;      // code icône OWM (ex: "01d")

  const WeatherForecast({
    required this.day,
    required this.tempMin,
    required this.tempMax,
    required this.description,
    required this.icon,
  });
}
