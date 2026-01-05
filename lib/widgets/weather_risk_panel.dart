import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/weather_service.dart';

class WeatherRiskPanel extends StatefulWidget {
  final String? city;
  const WeatherRiskPanel({super.key, this.city});

  @override
  State<WeatherRiskPanel> createState() => _WeatherRiskPanelState();
}

class _WeatherRiskPanelState extends State<WeatherRiskPanel> {
  final _svc = WeatherService();
  Future<(WeatherData, RiskResult)>? _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<(WeatherData, RiskResult)> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final savedCity = prefs.getString('city');
    final w = await _svc.fetchCurrent(savedCity ?? widget.city);
    final r = _svc.calculateRisk(w);
    return (w, r);
  }

  Color _levelColor(BuildContext context, String level) {
    final cs = Theme.of(context).colorScheme;
    switch (level) {
      case 'high':
        return const Color(0xFFE85D75);
      case 'medium':
        return cs.primary;
      default:
        return cs.tertiary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<(WeatherData, RiskResult)>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.all(8),
            child: SizedBox(height: 56, child: Center(child: CircularProgressIndicator())),
          );
        }
        if (snap.hasError) {
          return Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('天气数据获取失败', style: TextStyle(color: Theme.of(context).colorScheme.error)),
                const SizedBox(height: 6),
                FilledButton.tonal(
                  onPressed: () => setState(() => _future = _load()),
                  child: const Text('重试'),
                ),
              ],
            ),
          );
        }
        final (w, r) = snap.data!;
        final cs = Theme.of(context).colorScheme;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: _levelColor(context, r.riskLevel),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(r.riskDescription, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 10),
                Text('发病概率: ${r.probability}', style: TextStyle(color: cs.onSurfaceVariant)),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 6,
              children: [
                _Chip(text: (w.cityName ?? '城市未知')),
                _Chip(text: '气压 ${w.pressure} hPa'),
                _Chip(text: '湿度 ${w.humidity}%'),
                _Chip(text: '温度 ${w.tempC.toStringAsFixed(1)}℃'),
                _Chip(text: w.description),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _Chip extends StatelessWidget {
  final String text;
  const _Chip({required this.text});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: cs.secondaryContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(text, style: TextStyle(color: cs.onSecondaryContainer, fontWeight: FontWeight.w600)),
    );
  }
}
