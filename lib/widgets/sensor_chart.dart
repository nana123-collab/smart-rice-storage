import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

class SensorChart extends StatelessWidget {
  const SensorChart({super.key, required this.values, required this.color});
  final List<double> values;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (values.length < 2) {
      return SizedBox(
        height: 180,
        child: Center(
          child: Text('Grafik tampil setelah minimal 2 data diterima',
              textAlign: TextAlign.center, style: TextStyle(color: cs.onSurfaceVariant)),
        ),
      );
    }
    var minY = values.reduce(math.min);
    var maxY = values.reduce(math.max);
    if (maxY - minY < 1) {
      minY -= 1;
      maxY += 1;
    }
    final pad = (maxY - minY) * 0.15;
    final decimals = (maxY - minY) < 10 ? 1 : 0;
    const hidden = AxisTitles(sideTitles: SideTitles(showTitles: false));
    return SizedBox(
      height: 180,
      child: LineChart(LineChartData(
        minX: 0,
        maxX: (values.length - 1).toDouble(),
        minY: minY - pad,
        maxY: maxY + pad,
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => FlLine(color: cs.outlineVariant, strokeWidth: 1),
        ),
        titlesData: FlTitlesData(
          topTitles: hidden,
          rightTitles: hidden,
          bottomTitles: hidden,
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (v, meta) => SideTitleWidget(
                meta: meta,
                child: Text(v.toStringAsFixed(decimals),
                    style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
              ),
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: [for (var i = 0; i < values.length; i++) FlSpot(i.toDouble(), values[i])],
            isCurved: true,
            color: color,
            barWidth: 3,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(show: true, color: color.withValues(alpha: 0.15)),
          ),
        ],
      )),
    );
  }
}
