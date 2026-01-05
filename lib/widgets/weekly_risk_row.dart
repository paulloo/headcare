import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class DayRisk {
  final DateTime date;
  final int score; // 0-100
  DayRisk(this.date, this.score);
}

class WeeklyRiskRow extends StatefulWidget {
  const WeeklyRiskRow({super.key});

  @override
  State<WeeklyRiskRow> createState() => _WeeklyRiskRowState();
}

class _WeeklyRiskRowState extends State<WeeklyRiskRow> {
  Future<List<DayRisk>>? _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<DayRisk>> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final city = prefs.getString('city') ?? (dotenv.env['OWM_CITY'] ?? 'Suzhou');
    final apiKey = dotenv.env['OWM_API_KEY'] ?? '';
    final uri = Uri.parse('https://api.openweathermap.org/data/2.5/forecast?q=${Uri.encodeComponent(city)}&appid=$apiKey&units=metric');
    final resp = await http.get(uri).timeout(const Duration(seconds: 8));
    if (resp.statusCode != 200) {
      throw Exception('获取预报失败: ${resp.statusCode}');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final List<dynamic> list = data['list'] as List<dynamic>;
    final Map<DateTime, List<Map<String, dynamic>>> byDay = {};
    for (final item in list) {
      final m = item as Map<String, dynamic>;
      final dt = DateTime.fromMillisecondsSinceEpoch(((m['dt'] ?? 0) as num).toInt() * 1000, isUtc: true).toLocal();
      final key = DateTime(dt.year, dt.month, dt.day);
      (byDay[key] ??= []).add(m);
    }
    final days = byDay.keys.toList()..sort();
    final out = <DayRisk>[];
    for (final d in days.take(7)) {
      var maxScore = 0;
      for (final m in byDay[d]!) {
        final s = _riskScoreFor(m);
        if (s > maxScore) maxScore = s;
      }
      out.add(DayRisk(d, maxScore));
    }
    return out;
  }

  int _riskScoreFor(Map<String, dynamic> item) {
    final main = item['main'] as Map<String, dynamic>;
    final weatherList = (item['weather'] as List).cast<Map<String, dynamic>>();
    final desc = (weatherList.isNotEmpty ? weatherList.first['description'] : '')?.toString().toLowerCase() ?? '';
    final pressure = (main['pressure'] as num).toInt();
    final humidity = (main['humidity'] as num).toInt();
    final tempC = (main['temp'] as num).toDouble();

    double pressureFactor(int p) {
      if (p < 1005) return 0.9;
      if (p < 1013) return 0.6;
      if (p < 1020) return 0.3;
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

    double temperatureFactor(double t) {
      if (t < 0 || t > 30) return 0.7;
      if (t < 5 || t > 25) return 0.4;
      return 0.1;
    }

    double cloudFactor(String d) {
      if (d.contains('overcast') || d.contains('heavy')) return 0.9;
      if (d.contains('rain') || d.contains('snow')) return 0.8;
      if (d.contains('cloud') || d.contains('fog')) return 0.6;
      if (d.contains('partly') || d.contains('few')) return 0.3;
      if (d.contains('clear') || d.contains('sunny')) return 0.1;
      return 0.5;
    }

    const w = {'pressure': 0.40, 'humidity': 0.25, 'temperature': 0.20, 'cloud': 0.15};
    final score = (pressureFactor(pressure) * w['pressure']! +
            humidityFactor(humidity) * w['humidity']! +
            temperatureFactor(tempC) * w['temperature']! +
            cloudFactor(desc) * w['cloud']!) *
        100.0;
    return score.round().clamp(0, 100);
  }

  Color _bgForScore(int score) {
    if (score >= 65) return const Color(0xFFE85D75); // High
    if (score >= 35) return const Color(0xFFFFC107); // Moderate
    return const Color(0xFF69E6AC); // Low
  }

  String _dowShort(DateTime d) {
    const days = ['日', '一', '二', '三', '四', '五', '六'];
    return days[d.weekday % 7];
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<DayRisk>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const SizedBox(
              height: 40,
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)));
        }
        if (snap.hasError || !snap.hasData || snap.data!.isEmpty) {
          return const Text('暂无预报');
        }
        final items = snap.data!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(items.length.clamp(0, 7), (i) {
                final it = items[i];
                final bg = _bgForScore(it.score);
                final on = ThemeData.estimateBrightnessForColor(bg) ==
                        Brightness.dark
                    ? Colors.white
                    : Colors.black;
                return Column(
                  children: [
                    Text('周${_dowShort(it.date)}',
                        style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant)),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(999)),
                      child: Text('${it.date.day}',
                          style: TextStyle(
                              color: on, fontWeight: FontWeight.w700)),
                    ),
                  ],
                );
              }),
            ),
            const SizedBox(height: 8),
            const _LegendRow(),
          ],
        );
      },
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow();
  @override
  Widget build(BuildContext context) {
    return Row(
      children: const [
        Text('Legend:'),
        SizedBox(width: 8),
        _LegendItem(color: Color(0xFF69E6AC), label: 'Low'),
        SizedBox(width: 12),
        _LegendItem(color: Color(0xFFFFC107), label: 'Moderate'),
        SizedBox(width: 12),
        _LegendItem(color: Color(0xFFE85D75), label: 'High'),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendItem({required this.color, required this.label});
  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 6),
      Text(label),
    ]);
  }
}

