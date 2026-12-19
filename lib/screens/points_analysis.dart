import 'package:flutter/material.dart';

import '../logic/points_stats.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'match.dart' show lpText;

/// Woher deine Punkte kommen, über alle beendeten Matches. Absolut oder relativ.
class PointsAnalysisScreen extends StatefulWidget {
  const PointsAnalysisScreen({super.key});
  @override
  State<PointsAnalysisScreen> createState() => _PointsAnalysisScreenState();
}

class _PointsAnalysisScreenState extends State<PointsAnalysisScreen> {
  bool _relative = false;

  static const _colors = {
    PointsCat.wins: Color(0xFF2EE68A),
    PointsCat.margin: Color(0xFF5EEAD4),
    PointsCat.bench: Color(0xFF60A5FA),
    PointsCat.buildings: Color(0xFFFBBF24),
    PointsCat.draws: Color(0xFFA78BFA),
    PointsCat.losses: Color(0xFFFF5A5F),
  };

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final st = pointsStats(app.matches, app.perks);
    final maxAbs = st.byCat.values.fold<int>(1, (a, v) => v.abs() > a ? v.abs() : a);
    String val(PointsCat c) {
      final v = st.byCat[c] ?? 0;
      if (!_relative) return lpText(v);
      final s = (st.share(c) * 100).abs().toStringAsFixed(1);
      return '${v < 0 ? '−' : ''}${app.lang == 'en' ? s : s.replaceAll('.', ',')} %';
    }

    return Scaffold(
      appBar: AppBar(title: Text(app.tr('Punkte-Analyse', 'Points analysis'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
        children: [
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(value: false, label: Text(app.tr('Absolut', 'Absolute'))),
              ButtonSegment(value: true, label: Text(app.tr('Relativ', 'Relative'))),
            ],
            selected: {_relative},
            onSelectionChanged: (s) => setState(() => _relative = s.first),
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text('${app.tr('Gesamt', 'Total')} · ${st.matches} ${app.tr('Matches', 'matches')}')),
                    Text(
                      lpText(st.net),
                      style: TextStyle(fontWeight: FontWeight.w800, color: st.net >= 0 ? p.up : p.down),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (st.positive > 0)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(7),
                    child: SizedBox(
                      height: 14,
                      child: Row(
                        children: [
                          for (final c in PointsCat.values)
                            if ((st.byCat[c] ?? 0) > 0)
                              Expanded(
                                flex: ((st.byCat[c]!) * 1000 / st.positive).round().clamp(1, 1000),
                                child: ColoredBox(color: _colors[c]!),
                              ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 10),
                for (final c in PointsCat.values)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(shape: BoxShape.circle, color: _colors[c]),
                        ),
                        const SizedBox(width: 8),
                        Expanded(flex: 5, child: Text(pointsCatName(c, app.lang), style: const TextStyle(fontSize: 14))),
                        Expanded(
                          flex: 3,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: (st.byCat[c] ?? 0).abs() / maxAbs,
                              minHeight: 8,
                              color: _colors[c],
                              backgroundColor: _colors[c]!.withValues(alpha: .2),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 84,
                          child: Text(
                            val(c),
                            textAlign: TextAlign.right,
                            style: TextStyle(fontWeight: FontWeight.w700, color: (st.byCat[c] ?? 0) < 0 ? p.down : null),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(app.tr('Bilanz', 'Record'), style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(
                  '${st.wins} ${app.tr('Siege', 'wins')} · ${st.draws} ${app.tr('Unentschieden', 'draws')} · ${st.losses} ${app.tr('Niederlagen', 'losses')}',
                ),
                if (st.matches > 0) Label('${app.tr('Siegquote', 'Win rate')} ${(st.wins / st.matches * 100).round()} %'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
