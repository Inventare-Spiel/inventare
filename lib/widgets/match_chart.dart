import 'package:flutter/material.dart';

import '../logic/match_series.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'common.dart';

/// Renditediagramm im Match mit Tabs 1 Std. / 6 Std. / ganzes Match.
class MatchChart extends StatefulWidget {
  final MatchSeries Function(ChartRange) series;
  final Color oppColor;
  final String oppName;
  const MatchChart({super.key, required this.series, required this.oppColor, required this.oppName});
  @override
  State<MatchChart> createState() => _MatchChartState();
}

class _MatchChartState extends State<MatchChart> {
  ChartRange _r = ChartRange.match;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final s = widget.series(_r);
    Widget leg(Color c, String t, double d, {bool dash = false}) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 12, height: dash ? 2 : 3, color: c),
        const SizedBox(width: 5),
        Text(t, style: TextStyle(fontSize: 12, color: p.sub)),
        const SizedBox(width: 4),
        Text(
          pct(d),
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.tone(d)),
        ),
      ],
    );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(app.tr('Rendite', 'Return'), style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          SegmentedButton<ChartRange>(
            showSelectedIcon: false,
            style: const ButtonStyle(visualDensity: VisualDensity.compact, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
            segments: [
              ButtonSegment(value: ChartRange.hour, label: Text(app.tr('1 Std.', '1 h'))),
              ButtonSegment(value: ChartRange.six, label: Text(app.tr('6 Std.', '6 h'))),
              ButtonSegment(value: ChartRange.match, label: Text(app.tr('Ganzes Match', 'Whole match'))),
            ],
            selected: {_r},
            onSelectionChanged: (v) => setState(() => _r = v.first),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              leg(p.acc, app.tr('Du', 'You'), s.dMe),
              leg(widget.oppColor, widget.oppName, s.dOpp),
              leg(p.sub, app.tr('Welt', 'World'), s.dBench, dash: true),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 150,
            child: CustomPaint(key: ValueKey(_r), painter: _ChartPainter(s, p.acc, widget.oppColor, p.sub, p.line2)),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [for (final t in s.ticks) Text(t, style: TextStyle(fontSize: 10, color: p.sub))],
          ),
        ],
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  final MatchSeries s;
  final Color me, opp, bench, grid;
  _ChartPainter(this.s, this.me, this.opp, this.bench, this.grid);

  @override
  void paint(Canvas canvas, Size size) {
    final a = s.me, b = s.opp, c = s.bench;
    final all = [...a, ...b, ...c].map((e) => e.$2);
    var lo = all.reduce((x, y) => x < y ? x : y), hi = all.reduce((x, y) => x > y ? x : y);
    lo = lo < 0 ? lo : 0;
    hi = hi > 0 ? hi : 0;
    final pad = (hi - lo) * .12 + 0.001;
    lo -= pad;
    hi += pad;
    Offset pt((double, double) e) => Offset(e.$1 * size.width, size.height - (e.$2 - lo) / (hi - lo) * size.height);
    final g = Paint()
      ..color = grid
      ..strokeWidth = 1;
    final y0 = size.height - (0 - lo) / (hi - lo) * size.height;
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, y0), Offset(x + 3, y0), g);
    }
    if (s.nowX < 1) {
      final nx = s.nowX * size.width;
      canvas.drawLine(Offset(nx, 0), Offset(nx, size.height), g);
      canvas.drawRect(Rect.fromLTRB(nx, 0, size.width, size.height), Paint()..color = grid.withValues(alpha: .08));
    }
    void line(List<(double, double)> l, Color col, double w, {bool dash = false}) {
      final path = Path()..moveTo(pt(l.first).dx, pt(l.first).dy);
      for (final e in l.skip(1)) {
        path.lineTo(pt(e).dx, pt(e).dy);
      }
      final paint = Paint()
        ..color = col
        ..strokeWidth = w
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round;
      if (!dash) {
        canvas.drawPath(path, paint);
        return;
      }
      for (final m in path.computeMetrics()) {
        for (var d = 0.0; d < m.length; d += 7) {
          canvas.drawPath(m.extractPath(d, d + 4), paint);
        }
      }
    }

    line(c, bench, 1.4, dash: true);
    line(b, opp, 2.2);
    line(a, me, 2.8);
    canvas.drawCircle(pt(a.last), 4.5, Paint()..color = me);
    canvas.drawCircle(pt(b.last), 3.5, Paint()..color = opp);
  }

  @override
  bool shouldRepaint(covariant _ChartPainter o) => o.s != s;
}
