import 'package:flutter/material.dart';
import '../widgets/profile_avatar.dart';
import '../logic/cosmetics.dart';

import '../data/catalog.dart';
import '../logic/match.dart';
import '../logic/matchmaking.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../logic/match_series.dart';
import '../widgets/match_chart.dart';
import '../widgets/coin.dart';
import '../widgets/common.dart';
import 'builder.dart' show AssetPicker;
import 'trade_sheet.dart';
import '../widgets/player_card.dart';

String lpText(int v) => '${v > 0 ? '+' : ''}${dec(v.toDouble(), 0)} LP';

/// Hochrechnung bzw. Ergebnis eines Matches mit den aktuellen Gebäude-Boni.
MatchScore projectScore(AppState app, Match m, (double, double, double) r) => app.projectMatch(m, r.$1, r.$2, r.$3);

/// Balken: grüner Anteil = eigener Vorsprung.
class VsBar extends StatelessWidget {
  final double margin;
  final double height;
  const VsBar(this.margin, {super.key, this.height = 8});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final share = (0.5 + margin * 12).clamp(0.08, 0.92);
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: SizedBox(
        height: height,
        child: Row(
          children: [
            Expanded(
              flex: (share * 1000).round(),
              child: Container(color: p.up),
            ),
            Container(width: 2, color: p.card),
            Expanded(
              flex: ((1 - share) * 1000).round(),
              child: Container(color: p.down),
            ),
          ],
        ),
      ),
    );
  }
}

