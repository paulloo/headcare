import 'package:flutter/material.dart';

class IntensitySlider extends StatelessWidget {
  final int value; // 1-10
  final ValueChanged<int> onChanged;
  const IntensitySlider({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Slider(
      value: value.toDouble(),
      onChanged: (v) => onChanged(v.round().clamp(1, 10)),
      min: 1,
      max: 10,
      divisions: 9,
      label: '$value',
    );
  }
}

