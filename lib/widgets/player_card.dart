import 'package:flutter/material.dart';
import '../logic/match.dart';
import '../logic/matchmaking.dart';

import '../data/catalog.dart';
import '../data/cloud.dart';
import '../logic/cosmetics.dart';
import '../logic/investor_type.dart';
import '../logic/progression.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'common.dart';
import 'profile_avatar.dart';
import 'tier_badge.dart';
import 'title_plate.dart';

/// Kompakter Spieler-Überblick zum Vergleichen: Profilbild, Titel,
/// aktuelle und beste Liga, Kennzahlen.
class PlayerInfo {
  final String name;
  final bool isBot, isMe;
  final String portraitId, frameId;
  final int? titleIndex; // 0..9, null = (noch) nicht bekannt
  final Tier tier;
  final Tier? bestTier; // null = nicht bekannt (speichert der Server bisher nicht)
  final int lp;
  final int? bestStreak; // null = (noch) nicht bekannt
  final List<int> record; // [S, U, N]
  /// Nur beim eigenen Profil gesetzt. Depots anderer kommen aus dem laufenden Match gegen sie (siehe [PlayerCard]).
  final List<Holding> holdings;
  final String? styleDe, styleEn;

  /// Ewige Top-Position (meistes investiertes Kapital über alle Matches). Für alle sichtbar.
  final String? topSymbol;
  const PlayerInfo({
    required this.name,
    required this.isBot,
    this.isMe = false,
    required this.portraitId,
    required this.frameId,
    this.titleIndex,
    required this.tier,
    this.bestTier,
    required this.lp,
    this.bestStreak,
    required this.record,
    this.holdings = const [],
    this.styleDe,
    this.styleEn,
    this.topSymbol,
  });

  /// Letzte 5 Matches, neuestes rechts: 0 = Sieg, 1 = Unentschieden, 2 = Niederlage.
  /// Bis der Server echte Verläufe liefert, stabil aus Bilanz und Name abgeleitet.
  List<int> get lastFive {
    final pool = [for (var k = 0; k < 3; k++) ...List.filled(record[k], k)];
    if (pool.isEmpty) return const [];
    var h = name.codeUnits.fold<int>(11, (a, c) => (a * 31 + c) & 0x7fffffff);
    for (var i = pool.length - 1; i > 0; i--) {
      h = (h * 1103515245 + 12345) & 0x7fffffff;
      final j = h % (i + 1);
      final t = pool[i];
      pool[i] = pool[j];
      pool[j] = t;
    }
    return pool.length <= 5 ? pool : pool.sublist(pool.length - 5);
  }

  int get winRate => ((record[0] / ((record[0] + record[2]) == 0 ? 1 : record[0] + record[2])) * 100).round();

  /// Der eigene Spieler.
  factory PlayerInfo.me(AppState app, {List<Holding> holdings = const []}) => PlayerInfo(
    name: app.displayName,
    isBot: false,
    isMe: true,
    portraitId: app.portraitId,
    frameId: app.frameId,
    titleIndex: titles.indexWhere((t) => t.id == app.titleId).clamp(0, titles.length - 1),
    tier: app.tier,
    bestTier: app.tier,
    lp: app.myLp,
    bestStreak: app.bestStreak,
    record: app.myRecord,
    holdings: holdings,
    topSymbol: allTimeTopSymbol(app.matches),
  );

  /// Bots und Mitspieler im Demo-Modus ohne Server: Profilbild, Rahmen, Titel und beste Liga werden
  /// stabil aus dem Namen abgeleitet. Für echte Spieler nie verwenden, siehe [memberInfo].
  /// [strategy] (feste Bot-Strategie) bestimmt nur die ewige Top-Position, das Profil zeigt sie nicht als Depot.
  factory PlayerInfo.other({
    required String name,
    required bool isBot,
    required Tier tier,
    required int lp,
    required List<int> record,
    List<Holding> strategy = const [],
    String? styleDe,
    String? styleEn,
  }) {
    final h = name.codeUnits.fold<int>(7, (a, c) => (a * 31 + c) & 0x7fffffff);
    const fr = ['plain', 'bronze', 'silver', 'gold', 'bell', 'veteran', 'neon', 'emerald', 'season_bronze', 'season_silver'];
    return PlayerInfo(
      name: name,
      isBot: isBot,
      portraitId: portraits[h % portraits.length].id,
      frameId: fr[h % fr.length],
      titleIndex: 2 + h % 6,
      tier: tier,
      bestTier: Tier.values[(tier.index + h % 3).clamp(0, Tier.values.length - 1)],
      lp: lp,
      bestStreak: 1 + h % 6,
      record: record,
      styleDe: styleDe,
      styleEn: styleEn,
      topSymbol: fallbackTopSymbol(name, strategy),
    );
  }
}