class MatchScreen extends StatelessWidget {
  final String matchId;
  const MatchScreen({super.key, required this.matchId});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final m = app.matches.firstWhere((x) => x.id == matchId);
    return Scaffold(
      appBar: AppBar(title: Text(app.tr('Match gegen ${m.opponent}', 'Match vs ${m.opponent}'))),
      body: FutureBuilder<(double, double, double)>(
        future: app.matchReturns(m),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final r = snap.data!;
          final sc = m.settled ? null : projectScore(app, m, r);
          final total = m.settledLp ?? sc!.total;
          final margin = r.$1 - r.$2;
          final opp = opponentInfo(
            Player(id: m.opponentId ?? m.opponent, name: m.opponent, lp: app.myLp, tier: app.tier, isBot: m.opponentIsBot, matchesPlayed: m.opponentMatches),
            app,
          );
          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            children: [
              AppCard(
                hero: true,
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: _side(context, PlayerInfo.me(app), r.$1)),
                        Column(
                          children: [
                            const SizedBox(height: 12),
                            const Text('VS', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                            Label('${app.tr('Welt-ETF', 'World ETF')} ${pct(r.$3)}'),
                          ],
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => showPlayerCard(context, opp, match: m),
                            child: _side(context, opp, r.$2),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    VsBar(margin, height: 12),
                    const SizedBox(height: 10),
                    Progress(m.progress(), height: 5),
                    const SizedBox(height: 6),
                    Label(m.settled ? app.tr('Beendet', 'Finished') : app.tr('noch ${m.timeLeftLabel('de')}', '${m.timeLeftLabel('en')} left')),
                  ],
                ),
              ),
              MatchChart(
                series: (range) => matchSeries(m, app.matchPaths(m), range, lang: app.lang),
                oppColor: Pal.tickers[2],
                oppName: m.opponent,
              ),
              if (!m.settled) _Portfolio(m),
              _Contributions(m),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            m.settled ? app.tr('Ergebnis', 'Result') : app.tr('Punkte-Hochrechnung', 'Projected points'),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        Text(
                          lpText(total),
                          style: TextStyle(fontWeight: FontWeight.w800, color: total >= 0 ? p.up : p.down),
                        ),
                      ],
                    ),
                    if (sc != null) ...[
                      for (final l in sc.lines.where((l) => !l.fromBuilding)) _pointRow(context, app.tr(l.de, l.en), l.points),
                      if (sc.lines.any((l) => l.fromBuilding))
                        _pointRow(
                          context,
                          app.tr('Gebäude-Boni', 'Building boosts'),
                          sc.lines.where((l) => l.fromBuilding).fold(0, (a, l) => a + l.points),
                          icon: Icons.apartment_rounded,
                        ),
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Divider(height: 2, thickness: 2, color: p.text.withValues(alpha: .5)),
                      ),
                      _pointRow(context, app.tr('Gesamt', 'Total'), sc.total, bold: true),
                      if (!m.settled) _whatIf(context, m, r, sc),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: [
                          Chip(label: Text('✦ +${sc.xp} XP'), visualDensity: VisualDensity.compact),
                          if (experienceBonusXp(m.opponentMatches) > 0)
                            Chip(
                              label: Text('+${experienceBonusXp(m.opponentMatches)} XP ${app.tr('erfahrener Gegner', 'experienced opponent')}'),
                              visualDensity: VisualDensity.compact,
                            ),
                          if (sc.bricks > 0)
                            Chip(
                              avatar: const CoinIcon(size: 18),
                              label: Text('+${sc.bricks} ${sc.bricks == 1 ? app.tr('Münze', 'coin') : app.tr('Münzen', 'coins')}'),
                              visualDensity: VisualDensity.compact,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (!m.settled) ...[
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text('Scouting', style: TextStyle(fontWeight: FontWeight.w600)),
                          ),
                          Label(
                            app.perks.scouting
                                ? app.tr('Bankturm Stufe ${app.perks.scoutPositions}', 'Bank tower level ${app.perks.scoutPositions}')
                                : app.tr('Bankturm', 'Bank tower'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      if (app.perks.scouting)
                        for (final h in ([...m.theirs]..sort((a, b) => b.weight.compareTo(a.weight))).take(app.perks.scoutPositions))
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Row(
                              children: [
                                Expanded(child: Text(assetBySymbol(h.symbol).name)),
                                Text('${(h.weight * 100).round()} %'),
                              ],
                            ),
                          ),
                      if (!app.perks.scouting)
                        Label(app.tr('Bau den Bankturm, um Positionen deines Gegners zu sehen.', "Build the bank tower to see your opponent's positions.")),
                    ],
                  ),
                ),
              ],
              const Disclaimer(),
            ],
          );
        },
      ),
    );
  }

  Widget _pointRow(BuildContext context, String label, int v, {IconData? icon, bool bold = false}) {
    final p = context.pal;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          if (icon != null) ...[Icon(icon, size: 16, color: p.acc), const SizedBox(width: 6)],
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontWeight: bold ? FontWeight.w800 : null, fontSize: bold ? 15 : null),
            ),
          ),
          Text(
            lpText(v),
            style: TextStyle(fontWeight: bold ? FontWeight.w900 : FontWeight.w700, fontSize: bold ? 16 : null, color: v >= 0 ? p.up : p.down),
          ),
        ],
      ),
    );
  }

  /// „Das holst du noch raus“: wie viele Punkte ein bisschen mehr Vorsprung bringt.
  Widget _whatIf(BuildContext context, Match m, (double, double, double) r, MatchScore sc) {
    final app = context.app;
    final p = context.pal;
    final lead = r.$1 >= r.$2;
    final rows = <(String, int)>[
      if (lead) (app.tr('+0,1 %-P. Vorsprung', '+0.1 pp lead'), Lp.winPerStep),
      if (!lead) (app.tr('0,1 %-P. aufholen', 'Catch up 0.1 pp'), -Lp.lossPerStep),
      if (!lead) (app.tr('Sieg', 'Win'), Lp.win + m.portBonus + (r.$1 > r.$3 ? Lp.beatBenchmark + app.perks.benchBonus : 0) - sc.total),
      if (r.$1 <= r.$3) (app.tr('Welt-ETF schlagen', 'Beat the world ETF'), Lp.beatBenchmark + app.perks.benchBonus),
    ];
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), color: Color.lerp(p.card2, p.acc, 0.1)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(app.tr('Potenzial', 'Upside'), style: const TextStyle(fontWeight: FontWeight.w700)),
          for (final (t, v) in rows)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                children: [
                  Expanded(child: Text(t)),
                  Text(
                    lpText(v),
                    style: TextStyle(fontWeight: FontWeight.w800, color: p.up),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _side(BuildContext context, PlayerInfo pl, double r) {
    final app = context.app;
    final portrait = portraits.firstWhere((x) => x.id == pl.portraitId, orElse: () => portraits.first);
    final frame = frames.firstWhere((x) => x.id == pl.frameId, orElse: () => frames.first);
    return Column(
      children: [
        ProfileAvatar(portrait: portrait, frame: frame, size: 64, lang: app.lang),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                pl.name,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            if (pl.isBot) const BotTag(),
          ],
        ),
        Text(
          pct(r),
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: context.tone(r)),
        ),
      ],
    );
  }
}

