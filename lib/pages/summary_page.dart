import 'package:flutter/material.dart';
import '../data/attack_repository.dart';
import '../models/attack.dart';

class SummaryPage extends StatefulWidget {
  const SummaryPage({super.key});

  @override
  State<SummaryPage> createState() => _SummaryPageState();
}

class _SummaryPageState extends State<SummaryPage> {
  String _summary = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final attacks = await attackRepository.getAttacksOfMonth(DateTime.now());
    final count = attacks.length;
    final commonTimeRange = _calcMostCommonTime(attacks);
    setState(() {
      _summary = '你记录了 $count 次头痛\n大多发生在 $commonTimeRange';
    });
  }

  String _calcMostCommonTime(List<Attack> items) {
    if (items.isEmpty) return '未知时段';
    final hourBuckets = <int, int>{};
    for (final a in items) {
      final h = a.startTime.hour;
      hourBuckets[h] = (hourBuckets[h] ?? 0) + 1;
    }
    final most = hourBuckets.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
    if (most >= 6 && most < 12) return '上午';
    if (most >= 12 && most < 18) return '下午';
    if (most >= 18 && most < 24) return '晚上';
    return '凌晨';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('月度总结')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('这个月'),
              const SizedBox(height: 8),
              Text(_summary),
            ],
          ),
        ),
      ),
    );
  }
}

