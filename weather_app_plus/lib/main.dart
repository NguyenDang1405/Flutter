import 'dart:async';
import 'package:flutter/material.dart';
import 'models.dart';
import 'services.dart';
import 'config.dart';

void main() {
  runApp(const WeatherPlusApp());
}

class WeatherPlusApp extends StatefulWidget {
  const WeatherPlusApp({super.key});

  @override
  State<WeatherPlusApp> createState() => _WeatherPlusAppState();
}

class _WeatherPlusAppState extends State<WeatherPlusApp> {
  ThemeMode _mode = ThemeMode.system;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Weather Plus',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue), useMaterial3: true),
      darkTheme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue, brightness: Brightness.dark), useMaterial3: true),
      themeMode: _mode,
      home: WeatherHome(
        isDark: _mode == ThemeMode.dark,
        onToggleTheme: (v) => setState(() => _mode = v ? ThemeMode.dark : ThemeMode.light),
      ),
    );
  }
}

class WeatherHome extends StatefulWidget {
  final bool isDark;
  final ValueChanged<bool> onToggleTheme;
  const WeatherHome({super.key, required this.isDark, required this.onToggleTheme});

  @override
  State<WeatherHome> createState() => _WeatherHomeState();
}

class _WeatherHomeState extends State<WeatherHome> {
  late Future<void> _init;
  WeatherData? _current;
  List<DailyForecast> _forecast = [];
  String _cityDisplay = '';
  String _units = defaultUnits;
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _init = _loadInitial();
  }

  Future<void> _loadInitial() async {
    _units = await WeatherService.getUnits();
    final hasPerm = await WeatherService.ensureLocationPermission();
    if (hasPerm) {
      final pos = await WeatherService.getPosition();
      final current = await WeatherService.fetchCurrentByCoords(pos.latitude, pos.longitude, units: _units);
      final forecast = await WeatherService.fetchForecastByCoords(pos.latitude, pos.longitude, units: _units);
      setState(() {
        _current = current;
        _forecast = forecast;
        _cityDisplay = '${current.city}, ${current.country}';
      });
    } else {
      final current = await WeatherService.fetchCurrentByCity('Ho Chi Minh City', units: _units);
      final forecast = await WeatherService.fetchForecastByCity('Ho Chi Minh City', units: _units);
      setState(() {
        _current = current;
        _forecast = forecast;
        _cityDisplay = '${current.city}, ${current.country}';
      });
    }
  }

  Future<void> _refreshByCity(String city) async {
    if (city.trim().isEmpty) return;
    final current = await WeatherService.fetchCurrentByCity(city, units: _units);
    final forecast = await WeatherService.fetchForecastByCity(city, units: _units);
    setState(() {
      _current = current;
      _forecast = forecast;
      _cityDisplay = '${current.city}, ${current.country}';
    });
  }

  Future<void> _refreshByGeo() async {
    final pos = await WeatherService.getPosition();
    final current = await WeatherService.fetchCurrentByCoords(pos.latitude, pos.longitude, units: _units);
    final forecast = await WeatherService.fetchForecastByCoords(pos.latitude, pos.longitude, units: _units);
    setState(() {
      _current = current;
      _forecast = forecast;
      _cityDisplay = '${current.city}, ${current.country}';
    });
  }

  Future<void> _toggleUnits() async {
    setState(() {
      _units = _units == 'metric' ? 'imperial' : 'metric';
    });
    await WeatherService.setUnits(_units);
    if (_current != null) {
      await _refreshByCity(_current!.city);
    }
  }

  String get unitSymbol => _units == 'metric' ? '°C' : '°F';

  @override
  Widget build(BuildContext context) {
    final gradient = LinearGradient(
      colors: [Colors.blue.shade400, Colors.indigo.shade700],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(_cityDisplay.isEmpty ? 'Weather Plus' : 'Weather – $_cityDisplay'),
        actions: [
          IconButton(
            tooltip: 'Use my location',
            onPressed: () => _refreshByGeo(),
            icon: const Icon(Icons.my_location),
          ),
          TextButton(
            onPressed: _toggleUnits,
            child: Text(unitSymbol, style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          Row(children: [
            const Icon(Icons.light_mode, size: 18),
            Switch(value: widget.isDark, onChanged: widget.onToggleTheme),
            const Icon(Icons.dark_mode, size: 18),
            const SizedBox(width: 8),
          ]),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(gradient: gradient),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      onSubmitted: (v) => _refreshByCity(v),
                      decoration: InputDecoration(
                        hintText: 'Search city (e.g., Ho Chi Minh City)',
                        border: const OutlineInputBorder(),
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: IconButton(
                          onPressed: () {
                            _searchCtrl.clear();
                          },
                          icon: const Icon(Icons.clear),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(onPressed: () => _refreshByCity(_searchCtrl.text.trim()), icon: const Icon(Icons.search), label: const Text('Search')),
                ],
              ),
            ),
            Expanded(
              child: FutureBuilder<void>(
                future: _init,
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting || _current == null) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return _ErrorView(message: snap.error.toString(), onRetry: () {
                      setState(() {
                        _init = _loadInitial();
                      });
                    });
                  }
                  return RefreshIndicator(
                    onRefresh: () async {
                      if (_current != null) {
                        await _refreshByCity(_current!.city);
                      } else {
                        await _loadInitial();
                      }
                    },
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      children: [
                        _CurrentCard(data: _current!, units: unitSymbol),
                        const SizedBox(height: 12),
                        Text('5-Day Forecast', style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.white)),
                        const SizedBox(height: 8),
                        ..._forecast.map((d) => _ForecastTile(daily: d, units: unitSymbol)),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CurrentCard extends StatelessWidget {
  final WeatherData data;
  final String units;
  const _CurrentCard({super.key, required this.data, required this.units});

  @override
  Widget build(BuildContext context) {
    final iconUrl = 'https://openweathermap.org/img/wn/${data.icon}@2x.png';
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.network(iconUrl, width: 72, height: 72, errorBuilder: (_, __, ___) => const Icon(Icons.broken_image)),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${data.temp.toStringAsFixed(1)}$units', style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold)),
                    Text(data.description),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              children: [
                _InfoChip(icon: Icons.water_drop, label: 'Humidity ${data.humidity}%'),
                _InfoChip(icon: Icons.air, label: 'Wind ${data.wind} ${units == "°C" ? "m/s" : "mph"}'),
                _InfoChip(icon: Icons.compress, label: 'Pressure ${data.pressure} hPa'),
                _InfoChip(icon: Icons.thermostat_outlined, label: 'Feels ${data.feelsLike.toStringAsFixed(1)}$units'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ForecastTile extends StatelessWidget {
  final DailyForecast daily;
  final String units;
  const _ForecastTile({super.key, required this.daily, required this.units});

  @override
  Widget build(BuildContext context) {
    final iconUrl = 'https://openweathermap.org/img/wn/${daily.icon}.png';
    final dateStr = '${daily.date.year}-${daily.date.month.toString().padLeft(2,'0')}-${daily.date.day.toString().padLeft(2,'0')}';
    return Card(
      child: ListTile(
        leading: Image.network(iconUrl, width: 42, height: 42, errorBuilder: (_, __, ___) => const Icon(Icons.broken_image)),
        title: Text(dateStr),
        subtitle: Text(daily.description),
        trailing: Text('${daily.minTemp.toStringAsFixed(0)}$units / ${daily.maxTemp.toStringAsFixed(0)}$units'),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _InfoChip({super.key, required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(icon, size: 18),
      label: Text(label),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 64),
            const SizedBox(height: 12),
            Text('Oops, something went wrong.', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
