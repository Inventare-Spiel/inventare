class GlossaryEntry {
  final String de, en, textDe, textEn;
  const GlossaryEntry(this.de, this.en, this.textDe, this.textEn);
}

const glossary = [
  GlossaryEntry(
    'ETF',
    'ETF',
    'Ein börsengehandelter Fonds, der einen Index nachbildet, zum Beispiel die rund 1.500 größten Firmen der Industrieländer (MSCI World). Günstig und breit gestreut.',
    'An exchange-traded fund that tracks an index, for example the roughly 1,500 largest companies in developed markets (MSCI World). Cheap and broadly diversified.',
  ),
  GlossaryEntry(
    'MSCI World / ACWI',
    'MSCI World / ACWI',
    'MSCI World enthält Aktien aus 23 Industrieländern. Der ACWI nimmt zusätzlich Schwellenländer wie China oder Indien dazu.',
    'MSCI World holds stocks from 23 developed countries. ACWI adds emerging markets such as China or India.',
  ),
  GlossaryEntry(
    'TER',
    'TER',
    'Total Expense Ratio: die jährlichen laufenden Kosten eines Fonds in Prozent. Bei Welt-ETFs oft 0,1 bis 0,2 %.',
    'Total expense ratio: the annual running cost of a fund in percent. Often 0.1 to 0.2 % for world ETFs.',
  ),
  GlossaryEntry(
    'Volatilität',
    'Volatility',
    'Wie stark ein Kurs schwankt, als Jahreswert. Hohe Volatilität bedeutet größere Ausschläge nach oben und unten.',
    'How much a price swings, as an annual figure. High volatility means bigger moves up and down.',
  ),
  GlossaryEntry(
    'Max. Drawdown',
    'Max drawdown',
    'Der größte Verlust vom Höchststand bis zum Tiefpunkt. Zeigt, wie viel Nerven ein Depot kosten kann.',
    'The largest loss from peak to trough. Shows how much nerve a portfolio can cost.',
  ),
  GlossaryEntry(
    'Sharpe Ratio',
    'Sharpe ratio',
    'Rendite über dem risikolosen Zins geteilt durch die Volatilität. Höher heißt: mehr Rendite pro Risiko.',
    'Return above the risk-free rate divided by volatility. Higher means more return per unit of risk.',
  ),
  GlossaryEntry(
    'Diversifikation',
    'Diversification',
    'Geld auf viele Werte, Regionen und Anlageklassen verteilen, damit ein einzelner Absturz nicht das ganze Depot trifft.',
    'Spreading money across many assets, regions and asset classes so one crash does not hit the whole portfolio.',
  ),
  GlossaryEntry(
    'Rebalancing',
    'Rebalancing',
    'Die Gewichte regelmäßig auf die Zielaufteilung zurücksetzen. Verkauft Gewinner, kauft Verlierer nach.',
    'Resetting weights to the target allocation from time to time. Sells winners, tops up laggards.',
  ),
  GlossaryEntry(
    'Spread',
    'Spread',
    'Der Unterschied zwischen Kauf- und Verkaufskurs. Eine versteckte Gebühr bei jeder Order.',
    'The difference between buy and sell price. A hidden cost on every order.',
  ),
  GlossaryEntry(
    'Gehebelter ETF',
    'Leveraged ETF',
    'Bildet ein Vielfaches der Tagesbewegung ab, z. B. 2x. Über längere Zeit kann er durch Schwankungen deutlich schlechter laufen als erwartet.',
    'Tracks a multiple of the daily move, e.g. 2x. Over longer periods volatility can make it perform much worse than expected.',
  ),
  GlossaryEntry(
    'Private Equity',
    'Private equity',
    'Beteiligungen an nicht börsennotierten Firmen. Für Privatanleger meist über börsennotierte Beteiligungsgesellschaften oder ETFs.',
    'Stakes in unlisted companies. For private investors usually via listed investment companies or ETFs.',
  ),
  GlossaryEntry(
    'Zinseszins',
    'Compound interest',
    'Erträge werfen selbst wieder Erträge ab. Über Jahrzehnte der stärkste Hebel beim Vermögensaufbau.',
    'Returns earn returns of their own. Over decades the strongest lever for building wealth.',
  ),
];

class Lesson {
  final String id, titleDe, titleEn, bodyDe, bodyEn;
  final int minutes;
  const Lesson(this.id, this.titleDe, this.titleEn, this.bodyDe, this.bodyEn, this.minutes);
}