/// „Wer hat gepunktet?“: Beitrag jeder Position zur eigenen Rendite.
class _Contributions extends StatelessWidget {
  final Match m;
  const _Contributions(this.m);
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    return FutureBuilder<List<(String, double)>>(
      future: app.matchContributions(m),
      builder: (context, snap) {
        final rows = snap.data ?? const [];
        if (rows.isEmpty) return const SizedBox.shrink();
        final mx = rows.map((r) => r.$2.abs()).reduce((a, b) => a > b ? a : b);
        return AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(app.tr('Top & Flop', 'Top & flop'), style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
                  Label(app.tr('Beitrag zur Rendite', 'Contribution to return')),
                ],
              ),
              const SizedBox(height: 6),
              for (final r in rows)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 56,
                        child: Text(r.$1, style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, c) {
                            final w = mx == 0 ? 0.0 : r.$2.abs() / mx * c.maxWidth / 2;
                            return Stack(
                              children: [
                                Container(
                                  height: 10,
                                  decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(99)),
                                ),
                                Positioned(
                                  left: r.$2 >= 0 ? c.maxWidth / 2 : c.maxWidth / 2 - w,
                                  child: Container(
                                    width: w,
                                    height: 10,
                                    decoration: BoxDecoration(color: r.$2 >= 0 ? p.up : p.down, borderRadius: BorderRadius.circular(99)),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                      SizedBox(
                        width: 64,
                        child: Text(
                          pct(r.$2),
                          textAlign: TextAlign.right,
                          style: TextStyle(color: context.tone(r.$2), fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Match-Depot mit Handeln: Positionen antippen oder „Handeln“ für neue Werte.
class _Portfolio extends StatelessWidget {
  final Match m;
  const _Portfolio(this.m);

  String _feeNote(AppState app) => m.freeOrdersLeft > 0
      ? app.tr('Gratis-Order · noch ${m.freeOrdersLeft}', 'Free order · ${m.freeOrdersLeft} left')
      : app.tr('Gebühr 1 € + Spread', 'Fee €1 + spread');

  Future<void> _done(BuildContext context, String sym, int d, double cost) async {
    final app = context.app;
    final name = assetBySymbol(sym).name;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          d > 0
              ? app.tr('$name für ${eur(d.toDouble())} gekauft · Kosten ${eurCents(cost)}', 'Bought $name for ${eur(d.toDouble())} · cost ${eurCents(cost)}')
              : app.tr('$name für ${eur(-d.toDouble())} verkauft · Kosten ${eurCents(cost)}', 'Sold $name for ${eur(-d.toDouble())} · cost ${eurCents(cost)}'),
        ),
      ),
    );
  }

  Future<void> _order(BuildContext context, String sym, int d) async {
    final app = context.app;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final cost = await app.tradeMatch(m, sym, d);
      if (context.mounted) await _done(context, sym, d, cost);
    } on DepotNotSaved {
      messenger.showSnackBar(SnackBar(content: Text(app.depotNotSavedText)));
    }
  }

  Future<void> _tradeOne(BuildContext context, String sym) async {
    final app = context.app;
    final d = await showTradeSheet(context, assetBySymbol(sym), held: app.matchHeld(m, sym), free: app.matchCash(m), feeNote: _feeNote(app));
    if (d == null || d == 0 || !context.mounted) return;
    await _order(context, sym, d);
  }

  Future<void> _trade(BuildContext context) async {
    final app = context.app;
    final res = await showModalBottomSheet<(String, int)>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.pal.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => AssetPicker(
        held: {for (final h in m.mine) h.symbol: app.matchHeld(m, h.symbol)},
        free: app.matchCash(m),
        slots: 10 + app.perks.extraAssetsPerIndex - m.mine.length,
        feeNote: _feeNote(app),
      ),
    );
    if (res == null || res.$2 == 0 || !context.mounted) return;
    await _order(context, res.$1, res.$2);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final cash = app.matchCash(m);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(app.tr('Depot', 'Portfolio'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              ),
              Label('${app.tr('Gratis-Orders', 'Free orders')}: ${m.freeOrdersLeft}'),
            ],
          ),
          const SizedBox(height: 10),
          if (m.noDepot)
            Label(
              app.tr(
                'Kein Depot gesetzt: Dein Startkapital liegt als Bargeld im Match und bringt 0 %. Über „Handeln“ kannst du noch kaufen.',
                'No portfolio set: your starting capital sits in the match as cash and returns 0%. You can still buy via “Trade”.',
              ),
            )
          else
            AllocationBar(m.mine),
          for (final h in m.mine)
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _tradeOne(context, h.symbol),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Ticker(h.symbol, assetIndex(h.symbol), size: 34),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        assetBySymbol(h.symbol).name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(eur(app.matchHeld(m, h.symbol).toDouble()), style: const TextStyle(fontWeight: FontWeight.w800)),
                        Text('${dec(app.matchHeld(m, h.symbol) / app.matchValue(m) * 100, 1)} %', style: TextStyle(fontSize: 11, color: p.sub)),
                      ],
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.chevron_right, color: p.sub),
                  ],
                ),
              ),
            ),
          if (cash > 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Expanded(child: Label(app.tr('Bargeld', 'Cash'))),
                  Text(eur(cash.toDouble()), style: const TextStyle(fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          if (m.feesPaid > 0) Label('${app.tr('Gebühren', 'Fees')}: ${eurCents(m.feesPaid)}'),
          const SizedBox(height: 10),
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: () => _trade(context),
            icon: const Icon(Icons.swap_vert_rounded),
            label: Text(app.tr('Handeln', 'Trade'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}
