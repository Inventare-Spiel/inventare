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

/// Ein Abschnitt einer Lektion mit Zwischenüberschrift.
class LessonSection {
  final String headDe, headEn, textDe, textEn;
  const LessonSection(this.headDe, this.headEn, this.textDe, this.textEn);
}

/// Eine Studie oder Quelle, auf die sich die Lektion stützt.
class LessonStudy {
  /// Autoren, Titel und Jahr (in beiden Sprachen gleich).
  final String source;
  final String findingDe, findingEn;
  const LessonStudy(this.source, this.findingDe, this.findingEn);
}

/// Multiple-Choice-Frage am Ende einer Lektion. [correct] ist der Index der richtigen Antwort.
class QuizQuestion {
  final String de, en;
  final List<(String, String)> answers;
  final int correct;
  final String explainDe, explainEn;
  const QuizQuestion(this.de, this.en, this.answers, this.correct, this.explainDe, this.explainEn);
}

class Lesson {
  final String id, titleDe, titleEn, introDe, introEn;
  final int minutes;
  final List<LessonSection> sections;
  final List<LessonStudy> studies;
  final String takeawayDe, takeawayEn;
  final List<QuizQuestion> quiz;
  const Lesson({
    required this.id,
    required this.titleDe,
    required this.titleEn,
    required this.minutes,
    required this.introDe,
    required this.introEn,
    required this.sections,
    required this.studies,
    required this.takeawayDe,
    required this.takeawayEn,
    required this.quiz,
  });
}

