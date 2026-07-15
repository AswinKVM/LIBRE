import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../models/glucose_reading.dart';

/// A compact filled line chart, styled like the small glucose history
/// graph shown on Libre display units.
class SparklineChart extends StatelessWidget {
  const SparklineChart({
    super.key,
    required this.readings,
    required this.targetLow,
    required this.targetHigh,
    this.lineColor = Colors.white,
  });

  final List<GlucoseReading> readings;
  final int targetLow;
  final int targetHigh;
  final Color lineColor;

  @override
  Widget build(BuildContext context) {
    if (readings.isEmpty) {
      return const Center(
        child: Text(
          'No recent data',
          style: TextStyle(color: Colors.white70, fontSize: 12),
        ),
      );
    }

    final spots = <FlSpot>[
      for (var i = 0; i < readings.length; i++) FlSpot(i.toDouble(), readings[i].value),
    ];

    final values = readings.map((r) => r.value);
    final minY = (values.reduce((a, b) => a < b ? a : b) - 20).clamp(0, double.infinity);
    final maxY = values.reduce((a, b) => a > b ? a : b) + 20;

    return LineChart(
      LineChartData(
        minY: minY.toDouble(),
        maxY: maxY,
        gridData: const FlGridData(show: false),
        titlesData: const FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        lineTouchData: const LineTouchData(enabled: false),
        rangeAnnotations: RangeAnnotations(
          horizontalRangeAnnotations: [
            HorizontalRangeAnnotation(
              y1: targetLow.toDouble(),
              y2: targetHigh.toDouble(),
              color: Colors.white.withOpacity(0.08),
            ),
          ],
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            curveSmoothness: 0.25,
            color: lineColor,
            barWidth: 2,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  lineColor.withOpacity(0.35),
                  lineColor.withOpacity(0.0),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
