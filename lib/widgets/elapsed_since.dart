import 'dart:async';
import 'package:flutter/material.dart';

class _ElapsedText extends StatelessWidget {
  final Duration d;
  const _ElapsedText(this.d);

  String _fmt(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    if (h <= 0) return '$m 分钟';
    return '$h 小时 $m 分钟';
  }

  @override
  Widget build(BuildContext context) {
    return Text('已持续 ${_fmt(d)}', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant));
  }
}

class _Ticker extends StatefulWidget {
  final DateTime start;
  const _Ticker({required this.start});

  @override
  State<_Ticker> createState() => _TickerState();
}

class _TickerState extends State<_Ticker> {
  late Timer _timer;
  Duration _elapsed = Duration.zero;

  @override
  void initState() {
    super.initState();
    _elapsed = DateTime.now().difference(widget.start);
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (!mounted) return;
      setState(() {
        _elapsed = DateTime.now().difference(widget.start);
      });
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _ElapsedText(_elapsed);
}

class ElapsedSince extends StatelessWidget {
  final DateTime start;
  const ElapsedSince({super.key, required this.start});

  @override
  Widget build(BuildContext context) {
    return _Ticker(start: start);
  }
}

