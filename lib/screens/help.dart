import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'avatar.dart';
import 'backtest.dart';
import 'estate.dart';
import 'friends.dart';
import 'world_port.dart';
import 'league.dart';
import 'leagues_overview.dart';
import 'learn.dart';
import 'levels.dart';
import 'points_analysis.dart';
import 'profile.dart';
import 'season_history.dart';
import 'season_pass.dart';
import 'settings.dart';
import 'shell.dart';

/// Ein Eintrag der Hilfe: was es ist, wo man es findet, und wohin "Hinführen" springt.
class HelpTopic {
  final String id, titleDe, titleEn, whereDe, whereEn;
  final IconData icon;

  /// Suchbegriffe (klein, ohne Umlaute reicht nicht: werden beim Suchen normalisiert).
  final List<String> keywords;
  final HelpTarget target;
  const HelpTopic(this.id, this.icon, this.titleDe, this.titleEn, this.whereDe, this.whereEn, this.keywords, this.target);
}

/// Ziel eines Hilfe-Eintrags: ein Tab der App, optional mit Popup oder Seite darüber.
class HelpTarget {
  /// Tab in der unteren Leiste (0 Matches, 1 Liga, 2 Insel, 3 Testlabor, 4 Profil).
  final int tab;

  /// Seite, die auf dem Tab geöffnet wird.
  final WidgetBuilder? page;

  /// Popup oder Blatt, das auf dem Tab geöffnet wird.
  final Future<void> Function(BuildContext)? sheet;
  const HelpTarget(this.tab, {this.page, this.sheet});
}

Widget _learn(LearnSection s) => Builder(
  builder: (c) => Scaffold(
    appBar: AppBar(),
    body: LearnScreen(focus: s),
  ),
);

