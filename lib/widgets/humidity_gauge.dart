import 'package:flutter/material.dart';
import '../models/status.dart';

class HumidityGauge extends StatelessWidget {
  const HumidityGauge({super.key, required this.value, required this.level});
  final double? value;
  final Level level;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 88,
        height: 88,
        child: Stack(alignment: Alignment.center, children: [
          SizedBox.expand(
            child: CircularProgressIndicator(
              value: ((value ?? 0) / 100).clamp(0.0, 1.0),
              strokeWidth: 9,
              color: level.color,
              backgroundColor: level.color.withValues(alpha: 0.15),
            ),
          ),
          Text(value == null ? '--' : '${value!.toStringAsFixed(1)}%',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        ]),
      );
}
