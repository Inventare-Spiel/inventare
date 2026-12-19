import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';

/// Linienchart: eigener Index (Limette, Fläche) gegen Benchmark (grau, gestrichelt).
/// Beide Reihen werden auf 100 normiert.
class PerfChart extends StatelessWidget {
  final List<PricePoint> mine;
  final List<PricePoint> bench;
  final double height;
  const PerfChart({super.key, required this.mine, required this.bench, this.height = 190});

  List<FlSpot> _norm(List<PricePoint> s) => [for (var i = 0; i < s.length; i++) FlSpot(i.toDouble(), s[i].close / s.first.close * 100)];

  @override
  Widget build(BuildContext context) {
    final a = _norm(mine), b = _norm(bench);
    final p = context.pal;
    return SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
          gridData: FlGridData(
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) => FlLine(color: p.line, strokeWidth: 1, dashArray: [2, 4]),
          ),
          titlesData: const FlTitlesData(show: false),
          borderData: FlBorderData(show: false),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => p.card2,
              getTooltipItems: (spots) => [
                for (final s in spots)
                  LineTooltipItem(
                    '${s.barIndex == 0 ? 'Index' : 'MSCI World'} ${pct((s.y - 100) / 100)}',
                    TextStyle(color: s.barIndex == 0 ? p.acc : p.sub, fontSize: 12),
                  ),
              ],
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: a,
              isCurved: true,
              curveSmoothness: 0.2,
              color: p.acc,
              barWidth: 2.4,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [p.up.withValues(alpha: 0.28), p.up.withValues(alpha: 0)],
                ),
              ),
            ),
            LineChartBarData(
              spots: b,
              isCurved: true,
              curveSmoothness: 0.2,
              color: p.sub,
              barWidth: 1.6,
              dashArray: const [4, 4],
              dotData: const FlDotData(show: false),
            ),
          ],
        ),
      ),
    );
  }
}

class ChartLegend extends StatelessWidget {
  const ChartLegend({super.key});
  @override
  Widget build(BuildContext context) =>
      Row(children: [_Dot(context.pal.acc, context.tr('Mein Index', 'My index')), const SizedBox(width: 16), _Dot(context.pal.sub, 'MSCI World')]);
}

class _Dot extends StatelessWidget {
  final Color c;
  final String t;
  const _Dot(this.c, this.t);
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 14,
        height: 3,
        decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(2)),
      ),
      const SizedBox(width: 6),
      Text(t, style: TextStyle(fontSize: 13, color: context.pal.sub)),
    ],
  );
}
