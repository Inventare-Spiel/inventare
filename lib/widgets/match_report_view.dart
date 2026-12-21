import 'package:flutter/material.dart';

import '../logic/cohort.dart';
import '../logic/estate.dart';
import '../logic/league.dart';
import '../logic/match.dart';
import '../logic/match_report.dart';
import '../models.dart';
import '../screens/shell.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'common.dart';
import 'tier_badge.dart';

/// Match-Auswertung über dem Spiel: erscheint beim ersten Öffnen, nachdem Matches beendet wurden
/// (oder sofort, wenn ein Match bei offener App endet). Zeigt jedes Match mit Punkten und
/// danach, was sich in der Liga-Tabelle getan hat.
class MatchReportLayer extends StatelessWidget {
  const MatchReportLayer({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final r = app.matchReport;
    if (r == null || !app.disclaimerAccepted || !app.introDone) return const SizedBox.shrink();
    return Positioned.fill(
      child: Material(
        type: MaterialType.transparency,
        child: ColoredBox(
          color: Colors.black.withValues(alpha: 0.72),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Padding(padding: const EdgeInsets.all(16), child: MatchReportCard(report: r)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MatchReportCard extends StatelessWidget {
  final MatchReport report;
  const MatchReportCard({super.key, required this.report});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final r = report;
    final n = r.matches.length;
    final (c1, c2) = TierBadge.colors[r.tier]!;
    final title = n == 0
        ? app.tr('Saison beendet', 'Season over')
        : n == 1
        ? app.tr('Match beendet', 'Match over')
        : app.tr('$n Matches beendet', '$n matches over');
    return Container(
      key: const Key('matchReport'),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: c1.withValues(alpha: .6), width: 1.5),
        boxShadow: [BoxShadow(color: c2.withValues(alpha: .4), blurRadius: 30, offset: const Offset(0, 8))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(23)),
              gradient: LinearGradient(colors: [c2.withValues(alpha: .85), c1.withValues(alpha: .45)]),
            ),
            child: Row(
              children: [
                const Icon(Icons.assessment_rounded, color: Colors.white, size: 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        app.tr('Match-Auswertung', 'Match report'),
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white70, letterSpacing: .5),
                      ),
                      Text(
                        title,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white),
                      ),
                    ],
                  ),
                ),
                if (n > 0) _lpBadge(context, r.matches.fold(0, (a, e) => a + e.lp), big: true),
              ],
            ),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
              children: [
                for (final e in r.matches) _match(context, e),
                if (r.rankAfter != null || n > 0) _league(context, r),
                if (r.season != null) _season(context, r.season!),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: const Key('reportToLeague'),
                    onPressed: () {
                      shellTab.value = 1;
                      app.dismissMatchReport();
                    },
                    child: Text(app.tr('Zur Tabelle', 'Leaderboard')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    key: const Key('reportClose'),
                    onPressed: app.dismissMatchReport,
                    child: Text(app.tr('Weiter', 'Continue')),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _lpBadge(BuildContext context, int lp, {bool big = false}) {
    final p = context.pal;
    final c = lp > 0
        ? p.up
        : lp < 0
        ? p.down
        : p.sub;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: big ? 12 : 9, vertical: big ? 6 : 3),
      decoration: BoxDecoration(
        color: big ? Colors.black.withValues(alpha: .25) : c.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        '${lp > 0 ? '+' : lp < 0 ? '−' : '±'}${lp.abs()} LP',
        style: TextStyle(fontWeight: FontWeight.w900, fontSize: big ? 17 : 13.5, color: big ? Colors.white : c),
      ),
    );
  }

  Widget _match(BuildContext context, ReportEntry e) {
    final app = context.app;
    final p = context.pal;
    final (t, c) = switch (e.outcome) {
      MatchOutcome.win => (app.tr('Sieg', 'Win'), p.up),
      MatchOutcome.draw => (app.tr('Unentschieden', 'Draw'), const Color(0xFFF59E0B)),
      MatchOutcome.loss => (app.tr('Niederlage', 'Loss'), p.down),
    };
    Widget ret(String label, double v, {bool bold = false}) => Expanded(
      child: Column(
        children: [
          Label(label),
          Text(
            pct(v),
            style: TextStyle(fontWeight: bold ? FontWeight.w900 : FontWeight.w700, fontSize: bold ? 16 : 14, color: v >= 0 ? p.up : p.down),
          ),
        ],
      ),
    );
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.withValues(alpha: .07),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.withValues(alpha: .4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(8)),
                child: Text(
                  t,
                  style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.white, fontSize: 12.5),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${app.tr('gegen', 'vs')} ${e.opponent}',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              if (e.opponentIsBot) const BotTag(),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              ret(app.tr('Du', 'You'), e.me, bold: true),
              ret(app.tr('Gegner', 'Opponent'), e.opp),
              ret('Welt-ETF', e.bench),
            ],
          ),
          const SizedBox(height: 8),
          for (final l in e.lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 1.5),
              child: Row(
                children: [
                  if (l.fromBuilding) Icon(Icons.cottage_rounded, size: 14, color: p.sub),
                  if (l.fromBuilding) const SizedBox(width: 4),
                  Expanded(child: Text(app.tr(l.de, l.en), style: TextStyle(color: p.sub, fontSize: 13))),
                  Text(
                    '${l.points >= 0 ? '+' : '−'}${l.points.abs()}',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: l.points >= 0 ? p.up : p.down),
                  ),
                ],
              ),
            ),
          Divider(height: 14, color: p.line),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 10,
                  children: [
                    Text('+${e.xp} XP', style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF7C86E8))),
                    Text(
                      app.tr('+${e.bricks} Bausteine', '+${e.bricks} bricks'),
                      style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFFFF8A5B)),
                    ),
                  ],
                ),
              ),
              _lpBadge(context, e.lp),
            ],
          ),
        ],
      ),
    );
  }

  /// Was sich in der Liga-Tabelle getan hat: Platz vorher und nachher, LP und Aufstiegs-Chance.
  Widget _league(BuildContext context, MatchReport r) {
    final app = context.app;
    final p = context.pal;
    final (c1, c2) = TierBadge.colors[r.tier]!;
    final rb = r.rankBefore, ra = r.rankAfter, size = r.size;
    final moved = rb != null && ra != null ? rb - ra : 0;
    final up = r.tier.promote > 0 && ra != null && ra <= r.tier.promote;
    final down = r.tier.relegate > 0 && ra != null && size != null && ra > size - r.tier.relegate;
    final missing = minMatchesForPromotion - r.finished;
    final String hint;
    if (up && missing > 0) {
      hint = app.tr(
        'Aufstiegszone! Noch $missing ${missing == 1 ? 'Match' : 'Matches'} beenden, dann kannst du am Sonntag aufsteigen.',
        'Promotion zone! Finish $missing more ${missing == 1 ? 'match' : 'matches'} to be able to move up on Sunday.',
      );
    } else if (up && !canPromoteFrom(r.tier, app.estate)) {
      hint = app.tr('Aufstiegszone, aber der Aufstieg braucht noch mehr Gebäude auf der Insel.', 'Promotion zone, but promotion needs more buildings.');
    } else if (up) {
      hint = app.tr('Aufstiegszone! Bleib bis Sonntag in den Top ${r.tier.promote}.', 'Promotion zone! Stay in the top ${r.tier.promote} until Sunday.');
    } else if (down) {
      hint = app.tr('Abstiegszone: Gewinne Matches, um bis Sonntag rauszukommen.', 'Relegation zone: win matches to climb out by Sunday.');
    } else if (r.tier.promote > 0) {
      hint = app.tr('Die Top ${r.tier.promote} steigen am Sonntag auf.', 'The top ${r.tier.promote} move up on Sunday.');
    } else {
      hint = app.tr('Du spielst in der höchsten Liga.', 'You play in the top league.');
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(colors: [c1.withValues(alpha: .22), c2.withValues(alpha: .10)]),
        border: Border.all(color: c1.withValues(alpha: .5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              TierBadge(r.tier, size: 44),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app.tr('${r.tier.name2('de')}-Liga', '${r.tier.name2('en')} league'),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      '${dec(r.lpBefore.toDouble(), 0)} → ${dec(r.lpAfter.toDouble(), 0)} LP',
                      style: TextStyle(color: p.sub, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              if (ra != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Label(app.tr('Platz', 'Rank')),
                    Row(
                      children: [
                        if (rb != null && rb != ra) Text('$rb → ', style: TextStyle(color: p.sub, fontWeight: FontWeight.w700, fontSize: 16)),
                        Text('$ra', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 26, height: 1)),
                      ],
                    ),
                    if (moved != 0)
                      Text(
                        moved > 0 ? '▲ $moved' : '▼ ${-moved}',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: moved > 0 ? p.up : p.down),
                      ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            hint,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: up
                  ? p.up
                  : down
                  ? p.down
                  : p.text,
            ),
          ),
        ],
      ),
    );
  }

  /// Saisonende: Platz in der alten Gruppe und Auf- oder Abstieg.
  Widget _season(BuildContext context, SeasonResult s) {
    final app = context.app;
    final p = context.pal;
    final (t, c, i) = switch (s.outcome) {
      Outcome.promoted => (app.tr('Aufgestiegen nach ${nextTier(s.tier, s.outcome).name2('de')}!', 'Promoted to ${nextTier(s.tier, s.outcome).name2('en')}!'), p.up, Icons.north_rounded),
      Outcome.relegated => (app.tr('Abgestiegen nach ${nextTier(s.tier, s.outcome).name2('de')}', 'Relegated to ${nextTier(s.tier, s.outcome).name2('en')}'), p.down, Icons.south_rounded),
      Outcome.stayed => (app.tr('Liga gehalten', 'League kept'), p.sub, Icons.horizontal_rule_rounded),
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.withValues(alpha: .5)),
      ),
      child: Row(
        children: [
          Icon(i, color: c, size: 28),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(app.tr('Saison beendet', 'Season over'), style: TextStyle(color: p.sub, fontWeight: FontWeight.w700, fontSize: 12)),
                Text(t, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: c)),
                Text(
                  app.tr(
                    'Platz ${s.rank} von ${s.size} in ${s.tier.name2('de')} · ${dec(s.lp.toDouble(), 0)} LP',
                    'Rank ${s.rank} of ${s.size} in ${s.tier.name2('en')} · ${dec(s.lp.toDouble(), 0)} LP',
                  ),
                  style: TextStyle(color: p.sub, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
