import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'match.dart';

/// Alle beendeten Matches, neueste zuerst. Tipp öffnet die Match-Analyse.
class SeasonHistoryScreen extends StatelessWidget {
  const SeasonHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final done = app.matches.where((m) => m.settled).toList()..sort((a, b) => b.end.compareTo(a.end));
    final total = done.fold<int>(0, (a, m) => a + (m.settledLp ?? 0));
    final wins = done.where((m) => (m.finalMine ?? 0) > (m.finalTheirs ?? 0)).length;
    String date(DateTime d) => '${d.day}.${d.month}.';
    return Scaffold(
      appBar: AppBar(title: Text(app.tr('Saisonhistorie', 'Season history'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
        children: [
          AppCard(
            child: Row(
              children: [
                Expanded(child: Text('${done.length} ${app.tr('Matches', 'matches')} · $wins ${app.tr('Siege', 'wins')}')),
                Text(
                  lpText(total),
                  style: TextStyle(fontWeight: FontWeight.w800, color: total >= 0 ? p.up : p.down),
                ),
              ],
            ),
          ),
          if (done.isEmpty) AppCard(child: Label(app.tr('Noch kein Match beendet.', 'No finished match yet.'))),
          for (final m in done)
            AppCard(
              child: InkWell(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MatchScreen(matchId: m.id))),
                child: Row(
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(7), color: (m.settledLp ?? 0) >= 0 ? p.up : p.down),
                      child: Text(
                        (m.finalMine ?? 0) > (m.finalTheirs ?? 0) ? app.tr('S', 'W') : app.tr('N', 'L'),
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: Color(0xFF0D1117)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Avatar(m.opponent, m.opponent.length, size: 32),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  m.opponent,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ),
                              if (m.opponentIsBot) const BotTag(),
                            ],
                          ),
                          Label('${date(m.end)} · ${pct(m.finalMine ?? 0)} : ${pct(m.finalTheirs ?? 0)}'),
                        ],
                      ),
                    ),
                    Text(
                      lpText(m.settledLp ?? 0),
                      style: TextStyle(fontWeight: FontWeight.w800, color: (m.settledLp ?? 0) >= 0 ? p.up : p.down),
                    ),
                    const SizedBox(width: 4),
                    Label('›'),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
