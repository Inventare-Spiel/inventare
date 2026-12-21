import 'dart:math';

import '../models.dart';

/// Liga-Punkte: Basis 1000, plus risikobereinigte Überrendite gegenüber dem
/// Welt-ETF (100 Punkte je Prozentpunkt), plus Challenge-XP.
///
/// Wer deutlich mehr Risiko nimmt als der Welt-ETF, bekommt seine Überrendite
/// anteilig gekürzt. So zählt kluges Investieren mehr als reines Zocken.
int leaguePoints({required double myReturn, required double benchReturn, required double myVol, required double benchVol, int challengeXp = 0}) {
  final excess = myReturn - benchReturn;
  final riskFactor = benchVol <= 0 ? 1.0 : max(1.0, myVol / benchVol);
  final adj = excess > 0 ? excess / riskFactor : excess;
  return (1000 + adj * 100 * 100 + challengeXp).round();
}

enum Outcome { promoted, stayed, relegated }

/// Ergebnis am Saisonende für eine Platzierung (1-basiert) in einer Gruppe.
/// [canPromote] = false, wenn die Insel-Pflicht der nächsten Liga fehlt: dann bleibt man.
Outcome seasonOutcome(Tier tier, int rank, int groupSize, {bool canPromote = true}) {
  if (tier.promote > 0 && rank <= tier.promote) return canPromote ? Outcome.promoted : Outcome.stayed;
  if (tier.relegate > 0 && rank > groupSize - tier.relegate) return Outcome.relegated;
  return Outcome.stayed;
}

Tier nextTier(Tier t, Outcome o) => switch (o) {
  Outcome.promoted => Tier.values[min(t.index + 1, Tier.values.length - 1)],
  Outcome.relegated => Tier.values[max(t.index - 1, 0)],
  Outcome.stayed => t,
};

/// Aktuelle Wochensaison: Montag 0 Uhr bis nächsten Montag 0 Uhr. ID nach ISO-Kalenderwoche, z. B. 2026-W51.
Season currentSeason([DateTime? now]) {
  final n = now ?? DateTime.now();
  final s = DateTime(n.year, n.month, n.day - (n.weekday - 1));
  final e = DateTime(s.year, s.month, s.day + 7);
  final thu = DateTime(s.year, s.month, s.day + 3);
  final week = thu.difference(DateTime(thu.year, 1, 1)).inDays ~/ 7 + 1;
  return Season('${thu.year}-W${week.toString().padLeft(2, '0')}', s, e);
}

const groupSize = 20;