/// Gegner im Duell: echtes Profil vom Server, sonst stabil aus dem Namen abgeleitet.
PlayerInfo opponentInfo(Player o, AppState app) {
  // Echter Gegner: sein Profil liegt am Match
  final rival = o.isBot ? null : app.matches.where((m) => m.isDuel && m.opponentId == o.id).firstOrNull?.rival;
  if (rival != null) return profileInfo(CloudProfile.fromRow(rival));
  if (!o.isBot && cloudProfiles.containsKey(o.name)) return friendInfo(o.name);
  final n = o.matchesPlayed;
  final h = o.name.codeUnits.fold<int>(5, (a, c) => (a * 37 + c) & 0x7fffffff);
  final d = n ~/ 10, w = ((n - d) * (45 + h % 15)) ~/ 100;
  return PlayerInfo.other(name: o.name, isBot: o.isBot, tier: o.tier, lp: o.lp, record: [w, d, n - d - w]);
}

/// Echter Spieler aus der Liga-Tabelle. Punkte, Bilanz und Liga kommen aus der Gruppe, der Rest aus seinem
/// Profil [cp]. Ohne Profil (lädt noch oder kein Netz) bleiben Rang und beste Serie leer, statt etwas zu erfinden.
PlayerInfo memberInfo(GroupMember m, Tier tier, [CloudProfile? cp]) => PlayerInfo(
  name: m.name,
  isBot: false,
  portraitId: cp?.portrait ?? m.portraitId ?? 'broker',
  frameId: cp?.frame ?? m.frameId ?? 'plain',
  titleIndex: cp?.titleIndex.clamp(0, titles.length - 1),
  tier: tier,
  lp: m.points,
  bestStreak: cp?.bestStreak,
  record: m.record,
);

/// Profil eines echten Spielers, wie es der Server liefert.
/// Beste Liga und Top-Position speichert der Server nicht, deshalb bleiben sie leer.
PlayerInfo profileInfo(CloudProfile cp) {
  final tier = Tier.values.asNameMap()[cp.tier] ?? Tier.bronze;
  return PlayerInfo(
    name: cp.name,
    isBot: false,
    portraitId: cp.portrait,
    frameId: cp.frame,
    titleIndex: cp.titleIndex.clamp(0, titles.length - 1),
    tier: tier,
    lp: cp.lp,
    bestStreak: cp.bestStreak,
    record: cp.record.length == 3 ? cp.record : const [0, 0, 0],
  );
}

/// Profil eines Freundes. Bis der Server echte Profile liefert, stabil aus dem Namen abgeleitet.
PlayerInfo friendInfo(String name) {
  final cp = cloudProfiles[name];
  if (cp != null) return profileInfo(cp);
  final h = name.codeUnits.fold<int>(3, (a, c) => (a * 29 + c) & 0x7fffffff);
  final w = 4 + h % 14, d = h % 4, l = 2 + (h ~/ 7) % 10;
  return PlayerInfo.other(name: name, isBot: false, tier: Tier.values[h % 6], lp: 300 + h % 2400, record: [w, d, l]);
}

/// [match]: aus diesem Match geöffnet, dann zählt nur dessen Depot. Sonst alle laufenden Matches gegen den Spieler.
/// [full]: vollständiges Profil, das noch lädt. Bis dahin (und bei null) steht [pl] auf der Karte.
Future<void> showPlayerCard(BuildContext context, PlayerInfo pl, {Match? match, Future<PlayerInfo?>? full}) {
  final app = context.app;
  final me = PlayerInfo.me(app);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.pal.card,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
        child: FutureBuilder<PlayerInfo?>(
          future: full,
          builder: (_, s) => PlayerCard(pl: s.data ?? pl, me: me, match: match),
        ),
      ),
    ),
  );
}

class PlayerCard extends StatelessWidget {
  final PlayerInfo pl, me;
  final Match? match;
  const PlayerCard({super.key, required this.pl, required this.me, this.match});

