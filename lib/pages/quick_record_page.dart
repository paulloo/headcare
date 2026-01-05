import 'package:flutter/material.dart';
import '../data/attack_repository.dart';
import '../models/attack.dart';
import '../widgets/intensity_slider.dart';
import '../widgets/primary_button.dart';
import '../widgets/time_selector.dart';
import '../widgets/elapsed_since.dart';
import 'package:uuid/uuid.dart';

class QuickRecordPage extends StatefulWidget {
  const QuickRecordPage({super.key});

  @override
  State<QuickRecordPage> createState() => _QuickRecordPageState();
}

class _QuickRecordPageState extends State<QuickRecordPage> {
  int intensity = 3;
  DateTime _startTime = DateTime.now();
  bool _ongoing = true;
  DateTime? _endTime;
  Attack? _existing;

  @override
  void initState() {
    super.initState();
    _loadExisting();
  }

  Future<void> _loadExisting() async {
    final a = await attackRepository.getOngoingAttack();
    if (!mounted) return;
    if (a != null) {
      setState(() {
        _existing = a;
        _startTime = a.startTime;
        intensity = a.intensity;
        _ongoing = true; // still ongoing
        _endTime = null;
      });
    }
  }

  Future<void> _save() async {
    // Validate times
    if (!_ongoing && _endTime != null && _startTime.isAfter(_endTime!)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('结束时间不能早于开始时间')));
      return;
    }

    if (_existing != null) {
      // Update existing ongoing record
      final updated = Attack(
        id: _existing!.id,
        startTime: _startTime,
        intensity: intensity,
        endTime: _ongoing ? null : _endTime ?? DateTime.now(),
        symptoms: _existing!.symptoms,
        triggers: _existing!.triggers,
      );
      await attackRepository.updateAttack(updated);
    } else {
      final attack = Attack(
        id: const Uuid().v4(),
        startTime: _startTime,
        intensity: intensity,
        endTime: _ongoing ? null : _endTime ?? DateTime.now(),
      );
      await attackRepository.insertAttack(attack);
    }
    if (!mounted) return;
    Navigator.pop(context);
  }

  Future<void> _endNow() async {
    if (_existing == null) return;
    final updated = Attack(
      id: _existing!.id,
      startTime: _startTime,
      intensity: intensity,
      endTime: DateTime.now(),
      symptoms: _existing!.symptoms,
      triggers: _existing!.triggers,
    );
    await attackRepository.updateAttack(updated);
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('快速记录')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('现在有多难受？'),
              const SizedBox(height: 8),
              Text(
                '$intensity / 10',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              IntensitySlider(
                value: intensity,
                onChanged: (v) => setState(() => intensity = v),
              ),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 8),
              if (_existing != null) ...[
                _ReadOnlyTime(label: '开始时间', value: _startTime),
              ] else ...[
                TimeSelector(
                  label: '开始时间',
                  initial: _startTime,
                  onChanged: (dt) => setState(() => _startTime = dt),
                ),
              ],
              if (_existing != null && _ongoing) ...[
                const SizedBox(height: 8),
                ElapsedSince(start: _startTime),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  const Text('仍在疼'),
                  const SizedBox(width: 8),
                  Switch(
                    value: _ongoing,
                    onChanged: (v) => setState(() {
                      _ongoing = v;
                      if (_ongoing) _endTime = null;
                    }),
                  ),
                ],
              ),
              if (_existing != null && _ongoing) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.tonal(
                    onPressed: _endNow,
                    child: const Text('结束现在'),
                  ),
                ),
              ],
              if (!_ongoing) ...[
                TimeSelector(
                  label: '结束时间',
                  initial: DateTime.now(),
                  onChanged: (dt) => _endTime = dt,
                  quickAgo: const [
                    Duration(minutes: 15),
                    Duration(minutes: 30),
                    Duration(hours: 1),
                    Duration(hours: 2),
                  ],
                ),
              ],
              const Spacer(),
              PrimaryButton('记下来', onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReadOnlyTime extends StatelessWidget {
  final String label;
  final DateTime value;
  const _ReadOnlyTime({required this.label, required this.value});

  String _fmt(DateTime dt) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${dt.year}-${two(dt.month)}-${two(dt.day)} ${two(dt.hour)}:${two(dt.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: cs.surfaceContainerHighest.withOpacity(0.3),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Icon(Icons.lock_clock, size: 18),
              const SizedBox(width: 8),
              Text(_fmt(value)),
              const Spacer(),
              Text('不可更改', style: TextStyle(color: cs.onSurfaceVariant)),
            ],
          ),
        ),
      ],
    );
  }
}
