import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class WeatherData {
  final double tempC;
  final int pressure; // hPa
  final int humidity; // %
  final String description;
  final DateTime dt;
  final String? cityName;

  WeatherData({
    required this.tempC,
    required this.pressure,
    required this.humidity,
    required this.description,
    required this.dt,
    this.cityName,
  });

  factory WeatherData.fromOpenWeather(Map<String, dynamic> json) {
    final main = json['main'] as Map<String, dynamic>;
    final weather = (json['weather'] as List).first as Map<String, dynamic>;
    final temp = (main['temp'] as num).toDouble();
    return WeatherData(
      tempC: temp, // metric
      pressure: (main['pressure'] as num).round(),
      humidity: (main['humidity'] as num).round(),
      description: (weather['description'] as String?) ?? '',
      dt: DateTime.fromMillisecondsSinceEpoch(((json['dt'] ?? 0) as num).toInt() * 1000, isUtc: true).toLocal(),
      cityName: json['name'] as String?,
    );
  }
}

class RiskResult {
  final int riskScore; // 0-100
  final String riskLevel; // low/medium/high
  final String riskDescription; // 文案
  final String probability; // e.g., 32%
  final Map<String, Map<String, dynamic>> factors; // values+contrib
  const RiskResult({
    required this.riskScore,
    required this.riskLevel,
    required this.riskDescription,
    required this.probability,
    required this.factors,
  });
}

class WeatherService {
  final String apiKey;
  final String defaultCity;
  WeatherService({String? apiKey, String? defaultCity})
      : apiKey = apiKey ?? (dotenv.env['OWM_API_KEY'] ?? ''),
        defaultCity = defaultCity ?? (dotenv.env['OWM_CITY'] ?? 'Suzhou');

  Uri _buildCurrentUri(String city) => Uri.parse(
        'https://api.openweathermap.org/data/2.5/weather?q=${Uri.encodeComponent(city)}&appid=$apiKey&units=metric',
      );

  Future<WeatherData> fetchCurrent([String? city]) async {
    final c = city ?? defaultCity;
    final resp = await http.get(_buildCurrentUri(c)).timeout(const Duration(seconds: 8));
    if (resp.statusCode != 200) {
      throw Exception('天气服务错误: ${resp.statusCode} ${resp.body}');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    return WeatherData.fromOpenWeather(data);
  }

  RiskResult calculateRisk(WeatherData current, {WeatherData? historical}) {
    const weights = {
      'pressure': 0.40,
      'humidity': 0.25,
      'temperature': 0.20,
      'cloud': 0.15,
    };

    double pressureFactor(int currentPressure, {int? hist}) {
      if (hist == null) {
        if (currentPressure < 1005) return 0.9;
        if (currentPressure < 1013) return 0.6;
        if (currentPressure < 1020) return 0.3;
        return 0.1;
      }
      final change = hist - currentPressure;
      if (change >= 10) return 1.0;
      if (change >= 5) return 0.8;
      if (change >= 2) return 0.5;
      if (change <= -5) return 0.3;
      if (change <= -2) return 0.2;
      return 0.1;
    }

    double humidityFactor(int h) {
      if (h >= 85) return 1.0;
      if (h >= 75) return 0.8;
      if (h >= 65) return 0.5;
      if (h >= 50) return 0.3;
      if (h >= 30) return 0.2;
      return 0.1;
    }

    double temperatureFactor(double tempC, {double? histC}) {
      if (histC == null) {
        if (tempC < 0 || tempC > 30) return 0.7;
        if (tempC < 5 || tempC > 25) return 0.4;
        return 0.1;
      }
      final change = (histC - tempC).abs();
      if (change >= 8) return 1.0;
      if (change >= 5) return 0.7;
      if (change >= 3) return 0.4;
      return 0.1;
    }

    double cloudFactor(String desc) {
      final d = desc.toLowerCase();
      if (d.contains('overcast') || d.contains('heavy')) return 0.9;
      if (d.contains('rain') || d.contains('snow')) return 0.8;
      if (d.contains('cloud') || d.contains('fog')) return 0.6;
      if (d.contains('partly') || d.contains('few')) return 0.3;
      if (d.contains('clear') || d.contains('sunny')) return 0.1;
      return 0.5;
    }

    final p = pressureFactor(current.pressure, hist: historical?.pressure);
    final h = humidityFactor(current.humidity);
    final t = temperatureFactor(current.tempC, histC: historical?.tempC);
    final c = cloudFactor(current.description);

    final contributions = {
      'pressure': p * weights['pressure']!,
      'humidity': h * weights['humidity']!,
      'temperature': t * weights['temperature']!,
      'cloud': c * weights['cloud']!,
    };
    final riskScore = (contributions.values.reduce((a, b) => a + b) * 100).round().clamp(0, 100);
    String level;
    if (riskScore >= 65) {
      level = 'high';
    } else if (riskScore >= 35) {
      level = 'medium';
    } else {
      level = 'low';
    }
    final description = level == 'high' ? '较高' : level == 'medium' ? '中等' : '较低';
    final prob = '$riskScore%';
    return RiskResult(
      riskScore: riskScore,
      riskLevel: level,
      riskDescription: '当前风险$description',
      probability: prob,
      factors: {
        'pressure': {'value': current.pressure, 'contribution': contributions['pressure']},
        'humidity': {'value': current.humidity, 'contribution': contributions['humidity']},
        'temperature': {'value': current.tempC, 'contribution': contributions['temperature']},
        'cloud': {'value': current.description, 'contribution': contributions['cloud']},
      },
    );
  }
}

