import 'package:flutter/material.dart';

class PulsingFab extends StatefulWidget {
  final VoidCallback onPressed;
  const PulsingFab({super.key, required this.onPressed});

  @override
  State<PulsingFab> createState() => _PulsingFabState();
}

class _PulsingFabState extends State<PulsingFab>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      width: 96,
      height: 96,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) {
              final t = _ctrl.value; // 0..1
              final scale = 1.0 + t * 1.3; // softer wave
              final opacity = (1.0 - t).clamp(0.0, 1.0) * 0.25;
              return Transform.scale(
                scale: scale,
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: cs.primary.withOpacity(opacity),
                    shape: BoxShape.circle,
                  ),
                ),
              );
            },
          ),
          AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) {
              final t = (_ctrl.value + 0.5) % 1.0;
              final scale = 1.0 + t * 1.0;
              final opacity = (1.0 - t).clamp(0.0, 1.0) * 0.18;
              return Transform.scale(
                scale: scale,
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: cs.primary.withOpacity(opacity),
                    shape: BoxShape.circle,
                  ),
                ),
              );
            },
          ),
          FloatingActionButton.large(
            onPressed: widget.onPressed,
            shape: const CircleBorder(),
            // backgroundColor: cs.primary,
            // foregroundColor: cs.onPrimary,
            splashColor: cs.onPrimary.withOpacity(0.18), // softer tap effect
            child: const Icon(Icons.bolt, size: 28),
          ),
        ],
      ),
    );
  }
}