const lessons = [
  Lesson(
    'world',
    'Warum der Welt-ETF so schwer zu schlagen ist',
    'Why the world ETF is so hard to beat',
    'Ein Welt-ETF hält tausende Firmen zu sehr geringen Kosten. Studien zeigen, dass über 15 Jahre die große Mehrheit aktiver Fonds schlechter abschneidet als ihr Vergleichsindex, vor allem wegen höherer Kosten. Wer den Welt-ETF schlagen will, braucht also nicht nur gute Ideen, sondern muss auch Gebühren und Fehler klein halten.',
    'A world ETF holds thousands of companies at very low cost. Studies show that over 15 years the large majority of active funds underperform their benchmark, mainly because of higher costs. To beat the world ETF you need more than good ideas: you also have to keep fees and mistakes small.',
    4,
  ),
  Lesson(
    'risk',
    'Risiko verstehen: Schwankung und Drawdown',
    'Understanding risk: volatility and drawdown',
    'Rendite gibt es nicht ohne Risiko. Die Volatilität misst, wie stark ein Depot schwankt. Der maximale Drawdown zeigt den tiefsten Absturz. Ein Depot mit 40 % Drawdown braucht danach fast 67 % Gewinn, um wieder auf den alten Stand zu kommen.',
    'There is no return without risk. Volatility measures how much a portfolio swings. Max drawdown shows the deepest fall. A portfolio with a 40 % drawdown then needs almost 67 % gain to get back to where it was.',
    3,
  ),
  Lesson(
    'costs',
    'Kosten: der stille Renditekiller',
    'Costs: the silent return killer',
    'Auf 30 Jahre gerechnet macht 1 % mehr Kosten pro Jahr am Ende rund ein Viertel weniger Vermögen aus. Achte auf TER, Ordergebühren und Spreads. Deshalb kosten Orders auch in Inventare etwas.',
    'Over 30 years, 1 % higher annual cost leaves you with roughly a quarter less wealth. Watch TER, order fees and spreads. That is why orders cost something in Inventare too.',
    3,
  ),
  Lesson(
    'rebal',
    'Rebalancing: Wann und wie oft?',
    'Rebalancing: when and how often?',
    'Rebalancing hält das Risiko auf dem gewünschten Niveau. Einmal im Jahr reicht meist. Zu häufiges Umschichten kostet Gebühren und bringt selten mehr Rendite.',
    'Rebalancing keeps risk at the level you want. Once a year is usually enough. Rebalancing too often costs fees and rarely adds return.',
    3,
  ),
];

class RiskQuestion {
  final String de, en;
  final List<(String, String)> answers; // Punkte 1..n in Reihenfolge
  const RiskQuestion(this.de, this.en, this.answers);
}

const riskQuestions = [
  RiskQuestion('Wie lange willst du das Geld anlegen?', 'How long do you want to invest the money?', [
    ('Unter 3 Jahre', 'Under 3 years'),
    ('3 bis 7 Jahre', '3 to 7 years'),
    ('7 bis 15 Jahre', '7 to 15 years'),
    ('Über 15 Jahre', 'Over 15 years'),
  ]),
  RiskQuestion('Dein Depot fällt in einem Monat um 20 %. Was tust du?', 'Your portfolio falls 20 % in a month. What do you do?', [
    ('Alles verkaufen', 'Sell everything'),
    ('Einen Teil verkaufen', 'Sell some'),
    ('Nichts tun', 'Do nothing'),
    ('Nachkaufen', 'Buy more'),
  ]),
  RiskQuestion('Wie viel Erfahrung hast du mit Aktien und ETFs?', 'How much experience do you have with stocks and ETFs?', [
    ('Keine', 'None'),
    ('Ein wenig', 'A little'),
    ('Einige Jahre', 'A few years'),
    ('Viel', 'A lot'),
  ]),
  RiskQuestion('Was ist dir wichtiger?', 'What matters more to you?', [
    ('Sicherheit', 'Safety'),
    ('Eher Sicherheit', 'Mostly safety'),
    ('Eher Rendite', 'Mostly return'),
    ('Maximale Rendite', 'Maximum return'),
  ]),
];

/// Profil 1..5 aus der Summe der Antworten (4..16).
int riskProfile(int sum) => ((sum - 4) / 12 * 4).round() + 1;

const riskNames = <int, (String, String)>{
  1: ('Sicherheitsorientiert', 'Conservative'),
  2: ('Vorsichtig', 'Cautious'),
  3: ('Ausgewogen', 'Balanced'),
  4: ('Wachstumsorientiert', 'Growth'),
  5: ('Chancenorientiert', 'Aggressive'),
};

const riskTexts = <int, (String, String)>{
  1: (
    'Typisch wären überwiegend Anleihen und Geldmarkt, nur ein kleiner Aktienanteil.',
    'Typical would be mostly bonds and money market with only a small equity share.',
  ),
  2: ('Typisch wären 30 bis 50 % breite Aktien-ETFs, der Rest Anleihen.', 'Typical would be 30 to 50 % broad equity ETFs, the rest bonds.'),
  3: ('Typisch wären 60 bis 80 % breite Aktien-ETFs, der Rest Anleihen oder Gold.', 'Typical would be 60 to 80 % broad equity ETFs, the rest bonds or gold.'),
  4: ('Typisch wären 80 bis 100 % Aktien-ETFs, eventuell kleine Beimischungen.', 'Typical would be 80 to 100 % equity ETFs, perhaps small satellites.'),
  5: (
    'Hohe Aktienquote mit Beimischungen wie Einzelaktien oder Krypto. Große Schwankungen sind normal.',
    'High equity share with satellites such as single stocks or crypto. Big swings are normal.',
  ),
};