const lessons = [
  Lesson(
    id: 'world',
    titleDe: 'Warum der Welt-ETF so schwer zu schlagen ist',
    titleEn: 'Why the world ETF is so hard to beat',
    minutes: 6,
    introDe:
        'Ein Welt-ETF hält tausende Firmen aus vielen Ländern zu sehr geringen Kosten. Er versucht nicht, besser als der Markt zu sein, er ist der Markt. Genau das macht ihn zu einem der härtesten Gegner, die es gibt.',
    introEn:
        'A world ETF holds thousands of companies from many countries at very low cost. It does not try to beat the market, it is the market. That is exactly what makes it one of the toughest opponents there is.',
    sections: [
      LessonSection(
        'Die Rechnung hinter dem Markt',
        'The arithmetic behind the market',
        'Alle Anleger zusammen besitzen den ganzen Markt. Vor Kosten erzielen sie im Durchschnitt also genau die Marktrendite. Was der eine Fondsmanager mehr verdient, verdient ein anderer weniger. Nach Kosten liegt der durchschnittliche aktive Anleger deshalb zwangsläufig hinter dem Markt, und zwar ungefähr um seine Kosten. Ein Welt-ETF mit 0,2 % Kosten hat so einen eingebauten Vorsprung gegenüber einem aktiven Fonds mit 1,5 %.',
        'All investors together own the whole market. Before costs they therefore earn exactly the market return on average. What one fund manager gains, another loses. After costs the average active investor must therefore trail the market, by roughly their costs. A world ETF charging 0.2 % thus has a built-in lead over an active fund charging 1.5 %.',
      ),
      LessonSection(
        'Was die Zahlen zeigen',
        'What the numbers show',
        'Seit über 20 Jahren vergleicht S&P Dow Jones Indices aktive Fonds mit ihren Vergleichsindizes (SPIVA-Berichte). Das Ergebnis ist Jahr für Jahr ähnlich: Je länger der Zeitraum, desto mehr Fonds liegen hinten. Über 15 Jahre sind es bei großen US-Aktien rund 9 von 10 Fonds, in Europa sieht es ähnlich aus.',
        'For more than 20 years S&P Dow Jones Indices has compared active funds with their benchmarks (SPIVA reports). The result is similar every year: the longer the period, the more funds fall behind. Over 15 years about 9 out of 10 US large-cap funds trail, and Europe looks much the same.',
      ),
      LessonSection(
        'Glück oder Können?',
        'Luck or skill?',
        'Ein paar Fonds schlagen den Markt natürlich trotzdem. Das Problem: Man erkennt sie vorher kaum. Wer in den letzten Jahren vorne lag, liegt in den nächsten Jahren meist nicht wieder vorne. Gute Vergangenheitswerte sind oft eher Glück als Können.',
        'Some funds do beat the market, of course. The problem: you can hardly spot them in advance. Those who led in recent years rarely lead again in the next ones. Strong past results are often more luck than skill.',
      ),
    ],
    studies: [
      LessonStudy(
        'William F. Sharpe: The Arithmetic of Active Management (Financial Analysts Journal, 1991)',
        'Zeigt rein rechnerisch: Der durchschnittliche aktiv verwaltete Euro muss nach Kosten schlechter abschneiden als der durchschnittliche passiv verwaltete Euro.',
        'Shows purely mathematically that the average actively managed dollar must do worse after costs than the average passively managed dollar.',
      ),
      LessonStudy(
        'S&P Dow Jones Indices: SPIVA U.S. und Europe Scorecards (jährlich)',
        'Über 15 Jahre liegen rund 90 % der aktiven Aktienfonds hinter ihrem Vergleichsindex. Der SPIVA Persistence Scorecard zeigt: Nur sehr wenige Spitzenfonds bleiben mehrere Jahre in Folge im besten Viertel.',
        'Over 15 years about 90 % of active equity funds trail their benchmark. The SPIVA Persistence Scorecard shows that very few top funds stay in the best quarter several years in a row.',
      ),
      LessonStudy(
        'Eugene Fama und Kenneth French: Luck versus Skill in the Cross-Section of Mutual Fund Returns (Journal of Finance, 2010)',
        'Nach Kosten finden sich kaum Hinweise darauf, dass Fondsmanager mehr als ihre Gebühren durch echtes Können hereinholen.',
        'After costs there is little evidence that fund managers earn more than their fees through genuine skill.',
      ),
    ],
    takeawayDe:
        'Vor Kosten ist der Durchschnitt der Markt, nach Kosten liegt er dahinter. Wer den Welt-ETF schlagen will, braucht gute Ideen und muss gleichzeitig Kosten und Fehler klein halten.',
    takeawayEn:
        'Before costs the average is the market, after costs it trails. To beat the world ETF you need good ideas and must also keep costs and mistakes small.',
    quiz: [
      QuizQuestion(
        'Warum liegt der durchschnittliche aktive Fonds nach Kosten hinter dem Markt?',
        'Why does the average active fund trail the market after costs?',
        [
          ('Weil Fondsmanager schlecht ausgebildet sind', 'Because fund managers are poorly trained'),
          (
            'Weil alle Anleger zusammen den Markt bilden und aktive Fonds höhere Kosten haben',
            'Because all investors together are the market and active funds cost more',
          ),
          ('Weil ETFs mehr Aktien kaufen dürfen', 'Because ETFs are allowed to buy more stocks'),
        ],
        1,
        'Vor Kosten ist der Durchschnitt der Markt (Sharpe 1991). Die höheren Kosten ziehen den aktiven Durchschnitt darunter.',
        'before costs the average is the market (Sharpe 1991). Higher costs pull the active average below it.',
      ),
      QuizQuestion(
        'Wie viele aktive Aktienfonds lagen laut SPIVA über 15 Jahre hinter ihrem Index?',
        'According to SPIVA, how many active equity funds trailed their index over 15 years?',
        [('Etwa jeder dritte', 'About one in three'), ('Ungefähr die Hälfte', 'Roughly half'), ('Rund 9 von 10', 'About 9 out of 10')],
        2,
        'Rund 90 %. Je länger der Zeitraum, desto mehr Fonds fallen zurück.',
        'About 90 %. The longer the period, the more funds fall behind.',
      ),
      QuizQuestion(
        'Ein Fonds war drei Jahre lang Spitze. Was sagt das über die nächsten Jahre?',
        'A fund was top for three years. What does that say about the next years?',
        [
          ('Er bleibt sehr wahrscheinlich vorne', 'It will very likely stay ahead'),
          ('Wenig, Spitzenplätze halten sich selten', 'Little, top spots rarely last'),
          ('Er wird sicher abstürzen', 'It will surely crash'),
        ],
        1,
        'Der SPIVA Persistence Scorecard zeigt, dass kaum ein Spitzenfonds dauerhaft oben bleibt.',
        'The SPIVA Persistence Scorecard shows hardly any top fund stays on top for long.',
      ),
    ],
  ),
  Lesson(
    id: 'risk',
    titleDe: 'Risiko verstehen: Schwankung und Drawdown',
    titleEn: 'Understanding risk: volatility and drawdown',
    minutes: 5,
    introDe:
        'Rendite gibt es nicht ohne Risiko. Wer mehr verdienen will, muss größere Schwankungen aushalten. Damit du Risiko einschätzen kannst, helfen zwei Kennzahlen: Volatilität und maximaler Drawdown.',
    introEn:
        'There is no return without risk. If you want to earn more, you have to endure bigger swings. Two measures help you judge risk: volatility and maximum drawdown.',
    sections: [
      LessonSection(
        'Volatilität',
        'Volatility',
        'Die Volatilität misst, wie stark ein Kurs um seinen Durchschnitt schwankt, meist als Jahreswert. Ein breiter Aktien-ETF liegt oft bei 15 bis 20 %, eine einzelne Tech-Aktie leicht bei 40 % und mehr, Staatsanleihen deutlich darunter.',
        'Volatility measures how much a price swings around its average, usually as an annual figure. A broad equity ETF is often around 15 to 20 %, a single tech stock easily 40 % or more, government bonds well below.',
      ),
      LessonSection(
        'Drawdown und die Mathematik der Verluste',
        'Drawdown and the maths of losses',
        'Der maximale Drawdown ist der tiefste Absturz vom Höchststand. Verluste und Gewinne sind dabei nicht symmetrisch: Nach 20 % Minus braucht man 25 % Plus, nach 40 % schon fast 67 % und nach 50 % ganze 100 %, um wieder beim alten Stand zu sein. Der MSCI World hat in der Finanzkrise 2007 bis 2009 mehr als die Hälfte verloren, der Nasdaq-Index nach der Dotcom-Blase rund drei Viertel und brauchte etwa 15 Jahre bis zum alten Hoch.',
        'Maximum drawdown is the deepest fall from a peak. Losses and gains are not symmetric: after a 20 % loss you need 25 % to recover, after 40 % almost 67 %, and after 50 % a full 100 %. The MSCI World lost more than half in the 2007 to 2009 financial crisis, and the Nasdaq lost about three quarters after the dotcom bubble and needed roughly 15 years to reach its old high.',
      ),
      LessonSection(
        'Warum Verluste so weh tun',
        'Why losses hurt so much',
        'Verluste fühlen sich deutlich stärker an als gleich große Gewinne. Deshalb verkaufen viele Anleger in einem Absturz genau zum schlechtesten Zeitpunkt. Ein passendes Risiko ist eines, bei dem du auch im Crash ruhig bleiben kannst.',
        'Losses feel much stronger than gains of the same size. That is why many investors sell during a crash at exactly the worst moment. The right amount of risk is one you can stay calm with during a crash.',
      ),
    ],
    studies: [
      LessonStudy(
        'Harry Markowitz: Portfolio Selection (Journal of Finance, 1952; Nobelpreis 1990)',
        'Begründet die moderne Portfoliotheorie: Rendite und Risiko gehören zusammen und müssen gemeinsam betrachtet werden.',
        'Founded modern portfolio theory: return and risk belong together and must be considered jointly.',
      ),
      LessonStudy(
        'Daniel Kahneman und Amos Tversky: Prospect Theory (Econometrica, 1979; Nobelpreis 2002)',
        'Menschen bewerten Verluste ungefähr doppelt so stark wie gleich große Gewinne (Verlustaversion).',
        'People weigh losses roughly twice as heavily as gains of the same size (loss aversion).',
      ),
    ],
    takeawayDe:
        'Schau nicht nur auf die Rendite, sondern auch darauf, wie tief es fallen kann. Große Verluste brauchen überproportional große Gewinne, um sie wieder aufzuholen.',
    takeawayEn: 'Look not only at return but also at how deep it can fall. Large losses need disproportionately large gains to recover.',
    quiz: [
      QuizQuestion(
        'Dein Depot fällt um 50 %. Wie viel Gewinn brauchst du, um wieder auf den alten Stand zu kommen?',
        'Your portfolio falls 50 %. How much gain do you need to get back to where you were?',
        [('50 %', '50 %'), ('75 %', '75 %'), ('100 %', '100 %')],
        2,
        'Aus 10.000 € werden 5.000 €. Um wieder 10.000 € zu haben, muss sich der Rest verdoppeln, also +100 %.',
        '10,000 becomes 5,000. To get back to 10,000 the rest has to double, so +100 %.',
      ),
      QuizQuestion(
        'Was misst die Volatilität?',
        'What does volatility measure?',
        [
          ('Wie stark ein Kurs schwankt', 'How much a price swings'),
          ('Wie hoch die Rendite im letzten Jahr war', 'How high last year\'s return was'),
          ('Wie viele Aktien in einem ETF stecken', 'How many stocks are in an ETF'),
        ],
        0,
        'Volatilität ist ein Maß für Schwankung, nicht für Rendite.',
        'Volatility measures swings, not return.',
      ),
      QuizQuestion(
        'Was haben Kahneman und Tversky über Verluste herausgefunden?',
        'What did Kahneman and Tversky find out about losses?',
        [
          ('Verluste und Gewinne fühlen sich gleich an', 'Losses and gains feel the same'),
          ('Verluste wiegen etwa doppelt so schwer wie Gewinne', 'Losses weigh about twice as much as gains'),
          ('Verluste werden schnell vergessen', 'Losses are quickly forgotten'),
        ],
        1,
        'Das nennt man Verlustaversion. Sie verleitet dazu, im Crash panisch zu verkaufen.',
        'That is called loss aversion. It tempts people to panic-sell in a crash.',
      ),
    ],
  ),
  Lesson(
    id: 'costs',
    titleDe: 'Kosten: der stille Renditekiller',
    titleEn: 'Costs: the silent return killer',
    minutes: 5,
    introDe:
        'Kosten wirken unscheinbar: 1 % im Jahr klingt nach wenig. Über Jahrzehnte frisst dieses eine Prozent aber einen großen Teil des Vermögens auf, weil es jedes Jahr auch vom Zinseszins abgezogen wird.',
    introEn:
        'Costs look harmless: 1 % a year sounds like little. Over decades, though, that one percent eats a large part of your wealth, because it is also taken from your compounding every year.',
    sections: [
      LessonSection(
        'Ein Rechenbeispiel',
        'A worked example',
        '10.000 € wachsen 30 Jahre lang. Mit 6 % pro Jahr werden daraus rund 57.400 €. Kostet das Produkt 1 % mehr und bleiben nur 5 %, sind es rund 43.200 €. Ein Prozentpunkt Kosten kostet am Ende also fast ein Viertel des Vermögens.',
        '10,000 grows for 30 years. At 6 % a year it becomes about 57,400. If the product costs 1 % more and only 5 % remains, it is about 43,200. One percentage point of cost takes almost a quarter of the final wealth.',
      ),
      LessonSection(
        'Wo Kosten stecken',
        'Where costs hide',
        'Die TER (laufende Fondskosten) ist nur der sichtbare Teil. Dazu kommen Ordergebühren, der Spread zwischen Kauf- und Verkaufskurs und bei aktiven Fonds oft Ausgabeaufschläge. Wer viel handelt, zahlt diese Kosten immer wieder. Deshalb kosten Orders auch in Inventare etwas.',
        'The TER (ongoing fund charge) is only the visible part. On top come order fees, the spread between buy and sell price and, with active funds, often entry charges. Frequent traders pay these costs again and again. That is why orders cost something in Inventare too.',
      ),
      LessonSection(
        'Kosten sagen die Zukunft besser voraus als Sterne',
        'Costs predict the future better than star ratings',
        'Vergangene Rendite sagt wenig über die Zukunft. Die Kosten eines Fonds kennst du dagegen im Voraus, und sie wirken jedes Jahr sicher. Untersuchungen zeigen: Günstige Fonds haben deutlich bessere Chancen, langfristig zu überleben und vorne zu liegen.',
        'Past returns say little about the future. A fund\'s costs, however, are known in advance and hit you every single year. Research shows that cheap funds have a much better chance of surviving and coming out ahead in the long run.',
      ),
    ],
    studies: [
      LessonStudy(
        'Russel Kinnel, Morningstar: The Predictive Power of Fees (2010, aktualisiert 2016)',
        'In allen untersuchten Fondskategorien hatte das günstigste Fünftel der Fonds bessere Erfolgsquoten als das teuerste. Die Kosten waren der verlässlichste Vorhersagewert.',
        'In every fund category studied, the cheapest fifth of funds had better success rates than the most expensive fifth. Fees were the most dependable predictor.',
      ),
      LessonStudy(
        'Vanguard Research: The case for low-cost index-fund investing (regelmäßig aktualisiert)',
        'Niedrige Kosten erhöhen die Wahrscheinlichkeit, den Vergleichsindex zu schlagen oder ihm nahe zu kommen. Kosten sind einer der wenigen Faktoren, die Anleger selbst steuern können.',
        'Low costs raise the likelihood of beating or closely tracking the benchmark. Costs are one of the few factors investors can control themselves.',
      ),
    ],
    takeawayDe: 'Rendite ist unsicher, Kosten sind sicher. Achte auf TER, Ordergebühren und Spreads, und handle nicht öfter als nötig.',
    takeawayEn: 'Returns are uncertain, costs are certain. Watch TER, order fees and spreads, and do not trade more than necessary.',
    quiz: [
      QuizQuestion(
        '1 % mehr Kosten pro Jahr über 30 Jahre. Wie viel weniger Vermögen bleibt ungefähr?',
        '1 % higher annual costs over 30 years. Roughly how much less wealth is left?',
        [('Etwa 1 %', 'About 1 %'), ('Etwa 10 %', 'About 10 %'), ('Fast ein Viertel', 'Almost a quarter')],
        2,
        '57.400 € gegen 43.200 € im Beispiel, also rund 25 % weniger. Der Zinseszins verstärkt die Kosten.',
        '57,400 versus 43,200 in the example, about 25 % less. Compounding magnifies costs.',
      ),
      QuizQuestion(
        'Was war laut Morningstar der verlässlichste Hinweis auf künftigen Fonds-Erfolg?',
        'According to Morningstar, what was the most dependable predictor of future fund success?',
        [
          ('Die Rendite der letzten 3 Jahre', 'The last 3 years\' return'),
          ('Niedrige Kosten', 'Low fees'),
          ('Ein bekannter Fondsmanager', 'A famous fund manager'),
        ],
        1,
        'Die Kosten kennt man im Voraus, und sie wirken jedes Jahr.',
        'Fees are known in advance and apply every year.',
      ),
      QuizQuestion(
        'Welche Kosten sieht man oft nicht auf den ersten Blick?',
        'Which cost is often not visible at first glance?',
        [('Den Spread', 'The spread'), ('Den Kaufpreis', 'The purchase price'), ('Die Dividende', 'The dividend')],
        0,
        'Der Spread ist der Unterschied zwischen Kauf- und Verkaufskurs und fällt bei jeder Order an.',
        'The spread is the gap between buy and sell price and applies to every order.',
      ),
    ],
  ),
  Lesson(
    id: 'rebal',
    titleDe: 'Rebalancing: Wann und wie oft?',
    titleEn: 'Rebalancing: when and how often?',
    minutes: 5,
    introDe:
        'Du legst eine Aufteilung fest, zum Beispiel 70 % Aktien und 30 % Anleihen. Mit der Zeit verschiebt der Markt diese Gewichte. Rebalancing heißt, sie wieder auf das Ziel zurückzusetzen.',
    introEn:
        'You set an allocation, for example 70 % stocks and 30 % bonds. Over time the market shifts these weights. Rebalancing means resetting them to the target.',
    sections: [
      LessonSection(
        'Warum die Aufteilung so wichtig ist',
        'Why allocation matters so much',
        'Wie stark ein Depot schwankt, hängt vor allem davon ab, wie es auf Anlageklassen verteilt ist, und weniger davon, welche einzelnen Aktien drin sind. Die Aufteilung ist also die wichtigste Entscheidung, und Rebalancing sorgt dafür, dass sie bestehen bleibt.',
        'How much a portfolio swings depends mostly on how it is spread across asset classes, and less on which individual stocks it holds. Allocation is therefore the most important decision, and rebalancing keeps it in place.',
      ),
      LessonSection(
        'Was ohne Rebalancing passiert',
        'What happens without rebalancing',
        'Aktien wachsen langfristig meist schneller als Anleihen. Wer nie umschichtet, hat nach Jahren unbemerkt einen viel höheren Aktienanteil, und damit auch viel mehr Risiko als geplant. Im nächsten Crash trifft es dann härter.',
        'Stocks usually grow faster than bonds in the long run. If you never rebalance, after years you will unknowingly hold a much larger share of stocks, and therefore far more risk than planned. The next crash hits harder.',
      ),
      LessonSection(
        'Wie oft?',
        'How often?',
        'Es gibt keinen perfekten Rhythmus. Bewährt hat sich, einmal im Jahr nachzuschauen oder erst umzuschichten, wenn ein Gewicht um etwa 5 Prozentpunkte vom Ziel abweicht. Häufiger kostet nur mehr Gebühren und bringt kaum Vorteile. Tipp: Neues Geld zuerst in den untergewichteten Teil stecken, dann muss man oft gar nichts verkaufen.',
        'There is no perfect rhythm. A good approach is to check once a year, or to rebalance only when a weight drifts about 5 percentage points from target. More often mainly adds fees and brings little benefit. Tip: put new money into the underweight part first, then you often do not need to sell anything.',
      ),
    ],
    studies: [
      LessonStudy(
        'Gary Brinson, Randolph Hood, Gilbert Beebower: Determinants of Portfolio Performance (Financial Analysts Journal, 1986)',
        'Bei großen Pensionsfonds erklärte die Aufteilung auf Anlageklassen über 90 % der Schwankungen der Quartalsrenditen. Vanguard kam später mit eigenen Daten auf ähnliche Werte.',
        'For large pension funds, asset allocation explained over 90 % of the variation in quarterly returns. Vanguard later found similar figures with its own data.',
      ),
      LessonStudy(
        'Vanguard Research (Jaconetti, Kinniry, Zilbering): Best practices for portfolio rebalancing (2010)',
        'Ziel des Rebalancings ist Risikokontrolle, nicht höhere Rendite. Jährliche oder halbjährliche Prüfung mit Schwellen von rund 5 % ist für die meisten Anleger ein vernünftiger Kompromiss aus Risiko und Kosten.',
        'The goal of rebalancing is risk control, not higher returns. Annual or semi-annual checks with thresholds of about 5 % are a sensible trade-off between risk and cost for most investors.',
      ),
    ],
    takeawayDe: 'Rebalancing hält dein Risiko dort, wo du es haben willst. Einmal im Jahr oder bei größeren Abweichungen reicht.',
    takeawayEn: 'Rebalancing keeps your risk where you want it. Once a year or on larger drifts is enough.',
    quiz: [
      QuizQuestion(
        'Was ist das Hauptziel von Rebalancing?',
        'What is the main goal of rebalancing?',
        [
          ('Möglichst viel Rendite herausholen', 'Squeeze out as much return as possible'),
          ('Das Risiko auf dem geplanten Niveau halten', 'Keep risk at the planned level'),
          ('Steuern sparen', 'Save taxes'),
        ],
        1,
        'Laut Vanguard geht es um Risikokontrolle, nicht um Zusatzrendite.',
        'According to Vanguard it is about risk control, not extra return.',
      ),
      QuizQuestion(
        'Was erklärt laut Brinson und Kollegen den Großteil der Depot-Schwankungen?',
        'According to Brinson and colleagues, what explains most of a portfolio\'s swings?',
        [
          ('Die Auswahl einzelner Aktien', 'Picking individual stocks'),
          ('Der richtige Kaufzeitpunkt', 'Timing purchases'),
          ('Die Aufteilung auf Anlageklassen', 'The split across asset classes'),
        ],
        2,
        'Über 90 % der Schwankungen gingen auf die Aufteilung zurück.',
        'Over 90 % of the variation came from the allocation.',
      ),
      QuizQuestion(
        'Wie oft ist Rebalancing für die meisten Anleger sinnvoll?',
        'How often does rebalancing make sense for most investors?',
        [('Jeden Tag', 'Every day'), ('Etwa einmal im Jahr oder bei größeren Abweichungen', 'About once a year or on larger drifts'), ('Nie', 'Never')],
        1,
        'Häufiger kostet vor allem Gebühren, nie lässt das Risiko unbemerkt steigen.',
        'More often mostly costs fees, never lets risk creep up unnoticed.',
      ),
    ],
  ),
  Lesson(
    id: 'divers',
    titleDe: 'Streuung: Warum wenige Aktien den Markt tragen',
    titleEn: 'Diversification: why a few stocks carry the market',
    minutes: 7,
    introDe:
        'Die meisten Aktien bringen über die Jahre wenig: Manche machen etwas Plus, viele etwas Minus, das hebt sich grob auf. Die große Marktrendite kommt von sehr wenigen Superstars. Das haben mehrere große Studien gezeigt, unter anderem von Vanguard. Daraus folgt, warum breite Streuung so wichtig ist.',
    introEn:
        'Most stocks deliver little over the years: some gain a bit, many lose a bit, and it roughly cancels out. The big market return comes from very few superstars. Several large studies show this, including one by Vanguard. It explains why broad diversification matters so much.',
    sections: [
      LessonSection(
        'Wenige Gewinner, viele Nieten',
        'A few winners, many duds',
        'Der Ökonom Hendrik Bessembinder hat alle US-Aktien seit 1926 untersucht. Mehr als die Hälfte brachte über ihre Lebenszeit weniger als kurzfristige Staatsanleihen. Der gesamte Mehrertrag des Aktienmarkts kam von nur rund 4 % der Firmen. Weltweit sieht es noch extremer aus: Bei über 64.000 Aktien aus aller Welt (1990 bis 2020) erzeugten nur 2,4 % der Firmen das gesamte zusätzliche Vermögen.',
        'Economist Hendrik Bessembinder studied all US stocks since 1926. More than half earned less over their lifetime than short-term Treasury bills. The stock market\'s entire excess gain came from only about 4 % of companies. Globally it is even more extreme: across more than 64,000 stocks worldwide (1990 to 2020), only 2.4 % of firms created all of the net wealth.',
      ),
      LessonSection(
        'Was Vanguard gefunden hat',
        'What Vanguard found',
        'Vanguard hat 2026 rund 12.500 US-Aktien von 1990 bis 2025 ausgewertet. Drei von vier Aktien schnitten schlechter ab als der Gesamtmarkt. Die typische Aktie (der Median) lag über den ganzen Zeitraum sogar bei minus 6,6 %, während der Durchschnitt bei plus 575 % lag. Diesen riesigen Unterschied machen die wenigen Ausreißer nach oben. Allein 10 Aktien wie Apple, Microsoft und Alphabet lieferten fast ein Drittel des gesamten Wertzuwachses.',
        'In 2026 Vanguard analysed about 12,500 US stocks from 1990 to 2025. Three out of four stocks did worse than the overall market. The typical stock (the median) even ended at minus 6.6 % over the whole period, while the average was plus 575 %. The few big outliers create this huge gap. Just 10 stocks such as Apple, Microsoft and Alphabet delivered almost a third of all value created.',
      ),
      LessonSection(
        'Die Wahrscheinlichkeit, den Gewinner zu verpassen',
        'The odds of missing the winners',
        'Daraus folgt eine einfache Rechnung. Angenommen, rund 4 % aller Aktien sind spätere Superstars. Dann ist jede einzelne Aktie, die du kaufst, zu 96 % keiner. Mit 1 zufälligen Aktie verpasst du die Superstars also zu 96 %, mit 10 Aktien immer noch zu rund 66 %, mit 25 zu rund 36 % und mit 50 zu rund 13 %. Jede Aktie, die du weglässt, könnte genau der Gewinner sein, und die Wahrscheinlichkeit, ihn zu verpassen, ist viel größer als die, ihn zu erwischen. Ein Welt-ETF hält dagegen alle und hat die Gewinner damit sicher dabei. (Vereinfachte Rechnung zur Veranschaulichung.)',
        'This leads to a simple calculation. Suppose about 4 % of all stocks become superstars. Then every single stock you buy is 96 % likely not to be one. With 1 random stock you miss the superstars 96 % of the time, with 10 stocks still about 66 %, with 25 about 36 % and with 50 about 13 %. Every stock you leave out could be exactly the winner, and the chance of missing it is far bigger than the chance of catching it. A world ETF holds them all, so the winners are always included. (Simplified calculation for illustration.)',
      ),
      LessonSection(
        'Gewinner verpassen tut mehr weh als Verlierer meiden hilft',
        'Missing winners hurts more than avoiding losers helps',
        'Vanguard hat auch durchgerechnet, was passiert, wenn man die besten oder die schlechtesten Aktien weglässt. Ergebnis: Die besten zu verpassen kostet viel mehr Rendite, als man durch das Vermeiden der schlechtesten gewinnt. Denn eine Aktie kann höchstens 100 % verlieren, aber um ein Vielfaches steigen.',
        'Vanguard also calculated what happens if you leave out the best or the worst stocks. Result: missing the best costs far more return than you gain by avoiding the worst. A stock can lose at most 100 %, but it can rise many times over.',
      ),
      LessonSection(
        'Was Streuung kann und was nicht',
        'What diversification can and cannot do',
        'Streuung beseitigt das Einzelrisiko: Geht eine Firma pleite, ist das in einem Welt-ETF mit tausenden Werten kaum zu spüren. Das Marktrisiko bleibt: Fällt die ganze Börse, fällt auch ein breiter ETF. Dagegen helfen andere Anlageklassen wie Anleihen. Und Achtung, Heimat-Falle: Deutschland macht nur rund 2 % des weltweiten Aktienmarkts aus. Ein Depot nur mit deutschen Aktien setzt auf einen sehr kleinen Ausschnitt der Welt.',
        'Diversification removes single-company risk: if one firm goes bust, you barely notice it in a world ETF with thousands of holdings. Market risk remains: when the whole market falls, a broad ETF falls too. Other asset classes such as bonds help with that. And beware the home bias trap: Germany makes up only about 2 % of the global stock market. A portfolio of only German stocks bets on a very small slice of the world.',
      ),
    ],
    studies: [
      LessonStudy(
        'Hendrik Bessembinder: Do Stocks Outperform Treasury Bills? (Journal of Financial Economics, 2018)',
        'Von 1926 bis 2016 lieferten rund 4 % der US-Aktien den gesamten Mehrertrag des Markts gegenüber Geldmarkt-Anlagen. Über die Hälfte schnitt schlechter ab als kurzfristige Staatsanleihen.',
        'From 1926 to 2016 about 4 % of US stocks delivered the market\'s entire gain over money-market investments. More than half did worse than short-term Treasury bills.',
      ),
      LessonStudy(
        'Bessembinder, Chen, Choi, Wei: Long-Term Shareholder Returns: Evidence from 64,000 Global Stocks (Financial Analysts Journal, 2023)',
        '1990 bis 2020: 55 % der US-Aktien und 57 % der Aktien außerhalb der USA brachten weniger als US-Geldmarktzinsen. Die besten 2,4 % der Firmen schufen das gesamte Netto-Vermögen von 75,7 Billionen Dollar.',
        '1990 to 2020: 55 % of US stocks and 57 % of non-US stocks earned less than US Treasury bills. The top 2.4 % of firms created all of the 75.7 trillion dollars of net wealth.',
      ),
      LessonStudy(
        'Vanguard Research (Plagge, Lewis): The power of diversification. Why skewness in stock returns makes it so difficult to beat the market (Oktober 2026)',
        'Rund 12.500 US-Aktien (1990 bis 2025): 75 % lagen hinter dem Gesamtmarkt, die mittlere Aktie bei −6,6 %, der Durchschnitt bei +575 %. 10 Aktien lieferten 31 % des Wertzuwachses. Eine einzelne zufällige Aktie lag im Median rund 13 Prozentpunkte pro Jahr hinter dem Markt.',
        'About 12,500 US stocks (1990 to 2025): 75 % trailed the overall market, the median stock returned −6.6 %, the average +575 %. 10 stocks delivered 31 % of the value created. A single random stock trailed the market by a median of about 13 percentage points a year.',
      ),
      LessonStudy(
        'J. B. Heaton, Nick Polson, Jan Hendrik Witte: Why Indexing Works (Applied Stochastic Models in Business and Industry, 2017)',
        'Weil wenige Aktien den Index tragen, liegt eine zufällig ausgewählte Teilmenge von Aktien mit hoher Wahrscheinlichkeit hinter dem Index. Das macht aktives Auswählen schwerer als gedacht.',
        'Because a few stocks carry the index, a randomly chosen subset of stocks is likely to trail the index. That makes active stock picking harder than commonly thought.',
      ),
    ],
    takeawayDe:
        'Die Marktrendite steckt in wenigen Superstars, die man vorher nicht kennt. Wer nur wenige Aktien hält, verpasst sie wahrscheinlich. Wer breit streut, hat sie sicher dabei.',
    takeawayEn:
        'The market return sits in a few superstars nobody can identify in advance. Holding only a few stocks, you will likely miss them. Diversifying broadly, you are sure to own them.',
    quiz: [
      QuizQuestion(
        'Woher kommt laut Bessembinder und Vanguard der Großteil der Marktrendite?',
        'According to Bessembinder and Vanguard, where does most of the market return come from?',
        [
          ('Fast alle Aktien tragen gleich viel bei', 'Almost all stocks contribute equally'),
          ('Von sehr wenigen Superstar-Aktien', 'From very few superstar stocks'),
          ('Von den kleinsten Firmen', 'From the smallest companies'),
        ],
        1,
        'In den USA trugen rund 4 % der Firmen den gesamten Mehrertrag, weltweit sogar nur 2,4 %.',
        'In the US about 4 % of firms carried the entire excess gain, globally only 2.4 %.',
      ),
      QuizQuestion(
        'Rund 4 % der Aktien werden Superstars. Du kaufst 10 zufällige Aktien. Wie wahrscheinlich ist es, dass keiner dabei ist?',
        'About 4 % of stocks become superstars. You buy 10 random stocks. How likely is it that none of them is one?',
        [('Rund 4 %', 'About 4 %'), ('Rund 66 %', 'About 66 %'), ('Rund 10 %', 'About 10 %')],
        1,
        '0,96 hoch 10 sind rund 66 %. Mit 10 Aktien verpasst du die Superstars also in zwei von drei Fällen.',
        '0.96 to the power of 10 is about 66 %. With 10 stocks you miss the superstars two times out of three.',
      ),
      QuizQuestion(
        'Wie schnitt laut Vanguard die typische (mittlere) US-Aktie von 1990 bis 2025 ab?',
        'According to Vanguard, how did the typical (median) US stock do from 1990 to 2025?',
        [
          ('Etwa wie der Markt', 'About like the market'),
          ('Deutlich besser als der Markt', 'Much better than the market'),
          ('Mit rund −6,6 % insgesamt, weit hinter dem Markt', 'About −6.6 % in total, far behind the market'),
        ],
        2,
        'Der Durchschnitt von +575 % kommt nur durch wenige riesige Ausreißer zustande.',
        'The +575 % average only comes from a few huge outliers.',
      ),
      QuizQuestion(
        'Welches Risiko kann Streuung über viele Aktien nicht beseitigen?',
        'Which risk can spreading across many stocks not remove?',
        [
          ('Das Risiko einer Firmenpleite', 'The risk of one company going bust'),
          ('Das Risiko, dass die ganze Börse fällt', 'The risk that the whole market falls'),
          ('Das Risiko, die Superstars zu verpassen', 'The risk of missing the superstars'),
        ],
        1,
        'Das Marktrisiko bleibt. Dagegen helfen andere Anlageklassen wie Anleihen.',
        'Market risk remains. Other asset classes such as bonds help with that.',
      ),
    ],
  ),
  Lesson(
    id: 'behave',
    titleDe: 'Der größte Gegner bist du selbst',
    titleEn: 'Your biggest opponent is yourself',
    minutes: 6,
    introDe:
        'Selbst mit einem guten Fonds verdienen viele Anleger weniger als der Fonds selbst. Der Grund sind keine Gebühren, sondern das eigene Verhalten: zu viel handeln, zu spät einsteigen, zu früh aussteigen.',
    introEn:
        'Even with a good fund, many investors earn less than the fund itself. The reason is not fees but their own behaviour: trading too much, buying too late, selling too early.',
    sections: [
      LessonSection(
        'Wer viel handelt, verliert',
        'Those who trade a lot lose',
        'Die Forscher Brad Barber und Terrance Odean haben die Depots von über 60.000 Haushalten ausgewertet. Die aktivsten Händler erzielten rund 11 % pro Jahr, der Markt im selben Zeitraum fast 18 %. Häufiges Kaufen und Verkaufen kostet Gebühren und führt oft zu schlechten Entscheidungen.',
        'Researchers Brad Barber and Terrance Odean analysed the accounts of more than 60,000 households. The most active traders earned about 11 % a year, while the market made almost 18 % in the same period. Frequent buying and selling costs fees and often leads to poor decisions.',
      ),
      LessonSection(
        'Die Verhaltenslücke',
        'The behaviour gap',
        'Morningstar vergleicht jedes Jahr die Rendite von Fonds mit der Rendite, die ihre Anleger tatsächlich bekommen. Weil viele nach guten Phasen kaufen und nach schlechten verkaufen, liegt die Anlegerrendite im Schnitt rund einen Prozentpunkt pro Jahr unter der Fondsrendite.',
        'Every year Morningstar compares fund returns with the returns their investors actually get. Because many buy after good periods and sell after bad ones, investor returns lag fund returns by about one percentage point a year on average.',
      ),
      LessonSection(
        'Time in the market statt Timing',
        'Time in the market beats timing',
        'Die besten Börsentage kommen oft direkt nach den schlimmsten. Wer in Panik aussteigt, verpasst sie leicht. Laut J.P. Morgan hätte jemand, der in 20 Jahren nur die 10 besten Tage im S&P 500 verpasst hat, am Ende ungefähr nur die Hälfte des Vermögens gehabt.',
        'The best market days often come right after the worst. If you get out in a panic, you can easily miss them. According to J.P. Morgan, someone who missed just the 10 best days of the S&P 500 over 20 years would have ended up with only about half the wealth.',
      ),
    ],
    studies: [
      LessonStudy(
        'Brad Barber und Terrance Odean: Trading Is Hazardous to Your Wealth (Journal of Finance, 2000)',
        'Daten von 66.465 Haushalten (1991 bis 1996): Das aktivste Fünftel erzielte 11,4 % pro Jahr, der Markt 17,9 %.',
        'Data from 66,465 households (1991 to 1996): the most active fifth earned 11.4 % a year, the market 17.9 %.',
      ),
      LessonStudy(
        'Morningstar: Mind the Gap (jährlich)',
        'Anleger erzielen im Schnitt rund einen Prozentpunkt pro Jahr weniger als die Fonds, in die sie investieren, weil sie zum falschen Zeitpunkt ein- und aussteigen.',
        'Investors earn about one percentage point a year less on average than the funds they own, because they get in and out at the wrong times.',
      ),
      LessonStudy(
        'J.P. Morgan Asset Management: Guide to Retirement (jährlich)',
        'Wer die 10 besten Tage eines 20-Jahres-Zeitraums verpasste, hatte etwa halb so viel Endvermögen. Viele der besten Tage lagen kurz nach den schlechtesten.',
        'Missing the 10 best days of a 20-year period roughly halved the final wealth. Many of the best days came shortly after the worst.',
      ),
    ],
    takeawayDe: 'Ein guter Plan, den du durchhältst, schlägt hektisches Handeln. Weniger tun ist an der Börse oft mehr.',
    takeawayEn: 'A good plan you stick to beats hectic trading. In markets, doing less is often more.',
    quiz: [
      QuizQuestion(
        'Wie schnitten die aktivsten Händler bei Barber und Odean ab?',
        'How did the most active traders do in Barber and Odean\'s study?',
        [
          ('Deutlich besser als der Markt', 'Much better than the market'),
          ('Genau wie der Markt', 'Exactly like the market'),
          ('Deutlich schlechter als der Markt', 'Much worse than the market'),
        ],
        2,
        'Rund 11 % gegen fast 18 % pro Jahr. Viel Handeln kostet.',
        'About 11 % versus almost 18 % a year. Trading a lot costs.',
      ),
      QuizQuestion(
        'Warum verdienen Anleger oft weniger als ihr eigener Fonds?',
        'Why do investors often earn less than their own fund?',
        [
          ('Weil sie nach Gewinnen kaufen und nach Verlusten verkaufen', 'Because they buy after gains and sell after losses'),
          ('Weil der Fonds ihnen weniger auszahlt', 'Because the fund pays them less'),
          ('Weil Fonds Gewinne verstecken', 'Because funds hide profits'),
        ],
        0,
        'Das ist die Verhaltenslücke, die Morningstar jedes Jahr misst.',
        'That is the behaviour gap Morningstar measures every year.',
      ),
      QuizQuestion(
        'Was passiert laut J.P. Morgan, wenn man die 10 besten Tage in 20 Jahren verpasst?',
        'According to J.P. Morgan, what happens if you miss the 10 best days in 20 years?',
        [
          ('Fast nichts, 10 Tage sind unwichtig', 'Almost nothing, 10 days do not matter'),
          ('Man hat am Ende etwa halb so viel Vermögen', 'You end up with about half the wealth'),
          ('Man hat mehr, weil man Verluste vermeidet', 'You have more because you avoid losses'),
        ],
        1,
        'Und weil die besten Tage oft direkt nach den schlechtesten kommen, ist Aussteigen im Crash besonders teuer.',
        'And because the best days often follow the worst, selling in a crash is especially costly.',
      ),
    ],
  ),
  Lesson(
    id: 'time',
    titleDe: 'Zinseszins: Warum Zeit dein stärkster Hebel ist',
    titleEn: 'Compounding: why time is your strongest lever',
    minutes: 5,
    introDe:
        'Beim Zinseszins werfen Erträge selbst wieder Erträge ab. Am Anfang wirkt das unscheinbar, nach Jahrzehnten wird es zum wichtigsten Teil des Vermögens.',
    introEn: 'With compounding, returns earn returns of their own. At first it looks modest, but after decades it becomes the largest part of your wealth.',
    sections: [
      LessonSection(
        'Die 72er-Regel',
        'The rule of 72',
        'Teile 72 durch die Rendite pro Jahr, dann weißt du ungefähr, nach wie vielen Jahren sich dein Geld verdoppelt. Bei 6 % sind das 12 Jahre, bei 8 % 9 Jahre. 10.000 € werden mit 7 % pro Jahr nach 10 Jahren zu rund 19.700 €, nach 20 Jahren zu 38.700 € und nach 30 Jahren zu 76.100 €.',
        'Divide 72 by the annual return and you know roughly how many years it takes to double your money. At 6 % that is 12 years, at 8 % 9 years. With 7 % a year, 10,000 grows to about 19,700 after 10 years, 38,700 after 20 and 76,100 after 30.',
      ),
      LessonSection(
        'Früh anfangen lohnt sich',
        'Starting early pays off',
        'Zwei Personen sparen 200 € im Monat bis 67, angenommen mit 6 % pro Jahr (nur zur Veranschaulichung). Wer mit 20 beginnt, zahlt 112.800 € ein und hat am Ende rund 626.000 €. Wer mit 30 beginnt, zahlt 88.800 € ein und hat rund 326.000 €. Zehn Jahre früher bringen also fast das Doppelte.',
        'Two people save 200 a month until 67, assuming 6 % a year (for illustration only). Starting at 20, you pay in 112,800 and end up with about 626,000. Starting at 30, you pay in 88,800 and end up with about 326,000. Ten years earlier nearly doubles the result.',
      ),
      LessonSection(
        'Inflation nicht vergessen',
        'Do not forget inflation',
        'Was zählt, ist die reale Rendite, also nach Abzug der Inflation. Bei 2 % Inflation halbiert sich die Kaufkraft von Bargeld in rund 35 Jahren. Geld auf dem Konto ist deshalb langfristig nicht so sicher, wie es aussieht.',
        'What counts is the real return, after inflation. At 2 % inflation, the purchasing power of cash halves in about 35 years. Money sitting in an account is therefore less safe in the long run than it looks.',
      ),
    ],
    studies: [
      LessonStudy(
        'Elroy Dimson, Paul Marsh, Mike Staunton: Global Investment Returns Yearbook (UBS, jährlich)',
        'Seit 1900 brachten weltweit gestreute Aktien im Schnitt rund 5 % pro Jahr über der Inflation, deutlich mehr als Anleihen und Geldmarkt. Dazwischen lagen aber auch Jahrzehnte mit großen Rückschlägen.',
        'Since 1900 globally diversified stocks returned about 5 % a year above inflation on average, well ahead of bonds and cash. In between, however, there were decades with big setbacks.',
      ),
    ],
    takeawayDe:
        'Je früher du anfängst und je länger du dabeibleibst, desto mehr arbeitet der Zinseszins für dich. Zeit ist wertvoller als der perfekte Einstieg.',
    takeawayEn: 'The earlier you start and the longer you stay invested, the more compounding works for you. Time is worth more than the perfect entry point.',
    quiz: [
      QuizQuestion(
        'Nach etwa wie vielen Jahren verdoppelt sich Geld bei 6 % pro Jahr?',
        'At 6 % a year, after roughly how many years does money double?',
        [('6 Jahre', '6 years'), ('12 Jahre', '12 years'), ('20 Jahre', '20 years')],
        1,
        '72 geteilt durch 6 ergibt 12.',
        '72 divided by 6 is 12.',
      ),
      QuizQuestion(
        'Warum bringt ein früherer Start so viel mehr?',
        'Why does starting earlier bring so much more?',
        [
          ('Weil man dann mehr Gebühren spart', 'Because you save more fees'),
          ('Weil Erträge länger Zeit haben, selbst Erträge abzuwerfen', 'Because returns have longer to earn returns of their own'),
          ('Weil junge Leute höhere Zinsen bekommen', 'Because young people get higher interest'),
        ],
        1,
        'Das ist der Zinseszins. Die letzten Jahre bringen den größten Zuwachs.',
        'That is compounding. The final years bring the biggest growth.',
      ),
      QuizQuestion(
        'Was bedeutet reale Rendite?',
        'What does real return mean?',
        [
          ('Rendite nach Abzug der Inflation', 'Return after inflation'),
          ('Rendite ohne Gebühren', 'Return without fees'),
          ('Die Rendite in Euro statt Dollar', 'The return in euros instead of dollars'),
        ],
        0,
        'Nur die reale Rendite zeigt, wie viel mehr du dir am Ende wirklich leisten kannst.',
        'Only the real return shows how much more you can actually afford in the end.',
      ),
    ],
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
