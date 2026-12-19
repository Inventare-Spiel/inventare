import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../logic/match.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/game_icon.dart';
import '../widgets/common.dart';
import '../widgets/league_backdrop.dart';
import 'shell.dart';
import '../widgets/tier_badge.dart';
import 'match.dart';
import 'matchmaking.dart';
import 'season_history.dart';

/// Prüft Freischaltung und Gewichte, dann startet ein neues Match.
Future<String?> startMatchWithChecks(AppState app, List<Holding> holdings) async {
  final total = holdings.fold<double>(0, (a, h) => a + h.weight);
  if (holdings.isEmpty) return app.tr('Kauf zuerst mindestens einen Wert.', 'Buy at least one asset first.');
  if (total > 1.005) return app.tr('Mehr investiert als Budget da ist.', 'More invested than the budget.');
  final locked = holdings.where((h) => !app.unlocked.contains(assetBySymbol(h.symbol).assetClass)).toList();
  if (locked.isNotEmpty) {
    return app.tr('In deiner Liga noch gesperrt: ', 'Still locked in your league: ') + locked.map((h) => assetBySymbol(h.symbol).name).join(', ');
  }
  return app.startMatch(holdings);
}

/// Startseite: alle Matches auf einen Blick.
class MatchesScreen extends StatefulWidget {
  const MatchesScreen({super.key});
  @override
  State<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends State<MatchesScreen> {
  UserIndex? _pick;
  String? _sig;
  Future<Map<String, (double, double, double)>>? _f;

  Future<Map<String, (double, double, double)>> _load(AppState app) async {
    await app.settleMatches();
    return {for (final m in app.matches) m.id: await app.matchReturns(m)};
  }

  /// Neu laden, sobald sich Matches ändern.
  Future<Map<String, (double, double, double)>> _future(AppState app) {
    final sig = app.matches.map((m) => '${m.id}${m.settled}${m.mine.length}${m.feesPaid}').join();
    if (sig != _sig || _f == null) {
      _sig = sig;
      _f = _load(app);
    }
    return _f!;
  }

  /// Gewähltes Depot immer frisch aus der Liste holen, damit Änderungen im Testlabor zählen.
  UserIndex _picked(AppState app) => app.indices.firstWhere((i) => i.id == _pick?.id, orElse: () => app.current);

  Future<void> _start(AppState app) async {
    final idx = _picked(app);
    await Navigator.push(context, MaterialPageRoute(builder: (_) => MatchmakingScreen(start: () => startMatchWithChecks(app, idx.holdings))));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    return SafeArea(
      child: FutureBuilder<Map<String, (double, double, double)>>(
        future: _future(app),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final r = snap.data!;
          final active = app.activeMatches;
          final done = app.matches.where((m) => m.settled).toList();
          final scores = {for (final m in active) m.id: projectScore(app, m, r[m.id]!)};
          final (c1, c2) = TierBadge.colors[app.tier]!;
          return LeagueBackdrop(
            tier: app.tier,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Das Liga-Wappen thront dezent über allem
                    Positioned(
                      top: -18,
                      left: 0,
                      right: 0,
                      child: IgnorePointer(
                        child: Center(child: Opacity(opacity: .28, child: TierBadge(app.tier, size: 170))),
                      ),
                    ),
                    ScreenTitle(
                      'Matches',
                      over: '${app.tr('Saison', 'Season')} ${app.seasonId}',
                      trailing: IconButton.outlined(
                        tooltip: app.tr('Punkteregeln', 'Points rules'),
                        icon: const Icon(Icons.info_outline),
                        onPressed: () => showModalBottomSheet<void>(
                          context: context,
                          backgroundColor: p.card,
                          isScrollControlled: true,
                          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
                          builder: (_) => SafeArea(
                            child: SingleChildScrollView(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    const PointsTable(),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 8),
                                      child: FilledButton(onPressed: () => Navigator.pop(context), child: Text(app.tr('Verstanden', 'Got it'))),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                _leagueLine(context, app, c1, c2),
                if (app.canStartMatch) _newMatch(context, app, c1, c2),
                _section(context, app.tr('Deine Duelle', 'Your duels'), '${active.length} / $maxActiveMatches'),
                if (active.isEmpty) AppCard(child: Label(app.tr('Noch keine Matches', 'No matches yet'))),
                for (final m in active) _MatchCard(m: m, r: r[m.id]!, score: scores[m.id]!),
                if (done.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  AppCard(
                    child: InkWell(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SeasonHistoryScreen())),
                      child: Row(
                        children: [
                          const GameIcon(Icons.history_edu_rounded, color: GameColors.violet, size: 38),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(app.tr('Saisonhistorie', 'Season history'), style: const TextStyle(fontWeight: FontWeight.w700)),
                                Label(
                                  '${done.length} ${app.tr('beendete Matches', 'finished matches')} · ${lpText(done.fold<int>(0, (a, m) => a + (m.settledLp ?? 0)))}',
                                ),
                              ],
                            ),
                          ),
                          Label('›'),
                        ],
                      ),
                    ),
                  ),
                ],
                const Disclaimer(),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Dezente Liga-Zeile: Liga, LP, Tipp führt zur Liga.
  Widget _leagueLine(BuildContext context, AppState app, Color c1, Color c2) => Align(
    alignment: Alignment.centerLeft,
    child: Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 14),
      child: InkWell(
        borderRadius: BorderRadius.circular(99),
        onTap: () => shellTab.value = 1,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: c2.withValues(alpha: .16),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: c1.withValues(alpha: .35)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: [c1, c2]),
                ),
              ),
              const SizedBox(width: 7),
              Text('${app.tier.name2(app.lang)} · ', style: const TextStyle(fontSize: 13)),
              Text('${dec(app.myLp.toDouble(), 0)} LP', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              Text('  ›', style: TextStyle(fontSize: 13, color: context.pal.sub)),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _section(BuildContext context, String t, String sub) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 18, 2, 8),
    child: Row(
      children: [
        Text(t, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        const SizedBox(width: 8),
        Expanded(child: Label(sub, align: TextAlign.right)),
      ],
    ),
  );

  Widget _newMatch(BuildContext context, AppState app, Color c1, Color c2) {
    final p = context.pal;
    final idx = _picked(app);
    final free = maxActiveMatches - app.activeMatches.length;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: c1.withValues(alpha: .45)),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color.lerp(p.card, c2, .3)!, p.card]),
        boxShadow: [BoxShadow(color: c2.withValues(alpha: .35), blurRadius: 26, offset: const Offset(0, 10), spreadRadius: -12)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(app.tr('Neues Match', 'New match'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 24, letterSpacing: -.4)),
          const SizedBox(height: 4),
          Label(
            app.tr(
              '$matchDays Tage · ${eur(matchCapital + app.perks.startCapitalBonus)} Start',
              '$matchDays days · ${eur(matchCapital + app.perks.startCapitalBonus)} start',
            ),
          ),
          const SizedBox(height: 12),
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () async {
              final pick = await showModalBottomSheet<UserIndex>(
                context: context,
                backgroundColor: p.card,
                builder: (_) => ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(16),
                  children: [
                    for (final i in app.indices) ListTile(title: Text(i.name), subtitle: AllocationBar(i.holdings), onTap: () => Navigator.pop(context, i)),
                  ],
                ),
              );
              if (pick != null) setState(() => _pick = pick);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: p.card2,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.line),
              ),
              child: Row(
                children: [
                  Label(app.tr('Startdepot', 'Starting portfolio')),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${idx.name} ›',
                      textAlign: TextAlign.right,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(colors: [c1, c2]),
            ),
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                foregroundColor: const Color(0xFF0B1014),
                minimumSize: const Size.fromHeight(54),
                textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              onPressed: () => _start(app),
              child: Text(app.tr('Gegner suchen', 'Find opponent')),
            ),
          ),
          const SizedBox(height: 8),
          Label(
            app.tr(
              '$free ${free == 1 ? 'Platz' : 'Plätze'} frei · ${app.activeMatches.length}/$maxActiveMatches',
              '$free ${free == 1 ? 'slot' : 'slots'} free · ${app.activeMatches.length}/$maxActiveMatches',
            ),
            align: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _MatchCard extends StatelessWidget {
  final Match m;
  final (double, double, double) r;
  final MatchScore score;
  const _MatchCard({required this.m, required this.r, required this.score});

  /// Bewusst schlicht: nur der Prozent-Vergleich. Details gibt es in der Analyse.
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final lead = r.$1 >= r.$2;
    final c = lead ? p.up : p.down;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: p.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Color.lerp(c, p.line, 0.55)!),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MatchScreen(matchId: m.id))),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  children: [
                    Avatar(app.displayName, 0, size: 40),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          pct(r.$1),
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: context.tone(r.$1)),
                        ),
                      ),
                    ),
                    Text(
                      'VS',
                      style: TextStyle(fontWeight: FontWeight.w800, color: p.sub),
                    ),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          pct(r.$2),
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: context.tone(r.$2)),
                        ),
                      ),
                    ),
                    Avatar(m.opponent, m.opponent.length, size: 40),
                  ],
                ),
                const SizedBox(height: 10),
                VsBar(r.$1 - r.$2),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: lpText(score.total),
                              style: const TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ],
                        ),
                        style: TextStyle(color: score.total >= 0 ? context.pal.up : context.pal.down, fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                    ),
                    Label('${m.daysLeft()} ${app.tr('Tage', 'days')} ›'),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kompakte Übersicht: wofür es wie viele Punkte gibt.
