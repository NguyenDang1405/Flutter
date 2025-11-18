// lib/services.dart
import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'config.dart';
import 'models.dart';

class HttpException implements Exception {
  final String message;
  HttpException(this.message);
  @override
  String toString() => message;
}

class WeatherService {
  static Future<bool> ensureLocationPermission() async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) return false;
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied) return false;
    }
    if (perm == LocationPermission.deniedForever) return false;
    return true;
  }

  static Future<Position> getPosition() async {
    return Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.medium);
  }

  static Future<String> getUnits() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('units') ?? defaultUnits;
  }

  static Future<void> setUnits(String units) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('units', units);
  }

  static Future<WeatherData> fetchCurrentByCoords(double lat, double lon, {String? units}) async {
    final u = units ?? await getUnits();
    final uri = Uri.https('api.openweathermap.org', '/data/2.5/weather', {
      'lat': lat.toString(),
      'lon': lon.toString(),
      'appid': openWeatherApiKey,
      'units': u,
    });
    final res = await http.get(uri).timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) {
      throw HttpException('HTTP ${res.statusCode}: ${res.body}');
    }
    return WeatherData.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  static Future<WeatherData> fetchCurrentByCity(String city, {String? units}) async {
    final u = units ?? await getUnits();
    final uri = Uri.https('api.openweathermap.org', '/data/2.5/weather', {
      'q': city,
      'appid': openWeatherApiKey,
      'units': u,
    });
    final res = await http.get(uri).timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) {
      throw HttpException('HTTP ${res.statusCode}: ${res.body}');
    }
    return WeatherData.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  /// 5-day / 3-hour step forecast; we group to daily min/max + main icon/description
  static Future<List<DailyForecast>> fetchForecastByCoords(double lat, double lon, {String? units}) async {
    final u = units ?? await getUnits();
    final uri = Uri.https('api.openweathermap.org', '/data/2.5/forecast', {
      'lat': lat.toString(),
      'lon': lon.toString(),
      'appid': openWeatherApiKey,
      'units': u,
      'cnt': '40', // ~5 days
    });
    final res = await http.get(uri).timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) {
      throw HttpException('HTTP ${res.statusCode}: ${res.body}');
    }
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    return _groupDaily(json);
  }

  static Future<List<DailyForecast>> fetchForecastByCity(String city, {String? units}) async {
    final u = units ?? await getUnits();
    final uri = Uri.https('api.openweathermap.org', '/data/2.5/forecast', {
      'q': city,
      'appid': openWeatherApiKey,
      'units': u,
      'cnt': '40',
    });
    final res = await http.get(uri).timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) {
      throw HttpException('HTTP ${res.statusCode}: ${res.body}');
    }
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    return _groupDaily(json);
  }

  static List<DailyForecast> _groupDaily(Map<String, dynamic> json) {
    final list = (json['list'] as List?) ?? [];
    // group by yyyy-mm-dd
    final Map<String, List<Map<String, dynamic>>> buckets = {};
    for (final item in list) {
      final dt = DateTime.fromMillisecondsSinceEpoch(((item['dt'] as num?)?.toInt() ?? 0) * 1000, isUtc: true).toLocal();
      final key = '${dt.year}-${dt.month.toString().padLeft(2,'0')}-${dt.day.toString().padLeft(2,'0')}';
      buckets.putIfAbsent(key, () => []).add(item as Map<String, dynamic>);
    }
    final out = <DailyForecast>[];
    for (final entry in buckets.entries) {
      final dateParts = entry.key.split('-');
      final d = DateTime(int.parse(dateParts[0]), int.parse(dateParts[1]), int.parse(dateParts[2]));
      double minT = double.infinity;
      double maxT = -double.infinity;
      String desc = '';
      String icon = '01d';
      // choose midday snapshot if available for icon/desc; else first
      Map<String, dynamic>? pick;
      for (final it in entry.value) {
        final t = (it['main']?['temp'] as num?)?.toDouble() ?? 0.0;
        minT = t < minT ? t : minT;
        maxT = t > maxT ? t : maxT;
        final dtTxt = it['dt_txt'] as String? ?? '';
        if (dtTxt.contains('12:00:00')) pick = it;
      }
      pick ??= entry.value.first;
      final wlist = (pick['weather'] as List?) ?? [];
      final w = wlist.isNotEmpty ? (wlist[0] as Map<String, dynamic>) : {};
      desc = (w['description'] as String?) ?? '';
      icon = (w['icon'] as String?) ?? '01d';
      out.add(DailyForecast(date: d, minTemp: minT, maxTemp: maxT, description: desc, icon: icon));
    }
    out.sort((a, b) => a.date.compareTo(b.date));
    return out.take(5).toList();
  }
}
