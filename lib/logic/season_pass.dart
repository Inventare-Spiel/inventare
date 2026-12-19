/// Saison-Pass: 20 Stufen pro Monatssaison, kostenlos für alle, nichts zu kaufen.
/// Stufen gibt es mit der XP, die du in der Saison sammelst.
/// Profilbilder und Rahmen aus dem Pass bleiben für immer freigeschaltet.
const passTiers = 20;
const passXpPerTier = 100;

enum PassKind { bricks, portrait, frame }

class PassReward {
  final int tier;
  final PassKind kind;
  final String id; // Profilbild- oder Rahmen-ID
  final int bricks;
  const PassReward(this.tier, this.kind, {this.id = '', this.bricks = 0});

  /// Schlüssel für die dauerhafte Freischaltung (p:quant, f:winter).
  String get key => kind == PassKind.portrait ? 'p:$id' : 'f:$id';
}

const passRewards = [
  PassReward(1, PassKind.bricks, bricks: 10),
  PassReward(2, PassKind.portrait, id: 'quant'),
  PassReward(3, PassKind.bricks, bricks: 15),
  PassReward(4, PassKind.frame, id: 'bronze'),
  PassReward(5, PassKind.bricks, bricks: 20),
  PassReward(6, PassKind.portrait, id: 'crypto'),
  PassReward(7, PassKind.bricks, bricks: 20),
  PassReward(8, PassKind.frame, id: 'winter'),
  PassReward(9, PassKind.bricks, bricks: 25),
  PassReward(10, PassKind.portrait, id: 'baron'),
  PassReward(11, PassKind.bricks, bricks: 25),
  PassReward(12, PassKind.frame, id: 'silver'),
  PassReward(13, PassKind.bricks, bricks: 30),
  PassReward(14, PassKind.portrait, id: 'titan'),
  PassReward(15, PassKind.bricks, bricks: 30),
  PassReward(16, PassKind.frame, id: 'bull'),
  PassReward(17, PassKind.bricks, bricks: 40),
  PassReward(18, PassKind.portrait, id: 'wolf'),
  PassReward(19, PassKind.bricks, bricks: 50),
  PassReward(20, PassKind.frame, id: 'gold'),
];

int passTierForXp(int seasonXp) => (seasonXp ~/ passXpPerTier).clamp(0, passTiers);
double passProgress(int seasonXp) => passTierForXp(seasonXp) >= passTiers ? 1 : (seasonXp % passXpPerTier) / passXpPerTier;