class PointsTable extends StatelessWidget {
  const PointsTable({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final cells = [
      (Icons.emoji_events_rounded, app.tr('Sieg', 'Win'), Lp.win, null),
      (Icons.trending_up_rounded, app.tr('je 0,5 %-P. Vorsprung', 'per 0.5 pp lead'), Lp.winPerStep, 'max. ${lpText(Lp.winBonusMax)}'),
      (Icons.public_rounded, app.tr('Welt-ETF geschlagen', 'Beat the world ETF'), Lp.beatBenchmark, null),
      (Icons.handshake_rounded, app.tr('Unentschieden', 'Draw'), Lp.draw, null),
      (Icons.heart_broken_rounded, app.tr('Niederlage', 'Loss'), Lp.loss, null),
      (Icons.trending_down_rounded, app.tr('je 0,5 %-P. Rückstand', 'per 0.5 pp behind'), Lp.lossPerStep, 'max. ${lpText(Lp.lossMalusMax)}'),
    ];
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(app.tr('Punkte', 'Points'), style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
              Label(app.tr('pro Match', 'per match')),
            ],
          ),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 0.8,
            children: [
              for (final c in cells)
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), color: Color.lerp(p.card2, c.$3 >= 0 ? p.up : p.down, 0.09)),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      GameIcon(c.$1, size: 26, color: c.$3 >= 0 ? GameColors.green : GameColors.red),
                      Text(
                        '${c.$3 > 0 ? '+' : ''}${dec(c.$3.toDouble(), 0)}',
                        style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: c.$3 >= 0 ? p.up : p.down),
                      ),
                      Text(
                        c.$2,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style: TextStyle(fontSize: 11, color: p.sub),
                      ),
                      if (c.$4 != null) Text(c.$4!, style: TextStyle(fontSize: 10, color: p.sub)),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Label(
            app.tr(
              'Bester Sieg: bis +${dec((Lp.win + Lp.winBonusMax + Lp.beatBenchmark).toDouble(), 0)} LP · Schlimmste Niederlage: ${dec((Lp.loss + Lp.lossMalusMax).toDouble(), 0)} LP',
              'Best win: up to +${dec((Lp.win + Lp.winBonusMax + Lp.beatBenchmark).toDouble(), 0)} LP · Worst loss: ${dec((Lp.loss + Lp.lossMalusMax).toDouble(), 0)} LP',
            ),
          ),
        ],
      ),
    );
  }
}
