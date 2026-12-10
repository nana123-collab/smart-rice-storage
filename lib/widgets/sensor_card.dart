import 'package:flutter/material.dart';
import '../models/status.dart';

class StatusChip extends StatelessWidget {
  const StatusChip(this.level, this.text, {super.key});
  final Level level;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: level.color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.circle, size: 8, color: level.color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(text,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: level.color)),
          ),
        ]),
      );
}

class SensorCard extends StatelessWidget {
  const SensorCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.unit,
    required this.level,
    required this.status,
    this.note,
    this.visual,
  });

  final IconData icon;
  final String label, value, unit, status;
  final Level level;
  final String? note;
  final Widget? visual;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, color: level.color),
            const SizedBox(width: 8),
            Expanded(child: Text(label, style: t.titleSmall)),
          ]),
          const SizedBox(height: 12),
          if (visual != null)
            Center(child: visual)
          else
            Text.rich(TextSpan(children: [
              TextSpan(text: value, style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
              TextSpan(text: ' $unit', style: t.bodyMedium),
            ])),
          const SizedBox(height: 10),
          StatusChip(level, status),
          if (note != null) ...[
            const SizedBox(height: 8),
            Text(note!, style: t.bodySmall),
          ],
        ]),
      ),
    );
  }
}