final helpTopics = <HelpTopic>[
  HelpTopic(
    'matches',
    Icons.sports_kabaddi,
    'Matches',
    'Matches',
    'Unten links im Tab „Matches“. Dort trittst du einem Match bei und siehst deine laufenden Duelle.',
    'Bottom left in the “Matches” tab. Join a match there and see your running duels.',
    ['match', 'duell', 'spielen', 'gegner', 'starten', 'beitreten', 'depot', 'kaufen', 'verkaufen', 'handeln', 'order', 'duel', 'play', 'trade', 'buy', 'sell'],
    const HelpTarget(0),
  ),
  HelpTopic(
    'how',
    Icons.help_outline,
    'So funktionieren Matches',
    'How matches work',
    'Im Tab „Liga“ auf „So funktionieren Matches“ tippen. Erklärt Punkte, Sieg, Niederlage und Welt-ETF.',
    'In the “League” tab, tap “How matches work”. Explains points, wins, losses and the world ETF.',
    ['regeln', 'punkte', 'lp', 'liga punkte', 'sieg', 'niederlage', 'unentschieden', 'welt etf', 'wertung', 'rules', 'points', 'win', 'loss', 'scoring'],
    HelpTarget(
      1,
      sheet: (c) => showDialog<void>(context: c, builder: (_) => const HowMatchesDialog()),
    ),
  ),
  HelpTopic(
    'league',
    Icons.emoji_events,
    'Liga und Rangliste',
    'League and leaderboard',
    'Tab „Liga“: deine 20er-Gruppe, dein Platz und wer auf- oder absteigt.',
    '“League” tab: your group of 20, your place and who gets promoted or relegated.',
    ['liga', 'rangliste', 'gruppe', 'platz', 'aufstieg', 'abstieg', 'saison', 'tabelle', 'league', 'leaderboard', 'ranking', 'promotion', 'season'],
    const HelpTarget(1),
  ),
  HelpTopic(
    'league_rewards',
    Icons.workspace_premium,
    'Liga-Belohnungen',
    'League rewards',
    'Tab „Liga“, dann auf deine Liga tippen. „Alle Ligen“ zeigt, was jede Liga freischaltet und welche Belohnungen es gibt.',
    '“League” tab, then tap your league. “All leagues” shows what each league unlocks and its rewards.',
    [
      'liga belohnung',
      'belohnungen',
      'alle ligen',
      'bronze',
      'silber',
      'gold',
      'platin',
      'diamant',
      'episch',
      'legendaer',
      'anlageklassen',
      'league reward',
      'rewards',
      'all leagues',
    ],
    HelpTarget(1, sheet: (c) => showLeaguesSheet(c)),
  ),
  HelpTopic(
    'season_history',
    Icons.history,
    'Vergangene Saisons',
    'Past seasons',
    'Tab „Matches“, unter deinen Duellen die Karte mit den beendeten Matches und Saisons.',
    '“Matches” tab, below your duels the card with finished matches and seasons.',
    ['historie', 'vergangene', 'alte saison', 'verlauf', 'history', 'past'],
    HelpTarget(0, page: (_) => const SeasonHistoryScreen()),
  ),
  HelpTopic(
    'season_pass',
    Icons.confirmation_number_outlined,
    'Saison-Pass',
    'Season pass',
    'Tab „Liga“, Karte „Saison-Pass“. Mit XP steigst du Stufen auf und bekommst Belohnungen wie den Winter-Rahmen.',
    '“League” tab, “Season pass” card. XP moves you up tiers for rewards like the winter frame.',
    ['saison pass', 'pass', 'stufe', 'winter', 'limitiert', 'season pass', 'tier', 'limited'],
    HelpTarget(1, page: (_) => const SeasonPassScreen()),
  ),
  HelpTopic(
    'island',
    Icons.cottage,
    'Insel und Gebäude',
    'Island and buildings',
    'Tab „Insel“. Unter der Insel stehen alle Gebäude mit Kosten und dem, was der nächste Ausbau bringt.',
    '“Island” tab. Below the island you find every building with its cost and what the next upgrade brings.',
    [
      'insel',
      'gebaeude',
      'ausbau',
      'bauen',
      'handelssaal',
      'tresorbank',
      'bankturm',
      'boerse',
      'akademie',
      'fondshaus',
      'parlament',
      'zentralbank',
      'hafen',
      'island',
      'building',
      'upgrade',
    ],
    const HelpTarget(2),
  ),
  HelpTopic(
    'world_port',
    Icons.anchor,
    'Welthafen',
    'World port',
    'Tab „Insel“, unter den Gebäuden oder weit herausgezoomt auf dem Festland. Tauscht Münzen gegen LP, offen ab Liga Legendär.',
    '“Island” tab, below the buildings or on the mainland when zoomed out. Trades coins for league points, opens in the Legendary league.',
    ['welthafen', 'hafen', 'tauschen', 'umtauschen', 'muenzen', 'lp', 'liga punkte', 'festland', 'harbor', 'trade', 'exchange', 'league points'],
    HelpTarget(2, sheet: (c) => showWorldPort(c)),
  ),
  HelpTopic(
    'bricks',
    Icons.view_in_ar,
    'Münzen und XP verdienen',
    'Earning coins and XP',
    'Tab „Insel“, auf das i neben dem Inselwert tippen. Zeigt, was ein Match an XP und Münzen bringt.',
    '“Island” tab, tap the i next to the island value. Shows how much XP and coins a match earns.',
    ['bausteine', 'muenzen', 'xp', 'verdienen', 'erfahrung', 'bricks', 'earn', 'experience'],
    HelpTarget(2, sheet: (c) => showEarnInfo(c)),
  ),
  HelpTopic(
    'lab',
    Icons.science,
    'Testlabor',
    'Test lab',
    'Tab „Testlabor“. Stell ein Depot zusammen und teste, wie es in der Vergangenheit gelaufen wäre.',
    '“Test lab” tab. Build a portfolio and test how it would have done in the past.',
    ['testlabor', 'backtest', 'depot bauen', 'simulation', 'vergangenheit', 'test lab', 'portfolio'],
    const HelpTarget(3),
  ),
  HelpTopic(
    'backtest',
    Icons.query_stats,
    'Backtest-Ergebnis',
    'Backtest result',
    'Im Testlabor auf „Backtest“ tippen. Zeigt Rendite, Schwankung und Drawdown.',
    'In the test lab tap “Backtest”. Shows return, volatility and drawdown.',
    ['ergebnis', 'rendite', 'drawdown', 'volatilitaet', 'result', 'return'],
    HelpTarget(3, page: (_) => const BacktestScreen()),
  ),
  HelpTopic(
    'profile',
    Icons.person,
    'Profil',
    'Profile',
    'Tab „Profil“ unten rechts: Name, Liga, Level, Freunde und Statistiken.',
    '“Profile” tab bottom right: name, league, level, friends and stats.',
    ['profil', 'name', 'statistik', 'profile', 'stats'],
    const HelpTarget(4),
  ),
  HelpTopic(
    'avatar',
    Icons.account_box,
    'Profilbild und Rahmen',
    'Avatar and frames',
    'Im Profil auf dein Profilbild tippen. Ein Tipp auf einen gesperrten Rahmen zeigt, wie du ihn bekommst.',
    'In your profile tap your avatar. Tapping a locked frame shows how to get it.',
    ['profilbild', 'rahmen', 'avatar', 'bild', 'portraet', 'gelehrter', 'frame', 'frames', 'picture', 'portrait', 'scholar'],
    HelpTarget(4, page: (_) => const AvatarScreen()),
  ),
  HelpTopic(
    'rank',
    Icons.military_tech,
    'Rang und Titel',
    'Rank and title',
    'Im Profil auf deinen Titel tippen. Zeigt erreichte Titel, XP bis zum nächsten Stern und was danach kommt.',
    'In your profile tap your title. Shows reached titles, XP to the next star and what comes next.',
    ['rang', 'titel', 'stern', 'sterne', 'level', 'aufsteigen', 'rank', 'title', 'star', 'stars'],
    HelpTarget(4, sheet: (c) => showRankSheet(c)),
  ),
  HelpTopic(
    'level_rewards',
    Icons.card_giftcard,
    'Level-Belohnungen',
    'Level rewards',
    'Im Profil die Karte „Nächste Belohnung“. Ein Tipp zeigt, was die nächsten Level bringen.',
    'In your profile, the “Next reward” card. Tap it to see what the next levels bring.',
    ['level belohnung', 'naechste belohnung', 'muenzen', 'bauplan', 'doppel xp', 'gratis order', 'level reward', 'next reward', 'coins', 'blueprint'],
    HelpTarget(4, sheet: (c) => showLevelsSheet(c)),
  ),
  HelpTopic(
    'achievements',
    Icons.emoji_events_outlined,
    'Erfolge',
    'Achievements',
    'Im Profil ganz unten die Karte „Erfolge“. Geschaffte Erfolge leuchten: antippen und XP abholen.',
    'At the bottom of your profile, the “Achievements” card. Completed ones glow: tap them to collect your XP.',
    ['erfolge', 'erfolg', 'abzeichen', 'buecherwurm', 'achievement', 'achievements', 'badge'],
    HelpTarget(4, sheet: (c) => showAchievementsSheet(c)),
  ),
  HelpTopic(
    'friends',
    Icons.group,
    'Freunde',
    'Friends',
    'Im Profil die Karte „Freunde“. Dort schickst du Anfragen und siehst Profile.',
    'In your profile, the “Friends” card. Send requests and view profiles there.',
    ['freunde', 'freund', 'anfrage', 'einladen', 'friends', 'friend', 'request', 'invite'],
    HelpTarget(4, page: (_) => const FriendsScreen()),
  ),
  HelpTopic(
    'points',
    Icons.insights,
    'Punkte-Analyse',
    'Points analysis',
    'Im Profil „Punkte-Analyse“. Zeigt, woher deine Liga-Punkte kommen.',
    'In your profile, “Points analysis”. Shows where your league points come from.',
    ['punkte analyse', 'analyse', 'auswertung', 'points analysis', 'analysis'],
    HelpTarget(4, page: (_) => const PointsAnalysisScreen()),
  ),
  HelpTopic(
    'lessons',
    Icons.menu_book,
    'Lektionen und Quiz',
    'Lessons and quiz',
    'Im Profil oben rechts auf den Doktorhut tippen. Jede Lektion endet mit einem Quiz. Alle Lektionen bringen den Rahmen „Gelehrter“.',
    'In your profile tap the graduation cap at the top right. Every lesson ends with a quiz. All lessons unlock the “Scholar” frame.',
    ['lektion', 'lektionen', 'lernen', 'quiz', 'studie', 'studien', 'wissen', 'lesson', 'lessons', 'learn', 'study'],
    HelpTarget(4, page: (_) => _learn(LearnSection.lessons)),
  ),
  HelpTopic(
    'glossary',
    Icons.translate,
    'Glossar',
    'Glossary',
    'Im Lernen-Bereich ganz unten. Erklärt Begriffe wie ETF, TER oder Drawdown.',
    'At the bottom of the Learn section. Explains terms like ETF, TER or drawdown.',
    ['glossar', 'lexikon', 'begriffe', 'begriff', 'etf', 'ter', 'spread', 'sharpe', 'zinseszins', 'glossary', 'terms'],
    HelpTarget(4, page: (_) => _learn(LearnSection.glossary)),
  ),
  HelpTopic(
    'risk',
    Icons.speed,
    'Risiko-Check',
    'Risk check',
    'Ganz oben im Lernen-Bereich. 4 Fragen zeigen, welches Risiko zu dir passt.',
    'At the top of the Learn section. 4 questions show which risk level suits you.',
    ['risiko', 'risikoprofil', 'risiko check', 'risk', 'risk profile'],
    HelpTarget(4, page: (_) => _learn(LearnSection.risk)),
  ),
  HelpTopic(
    'settings',
    Icons.settings,
    'Einstellungen',
    'Settings',
    'Im Profil oben rechts das Zahnrad: Musik, Farbwelt, hell oder dunkel, Sprache und Konto löschen.',
    'In your profile, the gear at the top right: music, colour theme, light or dark, language and account deletion.',
    [
      'einstellungen',
      'sprache',
      'englisch',
      'deutsch',
      'musik',
      'ton',
      'sound',
      'dunkel',
      'hell',
      'farbe',
      'konto',
      'loeschen',
      'settings',
      'language',
      'music',
      'dark',
      'light',
      'account',
      'delete',
    ],
    HelpTarget(4, page: (_) => const SettingsScreen()),
  ),
];

