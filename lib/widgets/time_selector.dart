import 'package:flutter/material.dart';

enum _TimeMode { now, ago, custom }

class TimeSelector extends StatefulWidget {
  final String label;
  final DateTime initial;
  final ValueChanged<DateTime> onChanged;
  final List<Duration> quickAgo; // quick presets like 15m, 1h
  final Duration maxAgo; // slider range

  const TimeSelector({
    super.key,
    required this.label,
    required this.initial,
    required this.onChanged,
    this.quickAgo = const [
      Duration(minutes: 15),
      Duration(minutes: 30),
      Duration(hours: 1),
      Duration(hours: 2),
    ],
    this.maxAgo = const Duration(hours: 12),
  });

  @override
  State<TimeSelector> createState() => _TimeSelectorState();
}

class _TimeSelectorState extends State<TimeSelector> {
  late _TimeMode _mode;
  late DateTime _value;
  double _agoMinutes = 0; // slider value in minutes

  @override
  void initState() {
    super.initState();
    _value = widget.initial;
    _mode = _inferModeFromInitial();
  }

  _TimeMode _inferModeFromInitial() {
    final now = DateTime.now();
    final diff = now.difference(widget.initial);
    if (diff.inMinutes.abs() <= 1) return _TimeMode.now;
    if (diff.isNegative) return _TimeMode.custom; // future -> custom
    if (diff <= widget.maxAgo) {
      _agoMinutes = diff.inMinutes.toDouble();
      return _TimeMode.ago;
    }
    return _TimeMode.custom;
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  String _formatDateTime(DateTime dt) {
    return '${dt.year}-${_two(dt.month)}-${_two(dt.day)} ${_two(dt.hour)}:${_two(dt.minute)}';
  }

  String _agoLabel(double minutes) {
    final m = minutes.round();
    if (m < 60) return '$m 分钟前';
    final h = m ~/ 60;
    final rm = m % 60;
    if (rm == 0) return '$h 小时前';
    return '$h 小时 $rm 分钟前';
  }

  Future<void> _pickCustom() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _value,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 1),
    );
    if (d == null) return;
    if (!mounted) return;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_value),
    );
    if (t == null) return;
    if (!mounted) return;
    final next = DateTime(d.year, d.month, d.day, t.hour, t.minute);
    setState(() => _value = next);
    widget.onChanged(next);
  }

  void _setNow() {
    final next = DateTime.now();
    setState(() {
      _mode = _TimeMode.now;
      _value = next;
      _agoMinutes = 0;
    });
    widget.onChanged(next);
  }

  void _setAgo(Duration d) {
    final next = DateTime.now().subtract(d);
    setState(() {
      _mode = _TimeMode.ago;
      _value = next;
      _agoMinutes = d.inMinutes.toDouble();
    });
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final chipStyle = OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      side: BorderSide(color: cs.outlineVariant),
      visualDensity: VisualDensity.compact,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.tonal(
              onPressed: _setNow,
              child: const Text('现在'),
            ),
            for (final d in widget.quickAgo)
              OutlinedButton(
                onPressed: () => _setAgo(d),
                style: chipStyle,
                child: Text(_agoLabel(d.inMinutes.toDouble())),
              ),
            OutlinedButton(
              onPressed: () {
                setState(() => _mode = _TimeMode.custom);
                _pickCustom();
              },
              style: chipStyle,
              child: const Text('自定义…'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_mode == _TimeMode.ago) ...[
          Text(_agoLabel(_agoMinutes), style: TextStyle(color: cs.onSurfaceVariant)),
          Slider(
            value: _agoMinutes,
            min: 0,
            max: widget.maxAgo.inMinutes.toDouble(),
            divisions: (widget.maxAgo.inMinutes / 5).round(),
            label: _agoLabel(_agoMinutes),
            onChanged: (v) {
              setState(() => _agoMinutes = v);
              final next = DateTime.now().subtract(Duration(minutes: _agoMinutes.round()));
              _value = next;
              widget.onChanged(next);
            },
          ),
        ],
        if (_mode != _TimeMode.ago) ...[
          Text(_formatDateTime(_value), style: TextStyle(color: cs.onSurfaceVariant)),
        ],
      ],
    );
  }
}
