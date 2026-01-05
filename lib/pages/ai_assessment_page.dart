import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/attack_repository.dart';
import '../services/weather_service.dart';
import '../services/ai_service.dart';

class AiAssessmentPage extends StatefulWidget {
  const AiAssessmentPage({super.key});

  @override
  State<AiAssessmentPage> createState() => _AiAssessmentPageState();
}

class _AiAssessmentPageState extends State<AiAssessmentPage> {
  Future<AiAssessmentReport>? _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<AiAssessmentReport> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final nickname = prefs.getString('nickname');
    final region = prefs.getString('city');
    final weather = WeatherService();
    final service = LocalAiService(attackRepository);
    return service.generate(AiAssessmentInput(
      nickname: nickname,
      region: region,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI 诊断评估')),
      body: FutureBuilder<AiAssessmentReport>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snap.hasData) {
            return const Center(child: Text('生成失败'));
          }
          final r = snap.data!;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.title, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(r.summary),
                const SizedBox(height: 16),
                Text('重点观察', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                ...r.highlights.map((e) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('• '),
                          Expanded(child: Text(e)),
                        ],
                      ),
                    )),
                const SizedBox(height: 16),
                Text('建议与计划', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                ...r.suggestions.map((e) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('• '),
                          Expanded(child: Text(e)),
                        ],
                      ),
                    )),
              ],
            ),
          );
        },
      ),
    );
  }
}