/// Kleinbuchstaben, Umlaute ausgeschrieben, Satzzeichen weg.
String normalizeHelp(String s) => s
    .toLowerCase()
    .replaceAll('ä', 'ae')
    .replaceAll('ö', 'oe')
    .replaceAll('ü', 'ue')
    .replaceAll('ß', 'ss')
    .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// Wie gut passt ein Eintrag zur Suche? 0 = gar nicht.
int helpScore(HelpTopic t, String query) {
  final q = normalizeHelp(query);
  if (q.isEmpty) return 0;
  final hay = [normalizeHelp(t.titleDe), normalizeHelp(t.titleEn), ...t.keywords.map(normalizeHelp)];
  var score = 0;
  // Ganze Eingabe als Begriff oder Titel: stärkster Treffer.
  for (final h in hay) {
    if (h == q) score += 12;
    if (h.startsWith(q) || q.startsWith(h) && h.length >= 4) score += 4;
  }
  final words = q.split(' ').where((w) => w.length >= 2);
  for (final w in words) {
    var best = 0;
    for (final h in hay) {
      for (final hw in h.split(' ')) {
        if (hw == w) {
          best = 3;
        } else if (best < 2 && (hw.startsWith(w) || w.startsWith(hw) && hw.length >= 4)) {
          best = 2;
        } else if (best < 1 && w.length >= 4 && hw.contains(w)) {
          best = 1;
        }
      }
    }
    score += best;
  }
  return score;
}

