/// Saison-Pass: 20 Stufen pro Wochensaison, kostenlos für alle, nichts zu kaufen.
/// Stufen gibt es mit der XP aus Matches, Tagesbonus, Quiz und Lektionen. Erfolge zählen nicht mit, sonst wäre der
/// Pass mit ein paar Erfolgen (bis 600 XP) an einem Tag durch.
/// Profilbilder und Rahmen mit eigener Bedingung (Rang, Siegesserie) gibt es hier bewusst nicht, nur den Event-Rahmen.
/// Der Rahmen aus dem Pass bleibt für immer freigeschaltet.
const passTiers = 20;
const passXpPerTier = 45;

enum PassKind { bricks, orders, frame }

class PassReward {
  final int tier;
  final PassKind kind;
  final String id; // Rahmen-ID
  final int amount; // Münzen oder Gratis-Orders fürs nächste Match
  const PassReward(this.tier, this.kind, {this.id = '', this.amount = 0});

  /// Schlüssel für die dauerhafte Freischaltung (f:winter).
  String get key => 'f:$id';
}

const passRewards = [
  PassReward(1, PassKind.bricks, amount: 1),
  PassReward(2, PassKind.orders, amount: 2),
  PassReward(3, PassKind.bricks, amount: 1),
  PassReward(4, PassKind.bricks, amount: 1),
  PassReward(5, PassKind.bricks, amount: 1),
  PassReward(6, PassKind.orders, amount: 2),
  PassReward(7, PassKind.bricks, amount: 1),
  PassReward(8, PassKind.bricks, amount: 1),
  PassReward(9, PassKind.bricks, amount: 1),
  PassReward(10, PassKind.orders, amount: 2),
  PassReward(11, PassKind.bricks, amount: 1),
  PassReward(12, PassKind.bricks, amount: 1),
  PassReward(13, PassKind.bricks, amount: 2),
  PassReward(14, PassKind.orders, amount: 2),
  PassReward(15, PassKind.bricks, amount: 2),
  PassReward(16, PassKind.bricks, amount: 2),
  PassReward(17, PassKind.bricks, amount: 2),
  PassReward(18, PassKind.orders, amount: 2),
  PassReward(19, PassKind.bricks, amount: 3),
  PassReward(20, PassKind.frame, id: 'winter'),
];

int passTierForXp(int seasonXp) => (seasonXp ~/ passXpPerTier).clamp(0, passTiers);
double passProgress(int seasonXp) => passTierForXp(seasonXp) >= passTiers ? 1 : (seasonXp % passXpPerTier) / passXpPerTier;
