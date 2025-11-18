// lib/models.dart
class WeatherData {
  final String city;
  final String country;
  final double temp;
  final double feelsLike;
  final String description;
  final String icon; // openweather icon code
  final int humidity;
  final int pressure;
  final double wind;

  WeatherData({
    required this.city,
    required this.country,
    required this.temp,
    required this.feelsLike,
    required this.description,
    required this.icon,
    required this.humidity,
    required this.pressure,
    required this.wind,
  });

  factory WeatherData.fromJson(Map<String, dynamic> json) {
    final weatherList = (json['weather'] as List?) ?? [];
    final w = weatherList.isNotEmpty ? (weatherList[0] as Map<String, dynamic>) : {};
    return WeatherData(
      city: json['name'] as String? ?? '',
      country: (json['sys']?['country'] as String?) ?? '',
      temp: (json['main']?['temp'] as num?)?.toDouble() ?? 0.0,
      feelsLike: (json['main']?['feels_like'] as num?)?.toDouble() ?? 0.0,
      description: (w['description'] as String?) ?? '',
      icon: (w['icon'] as String?) ?? '01d',
      humidity: (json['main']?['humidity'] as num?)?.toInt() ?? 0,
      pressure: (json['main']?['pressure'] as num?)?.toInt() ?? 0,
      wind: (json['wind']?['speed'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class DailyForecast {
  final DateTime date;
  final double minTemp;
  final double maxTemp;
  final String description;
  final String icon;

  DailyForecast({
    required this.date,
    required this.minTemp,
    required this.maxTemp,
    required this.description,
    required this.icon,
  });
}