List<HelpTopic> searchHelp(String query) {
  final scored = [
    for (final t in helpTopics)
      if (helpScore(t, query) > 0) (t, helpScore(t, query)),
  ]..sort((a, b) => b.$2.compareTo(a.$2));
  return [for (final s in scored) s.$1];
}

HelpTopic helpTopic(String id) => helpTopics.firstWhere((t) => t.id == id);

/// Springt zum Ziel eines Hilfe-Eintrags: schließt alles bis zur Startseite,
/// wechselt den Tab und öffnet dort Seite oder Popup.
Future<void> goToHelpTarget(BuildContext context, HelpTarget target) async {
  final nav = Navigator.of(context);
  nav.popUntil((r) => r.isFirst);
  shellTab.value = target.tab;
  // Einen Frame warten, damit der Tab sichtbar ist, bevor Seite oder Popup aufgehen.
  await WidgetsBinding.instance.endOfFrame;
  final c = nav.context;
  if (!c.mounted) return;
  if (target.page != null) {
    await nav.push(MaterialPageRoute(builder: target.page!));
  } else if (target.sheet != null) {
    await target.sheet!(c);
  }
}

/// Hilfe mit Suche: "Liga-Belohnung" eintippen, Suchen drücken, schon ist man da.
class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});
  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  final _ctrl = TextEditingController();
  String _q = '';

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _search() {
    final app = context.app;
    final hits = searchHelp(_ctrl.text);
    if (hits.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(app.tr('Dazu habe ich nichts gefunden. Versuch ein anderes Wort.', 'Nothing found. Try another word.'))));
      return;
    }
    goToHelpTarget(context, hits.first.target);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final list = _q.trim().isEmpty ? helpTopics : searchHelp(_q);
    return Scaffold(
      appBar: AppBar(title: Text(app.tr('Hilfe', 'Help'))),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        children: [
          AppCard(
            hero: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(app.tr('Wonach suchst du?', 'What are you looking for?'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Label(
                  app.tr(
                    'Zum Beispiel „Liga-Belohnung“ oder „Lektionen“. Mit Suchen springst du direkt dorthin.',
                    'For example “league rewards” or “lessons”. Search takes you straight there.',
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const ValueKey('help-search'),
                        controller: _ctrl,
                        textInputAction: TextInputAction.search,
                        onChanged: (v) => setState(() => _q = v),
                        onSubmitted: (_) => _search(),
                        decoration: InputDecoration(
                          hintText: app.tr('Suchen …', 'Search …'),
                          prefixIcon: const Icon(Icons.search),
                          isDense: true,
                          filled: true,
                          fillColor: p.card2,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: p.line),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: p.line),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 104,
                      child: FilledButton(key: const ValueKey('help-go'), onPressed: _search, child: Text(app.tr('Suchen', 'Search'))),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (list.isEmpty) Padding(padding: const EdgeInsets.all(16), child: Label(app.tr('Keine Treffer.', 'No results.'))),
          for (final t in list)
            AppCard(
              onTap: () => goToHelpTarget(context, t.target),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(t.icon, color: p.acc2),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(app.tr(t.titleDe, t.titleEn), style: const TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 3),
                        Text(app.tr(t.whereDe, t.whereEn), style: TextStyle(fontSize: 13.5, height: 1.4, color: p.sub)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(Icons.arrow_forward, size: 18, color: p.sub),
                ],
              ),
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
