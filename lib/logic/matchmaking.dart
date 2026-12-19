import 'dart:math';

import '../models.dart';

/// Matchmaking mit Bots.
///
/// Zum Start gibt es kaum echte Spieler. Deshalb gilt überall dieselbe Regel:
/// echte Spieler zuerst, alles, was fehlt, füllen Bots auf.
/// Bots sind in der App immer als Bot gekennzeichnet. Sie halten feste,
/// nachvollziehbare Strategie-Depots und bewegen sich mit echten Kursen,
/// es wird also nichts zufällig gewürfelt.
/// Der Server muss dieselben Regeln umsetzen (Gruppen auffüllen, Gegner suchen).

class Player {
  final String id, name;
  final int lp;
  final Tier tier;
  final bool isBot;
  final BotStrategy? strategy;
  final int matchesPlayed; // Erfahrung: so viele Matches schon gespielt
  const Player({required this.id, required this.name, required this.lp, required this.tier, this.isBot = false, this.strategy, this.matchesPlayed = 0});
}

/// Extra-XP gegen erfahrene Gegner: ab 100 Matches +15, ab 300 +30.
int experienceBonusXp(int opponentMatches) => opponentMatches >= 300 ? 30 : (opponentMatches >= 100 ? 15 : 0);

/// Feste Bot-Strategien. Jede ist ein typischer Anleger-Stil.
enum BotStrategy { world, tech, dividend, allWeather, crypto, gold, emerging, quality }

extension BotStrategyInfo on BotStrategy {
  String name2(String lang) => (lang == 'en'
      ? const ['World ETF fan', 'Tech hunter', 'Dividend collector', 'All-weather', 'Crypto fan', 'Gold bunker', 'Emerging markets', 'Quality stocks']
      : const ['Welt-ETF-Fan', 'Tech-Jäger', 'Dividenden-Sammler', 'Allwetter', 'Krypto-Fan', 'Gold-Bunker', 'Schwellenländer', 'Qualitätsaktien'])[index];

  /// Wunsch-Depot (Symbol, Gewicht). Gesperrte Anlageklassen werden beim Bauen entfernt.
  List<(String, double)> get wish => switch (this) {
    BotStrategy.world => const [('IWDA', .7), ('EIMI', .15), ('SXR8', .15)],
    BotStrategy.tech => const [('EQQQ', .4), ('NVDA', .2), ('MSFT', .2), ('ASML', .2)],
    BotStrategy.dividend => const [('IWDA', .4), ('ALV', .2), ('SAP', .2), ('NOVO', .2)],
    BotStrategy.allWeather => const [('IWDA', .4), ('AGGH', .25), ('SGLD', .15), ('XEON', .2)],
    BotStrategy.crypto => const [('IWDA', .6), ('BTC', .25), ('ETH', .15)],
    BotStrategy.gold => const [('IWDA', .5), ('SGLD', .3), ('XGLE', .2)],
    BotStrategy.emerging => const [('EIMI', .5), ('IWDA', .3), ('ASML', .2)],
    BotStrategy.quality => const [('MSFT', .25), ('AAPL', .25), ('NOVO', .25), ('IWDA', .25)],
  };
}

const botNames = [
  'Vega',
  'Orion',
  'Atlas',
  'Nova',
  'Lyra',
  'Kepler',
  'Juno',
  'Sirius',
  'Rigel',
  'Altair',
  'Mira',
  'Castor',
  'Pollux',
  'Deneb',
  'Polaris',
  'Electra',
  'Hydra',
  'Phoenix',
  'Cassia',
  'Draco',
  'Ara',
  'Carina',
  'Lynx',
  'Pavo',
  'Tucana',
  'Vela',
  'Corvus',
  'Indus',
  'Norma',
  'Pyxis',
];

/// Baut das Depot eines Bots. Nur Anlageklassen, die in der Liga erlaubt sind,
/// der Rest geht in den Welt-ETF. Gewichte summieren sich auf 1.
List<Holding> botPortfolio(BotStrategy s, AssetClass Function(String) classOf, Set<AssetClass> unlocked, {String fallback = 'IWDA'}) {
  final out = <String, double>{};
  for (final (sym, w) in s.wish) {
    final key = unlocked.contains(classOf(sym)) ? sym : fallback;
    out[key] = (out[key] ?? 0) + w;
  }
  return [for (final e in out.entries) Holding(e.key, e.value)];
}

Player makeBot(Random r, Tier tier, int lpAround, {int spread = 600, Set<String> taken = const {}}) {
  final free = botNames.where((n) => !taken.contains('bot_$n')).toList();
  final name = free.isEmpty ? '${botNames[r.nextInt(botNames.length)]} ${r.nextInt(90) + 10}' : free[r.nextInt(free.length)];
  return Player(
    id: 'bot_$name',
    name: name,
    lp: lpAround + r.nextInt(spread * 2 + 1) - spread,
    tier: tier,
    isBot: true,
    strategy: BotStrategy.values[r.nextInt(BotStrategy.values.length)],
    // Bots haben Erfahrung passend zur Liga, mit Streuung
    matchesPlayed: 8 + tier.index * 40 + r.nextInt(60 + tier.index * 60),
  );
}

/// Füllt eine Liga-Gruppe: erst die echten Spieler (höchstens [size]), dann Bots.
List<Player> fillGroup(List<Player> humans, {required Tier tier, int size = 30, int seed = 0, int botLp = 2500}) {
  final r = Random(seed);
  final group = humans.where((p) => !p.isBot).take(size).toList();
  final taken = <String>{};
  while (group.length < size) {
    final b = makeBot(r, tier, botLp, spread: 2200, taken: taken);
    taken.add(b.id);
    group.add(b);
  }
  return group;
}

/// Sucht einen Gegner: zuerst ein echter Spieler aus derselben Liga mit möglichst
/// ähnlichen LP (höchstens [maxGap] entfernt). Ist niemand frei, gibt es einen Bot
/// mit ähnlicher Stärke.
Player findOpponent(Player me, List<Player> queue, {int maxGap = 1500, int? seed}) {
  final humans = queue.where((p) => !p.isBot && p.id != me.id && p.tier == me.tier && (p.lp - me.lp).abs() <= maxGap).toList()
    ..sort((a, b) => (a.lp - me.lp).abs().compareTo((b.lp - me.lp).abs()));
  if (humans.isNotEmpty) return humans.first;
  return makeBot(Random(seed), me.tier, me.lp, spread: 400);
}
