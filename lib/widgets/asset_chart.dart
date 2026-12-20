import 'dart:math';

import 'package:flutter/material.dart';

import '../logic/intraday.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'common.dart';

/// Zeiträume für den Kursverlauf eines Werts.
enum AssetRange { day, week, year, max }

/// Kursverlauf eines Werts: 1 Tag und 1 Woche aus den Tageskursen (5 Minuten bzw. 30 Minuten),
/// 1 Jahr und Max aus den Monatskursen, dazwischen tageweise fein aufgelöst.
class AssetChart extends StatefulWidget {
  final Asset asset;
  const AssetChart({super.key, required this.asset});
  @override
  State<AssetChart> createState() => _AssetChartState();
}

class _AssetChartState extends State<AssetChart> {
  AssetRange _r = AssetRange.day;
  final _cache = <AssetRange, Future<List<double>>>{};

  Future<List<double>> _load(AppState app, AssetRange r) => _cache.putIfAbsent(r, () async {
    final a = widget.asset;
    final now = DateTime.now();
    switch (r) {
      case AssetRange.day:
        return Intraday.path(a.symbol, a.assetClass, now.subtract(const Duration(days: 1)), 24 * Intraday.stepsPerHour);
      case AssetRange.week:
        final p = Intraday.path(a.symbol, a.assetClass, now.subtract(const Duration(days: 7)), 7 * 24 * Intraday.stepsPerHour);
        return [for (var i = 0; i < p.length; i += 6) p[i], p.last];
      case AssetRange.year:
      case AssetRange.max:
        final months = r == AssetRange.year ? 12 : 120;
        final px = (await app.prices.monthly({a.symbol}, months))[a.symbol] ?? const [];
        if (px.length < 2) return const [0.0];
        return _daily(px.map((e) => e.close).toList(), r == AssetRange.year ? 21 : 3, a);
    }
  });

  /// Zwischen Monatskursen tageweise auffüllen (feste Brownsche Brücke, damit der Verlauf natürlich aussieht).
  static List<double> _daily(List<double> m, int perMonth, Asset a) {
    final (vol, _, _) = Intraday.profile(a.assetClass);
    final rnd = Random(a.symbol.codeUnits.fold<int>(3, (h, c) => (h * 31 + c) & 0x3fffffff));
    final out = <double>[];
    for (var i = 0; i + 1 < m.length; i++) {
      final l0 = log(m[i]), l1 = log(m[i + 1]);
      final w = <double>[0];
      for (var k = 1; k <= perMonth; k++) {
        final u1 = max(rnd.nextDouble(), 1e-9), u2 = rnd.nextDouble();
        w.add(w.last + sqrt(-2 * log(u1)) * cos(2 * pi * u2) * vol * sqrt(21 / perMonth));
      }
      for (var k = 0; k < perMonth; k++) {
        out.add(l0 + (l1 - l0) * k / perMonth + w[k] - w[perMonth] * k / perMonth);
      }
    }
    out.add(log(m.last));
    final base = out.first;
    return [for (final v in out) exp(v - base) - 1];
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final labels = app.lang == 'en' ? const ['Day', 'Week', 'Year', 'Max'] : const ['Tag', 'Woche', 'Jahr', 'Max'];
    return FutureBuilder<List<double>>(
      future: _load(app, _r),
      builder: (context, snap) {
        final d = snap.data ?? const <double>[];
        final ch = d.isEmpty ? 0.0 : (1 + d.last) / (1 + d.first) - 1;
        final col = ch >= 0 ? p.up : p.down;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(app.tr('Kursverlauf', 'Price history'), style: const TextStyle(fontWeight: FontWeight.w700)),
                const Spacer(),
                if (d.isNotEmpty)
                  Text(
                    pct(ch),
                    style: TextStyle(fontWeight: FontWeight.w800, color: col),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 120,
              child: d.length < 2
                  ? Center(child: Label(snap.connectionState == ConnectionState.done ? app.tr('Keine Daten', 'No data') : '…'))
                  : CustomPaint(painter: _LinePainter(d, col, p.line2), size: Size.infinite),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final r in AssetRange.values)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: ChoiceChip(
                        key: Key('range-${r.name}'),
                        label: SizedBox(
                          width: double.infinity,
                          child: Text(labels[r.index], textAlign: TextAlign.center),
                        ),
                        selected: _r == r,
                        showCheckmark: false,
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) => setState(() => _r = r),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _LinePainter extends CustomPainter {
  final List<double> d;
  final Color c, grid;
  _LinePainter(this.d, this.c, this.grid);

  @override
  void paint(Canvas canvas, Size s) {
    final lo = d.reduce(min), hi = d.reduce(max);
    final span = max(hi - lo, 1e-6);
    Offset at(int i) => Offset(i / (d.length - 1) * s.width, s.height - 4 - (d[i] - lo) / span * (s.height - 8));
    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < d.length; i++) {
      final o = at(i);
      path.lineTo(o.dx, o.dy);
    }
    // Startlinie
    final y0 = at(0).dy;
    canvas.drawLine(
      Offset(0, y0),
      Offset(s.width, y0),
      Paint()
        ..color = grid
        ..strokeWidth = 1,
    );
    final fill = Path.from(path)
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [c.withValues(alpha: 0.28), c.withValues(alpha: 0.0)],
        ).createShader(Offset.zero & s),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = c
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_LinePainter o) => o.d != d || o.c != c;
}