  /// Laufende Matches gegen diesen Spieler. Nur deren Depots sind per Scouting sichtbar:
  /// Jeder kann mehrere Matches mit verschiedenen Depots gleichzeitig spielen.
  List<Match> _duels(AppState app) => pl.isMe
      ? const []
      : [
          for (final m in app.activeMatches)
            if (m.opponent == pl.name && m.opponentIsBot == pl.isBot && m.theirs.isNotEmpty && (match == null || m.id == match!.id)) m,
        ];

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final duels = _duels(app);
    final portrait = portraits.firstWhere((x) => x.id == pl.portraitId, orElse: () => portraits.first);
    final frame = frames.firstWhere((x) => x.id == pl.frameId, orElse: () => frames.first);
    Widget league(String label, Tier t) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(14)),
        child: Row(
          children: [
            TierBadge(t, size: 36),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(fontSize: 11, color: p.sub)),
                  Text(
                    t.name2(app.lang),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    Widget stat(String label, String v) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
        decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(14)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 11, color: p.sub)),
            Text(v, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
    Widget formDot(int k) {
      final c = [p.up, p.sub, p.down][k];
      return Container(
        width: 30,
        height: 30,
        margin: const EdgeInsets.only(right: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: c.withValues(alpha: .2),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: c, width: 1.5),
        ),
        child: Text(
          app.tr(['S', 'U', 'N'][k], ['W', 'D', 'L'][k]),
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: c),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            ProfileAvatar(portrait: portrait, frame: frame, size: 96, lang: app.lang),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          pl.name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                        ),
                      ),
                      if (pl.isBot) const BotTag(),
                    ],
                  ),
                  if (pl.titleIndex case final i?) ...[const SizedBox(height: 6), TitlePlate(title: titles[i], lang: app.lang)],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            league(app.tr('Aktuelle Liga', 'Current league'), pl.tier),
            if (pl.bestTier case final t?) ...[const SizedBox(width: 8), league(app.tr('Beste Liga', 'Best league'), t)],
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            stat(app.tr('Liga-Punkte', 'League points'), dec(pl.lp.toDouble(), 0)),
            const SizedBox(width: 8),
            stat(app.tr('Siegquote', 'Win rate'), '${pl.winRate} %'),
            const SizedBox(width: 8),
            stat(app.tr('Beste Serie', 'Best streak'), '${pl.bestStreak ?? '–'}'),
          ],
        ),
        if (pl.lastFive.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(14)),
            child: Row(
              children: [
                Expanded(
                  child: Text(app.tr('Letzte 5 Matches', 'Last 5 matches'), style: TextStyle(fontSize: 12, color: p.sub)),
                ),
                for (final k in pl.lastFive) formDot(k),
              ],
            ),
          ),
        ],
        if (!pl.isBot && !pl.isMe) ...[const SizedBox(height: 12), _FriendButton(name: pl.name)],
        if (pl.isBot) ...[
          const SizedBox(height: 10),
          Label(
            app.tr(
              'Bot mit Strategie „${pl.styleDe ?? '–'}“. Er füllt deine Gruppe auf, bis genug Spieler da sind.',
              'Bot with the “${pl.styleEn ?? '–'}” strategy. It fills your group until there are enough players.',
            ),
          ),
        ],
        if (pl.topSymbol != null) ...[const SizedBox(height: 14), _TopPosition(symbol: pl.topSymbol!)],
        if (pl.isMe && pl.holdings.isNotEmpty) ...[
          const SizedBox(height: 14),
          _CurrentHoldings(title: app.tr('Aktuelles Depot', 'Current portfolio'), holdings: pl.holdings, isMe: true),
        ],
        for (final m in duels) ...[
          const SizedBox(height: 14),
          _CurrentHoldings(
            title: duels.length == 1
                ? app.tr('Depot im Match gegen dich', 'Portfolio in the match against you')
                : app.tr('Depot im Match gegen dich (noch ${m.timeLeftLabel('de')})', 'Portfolio in the match against you (${m.timeLeftLabel('en')} left)'),
            holdings: m.theirs,
          ),
        ],
      ],
    );
  }
}

