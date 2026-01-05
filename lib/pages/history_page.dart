import 'package:flutter/material.dart';
import '../data/attack_repository.dart';
import '../models/attack.dart';
import '../widgets/time_selector.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  List<Attack> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await attackRepository.getAllAttacks();
    setState(() => _items = list);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('历史记录')),
      body: SafeArea(
        child: ListView.builder(
          itemCount: _items.length,
          itemBuilder: (context, index) {
            final a = _items[index];
            final date = '${a.startTime.year}-${a.startTime.month.toString().padLeft(2, '0')}-${a.startTime.day.toString().padLeft(2, '0')} ${a.startTime.hour.toString().padLeft(2, '0')}:${a.startTime.minute.toString().padLeft(2, '0')}';
            return ListTile(
              title: Text(date),
              subtitle: Text('强度 ${a.intensity} / 10'),
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => AttackDetailPage(attack: a)),
                );
                if (!mounted) return;
                _load();
              },
            );
          },
        ),
      ),
    );
  }
}

class AttackDetailPage extends StatefulWidget {
  final Attack attack;
  const AttackDetailPage({super.key, required this.attack});

  @override
  State<AttackDetailPage> createState() => _AttackDetailPageState();
}

class _AttackDetailPageState extends State<AttackDetailPage> {
  late int _intensity;
  late DateTime _startTime;
  DateTime? _endTime;
  bool _ongoing = true;

  @override
  void initState() {
    super.initState();
    _intensity = widget.attack.intensity;
    _startTime = widget.attack.startTime;
    _endTime = widget.attack.endTime;
    _ongoing = _endTime == null;
  }

  Future<void> _save() async {
    if (!_ongoing && _endTime != null && _startTime.isAfter(_endTime!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('结束时间不能早于开始时间')),
      );
      return;
    }
    final updated = Attack(
      id: widget.attack.id,
      startTime: _startTime,
      intensity: _intensity,
      endTime: _ongoing ? null : _endTime ?? DateTime.now(),
      symptoms: widget.attack.symptoms,
      triggers: widget.attack.triggers,
    );
    await attackRepository.updateAttack(updated);
    if (!mounted) return;
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('删除记录'),
        content: const Text('确定要删除这条记录吗？此操作不可恢复。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('取消')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await attackRepository.deleteAttack(widget.attack.id);
      if (!mounted) return;
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('记录详情'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: _delete,
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('强度'),
              const SizedBox(height: 4),
              Slider(
                value: _intensity.toDouble(),
                min: 1,
                max: 10,
                divisions: 9,
                label: '$_intensity',
                onChanged: (v) => setState(() => _intensity = v.round()),
              ),
              const Divider(),
              _DetailTimeEditors(
                start: _startTime,
                ongoing: _ongoing,
                end: _endTime,
                onStartChanged: (dt) => setState(() => _startTime = dt),
                onOngoingChanged: (v) => setState(() {
                  _ongoing = v;
                  if (v) _endTime = null;
                }),
                onEndChanged: (dt) => setState(() => _endTime = dt),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: FilledButton(onPressed: _save, child: const Text('保存修改')),
              )
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailTimeEditors extends StatelessWidget {
  final DateTime start;
  final bool ongoing;
  final DateTime? end;
  final ValueChanged<DateTime> onStartChanged;
  final ValueChanged<bool> onOngoingChanged;
  final ValueChanged<DateTime> onEndChanged;
  const _DetailTimeEditors({
    required this.start,
    required this.ongoing,
    required this.end,
    required this.onStartChanged,
    required this.onOngoingChanged,
    required this.onEndChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TimeSelector(label: '开始时间', initial: start, onChanged: onStartChanged),
        const SizedBox(height: 16),
        Row(
          children: [
            const Text('仍在疼'),
            const SizedBox(width: 8),
            Switch(value: ongoing, onChanged: onOngoingChanged),
          ],
        ),
        if (!ongoing) ...[
          TimeSelector(
            label: '结束时间',
            initial: end ?? DateTime.now(),
            onChanged: onEndChanged,
          ),
        ],
      ],
    );
  }
}

