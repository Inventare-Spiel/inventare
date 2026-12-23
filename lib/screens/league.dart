import 'dart:async';

import 'package:flutter/material.dart';

import '../logic/league.dart';
import '../logic/estate.dart';
import '../logic/match.dart';
import '../models.dart';
import 'season_pass.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/game_icon.dart';
import '../widgets/common.dart';
import '../widgets/player_card.dart';
import 'leagues_overview.dart';
import 'matches.dart' show PointsTable;
import '../widgets/tier_badge.dart';

class LeagueScreen extends StatefulWidget {
  const LeagueScreen({super.key});
  @override
  State<LeagueScreen> createState() => _LeagueScreenState();
}

class _LeagueScreenState extends State<LeagueScreen> {
  Future<LeagueStatus>? _f;

  Future<LeagueStatus> _status() {
    final app = context.app;
    return app.leagueStatus();
  }

  void _reload() => setState(() => _f = _status());

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _f ??= _status();
  }

  String? _sig;
  Timer? _live;

  @override
  void initState() {
    super.initState();
    // Live: solange Matches laufen, die Tabelle alle 30 Sekunden neu hochrechnen
    _live = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted && context.app.activeMatches.isNotEmpty) _reload();
    });
  }

  @override
  void dispose() {
    _live?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    // Neu berechnen, sobald ein Match abgerechnet wurde, die Liga wechselt oder eine neue Gruppe beginnt
    final sig = '${app.myLp}|${app.myRecord.join(',')}|${app.tier.name}|${app.group?.id}|${app.lastSeason?.season}';
    if (sig != _sig) {
      if (_sig != null) _f = _status();
      _sig = sig;
    }
    return SafeArea(
      child: FutureBuilder<LeagueStatus>(
        future: _f,
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Label('${snap.error}'));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final st = snap.data!;
          final tier = app.tier;
          final (c1, c2) = TierBadge.colors[tier]!;
          final me = st.me;
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              children: [
                ScreenTitle(app.tr('Liga', 'League'), over: '${app.tr('Saison', 'Season')} ${st.season.label(app.lang)} · ${st.groupName}'),
                GestureDetector(
                  key: const Key('leagueHeader'),
                  onTap: () => showLeaguesSheet(context),
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: c1.withValues(alpha: .7), width: 1.5),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [c2.withValues(alpha: .75), c1.withValues(alpha: .3), p.card],
                      ),
                      boxShadow: [BoxShadow(color: c2.withValues(alpha: .35), blurRadius: 18, offset: const Offset(0, 6))],
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            TierBadge(tier, size: 70),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    app.tr('${tier.name2(app.lang)}-Liga', '${tier.name2(app.lang)} league'),
                                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white),
                                  ),
                                  Text(
                                    '${dec((me?.points ?? 0).toDouble(), 0)} LP',
                                    style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white70),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  app.tr('Platz', 'Rank'),
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white70),
                                ),
                                Text(
                                  '${st.myRank}',
                                  style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: Colors.white, height: 1),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _promoRow(context, tier, st.myRank, st.members.length),
                      ],
                    ),
                  ),
                ),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(app.tr('Rangliste', 'Leaderboard'), style: const TextStyle(fontWeight: FontWeight.w600)),
                          const Spacer(),
                          Label(app.tr('Siegquote · LP', 'Win rate · LP')),
                        ],
                      ),
                      Label(
                        app.tr(
                          'Noch ${_left(st.season.end)}',
                          '${_left(st.season.end, en: true)} left',
                        ),
                      ),
                      const SizedBox(height: 6),
                      for (var i = 0; i < st.members.length; i++) ...[
                        if (i == 0 && tier.promote > 0) _zone(context, true),
                        if (tier.relegate > 0 && i == st.members.length - tier.relegate) _zone(context, false),
                        _member(context, i + 1, st.members[i]),
                        if (tier.promote > 0 && i == tier.promote - 1) Divider(color: p.up.withValues(alpha: 0.6), thickness: 1.5),
                      ],
                    ],
                  ),
                ),
                const SeasonPassCard(),
                _rules(context),
                _history(context),
                const Disclaimer(),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Aufstieg: Zone und wie viele aufsteigen.
  static String _left(DateTime end, {bool en = false}) {
    final d = end.difference(DateTime.now());
    if (d.isNegative) return en ? '0 h' : '0 Std.';
    if (d.inHours >= 24) return en ? '${d.inDays} d ${d.inHours % 24} h' : '${d.inDays} T. ${d.inHours % 24} Std.';
    return en ? '${d.inHours} h ${d.inMinutes % 60} min' : '${d.inHours} Std. ${d.inMinutes % 60} Min.';
  }

  Widget _promoRow(BuildContext context, Tier tier, int rank, int n) => Row(
    children: [
      Expanded(
        child: Text(
          tier.promote > 0 ? context.tr('Aufstieg: Top ${tier.promote}', 'Promotion: top ${tier.promote}') : context.tr('Höchste Liga', 'Top league'),
          style: const TextStyle(fontWeight: FontWeight.w800, color: Colors.white),
        ),
      ),
      _zonePill(context, tier, rank, n),
      const Icon(Icons.chevron_right, color: Colors.white70),
    ],
  );

  Widget _zonePill(BuildContext context, Tier tier, int rank, int n) {
    final p = context.pal;
    final up = tier.promote > 0 && rank <= tier.promote;
    final down = tier.relegate > 0 && rank > n - tier.relegate;
    final blocked = up && !canPromoteFrom(tier, context.app.estate);
    final (t, c) = blocked
        ? (context.tr('Aufstieg braucht mehr Gebäude', 'Promotion needs more buildings'), const Color(0xFFF59E0B))
        : up
        ? ('▲ ${context.tr('Aufstiegszone', 'Promotion zone')}', p.up)
        : down
        ? ('▼ ${context.tr('Abstiegszone', 'Relegation zone')}', p.down)
        : (context.tr('Sicher', 'Safe'), p.sub);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(99)),
      child: Text(
        t,
        style: TextStyle(color: c, fontWeight: FontWeight.w600, fontSize: 12.5),
      ),
    );
  }

  Widget _zone(BuildContext context, bool up) {
    final c = up ? context.pal.up : context.pal.down;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(6)),
      child: Text(
        up ? '▲ ${context.tr('Aufstiegszone', 'Promotion zone')}' : '▼ ${context.tr('Abstiegszone', 'Relegation zone')}',
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: c),
      ),
    );
  }

  Widget _member(BuildContext context, int rank, GroupMember m) {
    final p = context.pal;
    final name = m.isMe ? context.app.displayName : m.name;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _showPortfolio(context, name, m),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: m.isMe ? BoxDecoration(color: p.me, borderRadius: BorderRadius.circular(12)) : null,
        child: Row(
          children: [
            SizedBox(
              width: 26,
              child: Text(
                '$rank',
                style: TextStyle(color: p.sub, fontWeight: FontWeight.w600),
              ),
            ),
            Avatar(name, rank, size: 32),
            const SizedBox(width: 10),
            Expanded(
              child: Row(
                children: [
                  Flexible(child: Text(name, overflow: TextOverflow.ellipsis)),
                  if (m.isBot) const BotTag(),
                ],
              ),
            ),
            Label('${m.winRate} %'),
            const SizedBox(width: 10),
            SizedBox(
              width: 64,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    dec(m.points.toDouble(), 0),
                    textAlign: TextAlign.right,
                    style: TextStyle(fontWeight: FontWeight.w700, color: m.points < 0 ? p.down : null),
                  ),
                  // Laufende Matches: so viel steckt als Prognose schon in den Punkten
                  if (m.live != 0)
                    Text(
                      '● ${m.live > 0 ? '+' : '−'}${m.live.abs()} live',
                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: m.live > 0 ? p.up : p.down),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPortfolio(BuildContext context, String name, GroupMember m) {
    final app = context.app;
    if (!m.isMe && !m.isBot) {
      final tier = app.tier;
      showPlayerCard(
        context,
        memberInfo(m, tier),
        full: app.playerProfile(m.userId).then((cp) => cp == null ? null : memberInfo(m, tier, cp)),
      );
      return;
    }
    showPlayerCard(
      context,
      m.isMe
          ? PlayerInfo.me(app, holdings: m.holdings)
          : PlayerInfo.other(
              name: name,
              isBot: m.isBot,
              tier: app.tier,
              lp: m.points,
              record: m.record,
              strategy: m.holdings,
              styleDe: m.botStyleDe,
              styleEn: m.botStyleEn,
            ),
    );
  }

  /// Saisonhistorie: jede abgerechnete Woche mit Liga, Platz, LP und Auf- oder Abstieg.
  Widget _history(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final h = app.seasonHistory;
    return AppCard(
      key: const Key('seasonHistory'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.history_rounded, color: p.acc),
              const SizedBox(width: 8),
              Text(app.tr('Saisonhistorie', 'Season history'), style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 6),
          if (h.isEmpty)
            Label(app.tr('Noch keine Saison beendet. Am Sonntag um Mitternacht steht hier deine erste.', 'No season finished yet. Your first one appears here after Sunday midnight.')),
          for (final r in h)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  TierBadge(r.tier, size: 34),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${app.tr('KW', 'Week')} ${r.season.split('-W').last.replaceFirst(RegExp('^0'), '')} · ${r.season.split('-').first}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Label(
                          app.tr(
                            '${r.tier.name2('de')} · Platz ${r.rank} von ${r.size} · ${dec(r.lp.toDouble(), 0)} LP',
                            '${r.tier.name2('en')} · rank ${r.rank} of ${r.size} · ${dec(r.lp.toDouble(), 0)} LP',
                          ),
                        ),
                      ],
                    ),
                  ),
                  _outcomePill(context, r.outcome),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _outcomePill(BuildContext context, Outcome o) {
    final p = context.pal;
    final (t, c) = switch (o) {
      Outcome.promoted => ('▲ ${context.tr('Aufstieg', 'Promoted')}', p.up),
      Outcome.relegated => ('▼ ${context.tr('Abstieg', 'Relegated')}', p.down),
      Outcome.stayed => (context.tr('Gehalten', 'Stayed'), p.sub),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: c.withValues(alpha: .15), borderRadius: BorderRadius.circular(99)),
      child: Text(
        t,
        style: TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 12),
      ),
    );
  }

  Widget _rules(BuildContext context) {
    final app = context.app;
    return AppCard(
      child: InkWell(
        onTap: () => showDialog<void>(context: context, barrierDismissible: true, builder: (_) => const HowMatchesDialog()),
        child: Row(
          children: [
            const GameIcon(Icons.menu_book_rounded, color: GameColors.blue, size: 38),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [Text(app.tr('Regeln', 'Rules'), style: const TextStyle(fontWeight: FontWeight.w600))],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}

/// Spielregeln als Popup: Tipp daneben oder auf ✕ schließt es.
class HowMatchesDialog extends StatelessWidget {
  const HowMatchesDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    Widget sec(String t) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 6),
      child: Text(
        t.toUpperCase(),
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: .8, color: p.sub),
      ),
    );
    Widget table(List<(IconData, String, String, String?)> rows) => Container(
      decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(14)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                border: i == 0 ? null : Border(top: BorderSide(color: p.sub.withValues(alpha: .15))),
              ),
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GameIcon(rows[i].$1, size: 24, color: GameColors.slate),
                  ),
                  SizedBox(
                    width: 96,
                    child: Text(rows[i].$2, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  ),
                  Expanded(
                    child: Text(rows[i].$3, style: TextStyle(fontSize: 12, color: p.sub, height: 1.3)),
                  ),
                  if (rows[i].$4 != null)
                    Container(
                      margin: const EdgeInsets.only(left: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: p.sub.withValues(alpha: .3)),
                      ),
                      child: Text(rows[i].$4!, style: const TextStyle(fontSize: 11)),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
    // Reihenfolge wie auf der Insel: nach Freischalt-Level und Kosten
    const boosts = ['trade', 'bull', 'tower', 'corp', 'hq', 'port', 'bourse', 'parl', 'vault', 'cb'];
    return Dialog(
      backgroundColor: p.card,
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 40),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(app.tr('Regeln', 'Rules'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                ),
                IconButton.filledTonal(tooltip: app.tr('Schließen', 'Close'), onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close, size: 18)),
              ],
            ),
            sec(app.tr('Punkte pro Match', 'Points per match')),
            const PointsTable(),
            sec(app.tr('Ablauf', 'Flow')),
            table([
              (Icons.sports_kabaddi_rounded, app.tr('Gleichzeitig', 'At once'), app.tr('bis zu $maxActiveMatches Matches', 'up to $maxActiveMatches matches'), null),
              (Icons.calendar_month_rounded, app.tr('Dauer', 'Length'), app.tr('24 Std., höchstens bis Liga-Ende', '24 h, at most until the league ends'), null),
              (
                Icons.euro_rounded,
                app.tr('Startkapital', 'Capital'),
                app.tr('${eur(matchCapital)} zu aktuellen Kursen', '${eur(matchCapital)} at current prices'),
                null,
              ),
              (
                Icons.swap_horiz_rounded,
                app.tr('Handeln', 'Trading'),
                app.tr('$freeOrdersPerMatch Gratis-Orders, danach 1 € + kleiner Spread', '$freeOrdersPerMatch free orders, then €1 + small spread'),
                null,
              ),
              (
                Icons.military_tech_rounded,
                app.tr('Saison', 'Season'),
                app.tr('eine Woche (Mo bis So), alle LP zählen in deiner 20er-Gruppe', 'one week (Mon to Sun), all LP count in your group of 20'),
                null,
              ),
              (
                Icons.north_rounded,
                app.tr('Aufstieg', 'Promotion'),
                app.tr('ab $minMatchesForPromotion beendeten Matches', 'from $minMatchesForPromotion finished matches'),
                null,
              ),
              (
                Icons.redeem_rounded,
                app.tr('Extra', 'Extra'),
                app.tr('XP für Prestige und Münzen für die Insel', 'XP for prestige and coins for your island'),
                null,
              ),
            ]),
            sec(app.tr('Gebäude-Boni', 'Building bonuses')),
            table([
              for (final id in boosts)
                (
                  buildingIcon(id),
                  app.tr(buildingById(id).de, buildingById(id).en),
                  buildingEffect(id, app.estate[id] ?? 0, app.lang),
                  (app.estate[id] ?? 0) > 0 ? app.tr('Stufe ${app.estate[id]}', 'Lv ${app.estate[id]}') : '—',
                ),
            ]),
            const SizedBox(height: 14),
            FilledButton(onPressed: () => Navigator.pop(context), child: Text(app.tr('Verstanden', 'Got it'))),
          ],
        ),
      ),
    );
  }
}