/// Ewige Top-Position mit dem Anlegertyp, der sich daraus ergibt.
class _TopPosition extends StatelessWidget {
  final String symbol;
  const _TopPosition({required this.symbol});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final t = investorTypeFor(symbol);
    return Container(
      key: const Key('topPosition'),
      padding: const EdgeInsets.fromLTRB(11, 10, 11, 10),
      decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          Ticker(symbol, 0, size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(app.tr('Ewige Top-Position', 'All-time top position'), style: TextStyle(fontSize: 11, color: p.sub)),
                Text(assetBySymbol(symbol).name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            key: const Key('investorType'),
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: p.acc.withValues(alpha: .15),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: p.acc.withValues(alpha: .6)),
            ),
            child: Text(app.tr(t.de, t.en), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: p.acc)),
          ),
        ],
      ),
    );
  }
}

/// Ein Depot: das eigene ganz, das des Gegners im Match nur so viele größte Positionen, wie der Bankturm (Scouting) erlaubt.
/// Beim Gegner steht nur, welche Werte es sind: kein Anteil und nicht, wie viele Positionen er insgesamt hat.
class _CurrentHoldings extends StatelessWidget {
  final String title;
  final List<Holding> holdings;
  final bool isMe;
  const _CurrentHoldings({required this.title, required this.holdings, this.isMe = false});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final sorted = [...holdings]..sort((a, b) => b.weight.compareTo(a.weight));
    final scout = app.perks.scoutPositions;
    final n = isMe ? sorted.length : scout.clamp(0, sorted.length);
    return Column(
      key: const Key('currentHoldings'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        if (isMe) AllocationBar(holdings),
        for (var i = 0; i < n; i++)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Ticker(sorted[i].symbol, i, size: 30),
            title: Text(assetBySymbol(sorted[i].symbol).name, overflow: TextOverflow.ellipsis),
            trailing: isMe ? Text('${(sorted[i].weight * 100).round()} %') : null,
          ),
        // Hängt nur an der Bankturm-Stufe, sonst verriete der Hinweis die Größe des Depots
        if (!isMe && scout < 3)
          Container(
            key: const Key('holdingsLocked'),
            margin: const EdgeInsets.only(top: 4),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
            decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(14)),
            child: Row(
              children: [
                Icon(Icons.lock_rounded, size: 18, color: p.sub),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    scout == 0
                        ? app.tr(
                            'Die Positionen deines Gegners siehst du nur mit Scouting. Bau den Bankturm aus: Stufe 1 zeigt die größte Position, Stufe 2 die zwei größten, Stufe 3 die drei größten.',
                            'Your opponent\'s positions are only visible with scouting. Upgrade the bank tower: level 1 shows the largest position, level 2 the two largest, level 3 the three largest.',
                          )
                        : app.tr('Mehr Scouting mit dem nächsten Bankturm-Ausbau.', 'More scouting with the next bank tower upgrade.'),
                    style: TextStyle(fontSize: 12, color: p.sub),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Freundschaft direkt aus dem Spielerprofil: Anfrage senden, annehmen oder Status sehen.
class _FriendButton extends StatelessWidget {
  final String name;
  const _FriendButton({required this.name});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    if (app.isFriend(name)) {
      return Row(
        children: [
          Icon(Icons.people_alt_rounded, color: p.up, size: 20),
          const SizedBox(width: 6),
          Text(
            app.tr('Ihr seid befreundet', 'You are friends'),
            style: TextStyle(fontWeight: FontWeight.w700, color: p.up),
          ),
        ],
      );
    }
    if (app.friendIn.contains(name)) {
      return FilledButton.icon(
        key: const Key('friendAccept'),
        onPressed: () => app.acceptFriend(name),
        icon: const Icon(Icons.check_rounded),
        label: Text(app.tr('Anfrage annehmen', 'Accept request')),
      );
    }
    if (app.isRequested(name)) {
      return OutlinedButton.icon(
        onPressed: () => app.cancelFriendRequest(name),
        icon: const Icon(Icons.schedule_rounded),
        label: Text(app.tr('Anfrage gesendet · zurückziehen', 'Request sent · withdraw')),
      );
    }
    return FilledButton.icon(
      key: const Key('friendAdd'),
      onPressed: () => app.sendFriendRequest(name),
      icon: const Icon(Icons.person_add_alt_1_rounded),
      label: Text(app.tr('Als Freund hinzufügen', 'Add friend')),
    );
  }
}
