import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/widgets.dart';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'dart:async';
import 'dart:math';

import '../analytics/track.dart';
import '../audio/music.dart';
import '../data/catalog.dart';
import '../data/cloud.dart';
import '../data/duels.dart';
import '../data/league.dart';
import '../data/learn_content.dart';
import '../logic/fees.dart';
import '../logic/league.dart';
import '../logic/bot_portfolio.dart';
import '../logic/cohort.dart';
import '../logic/intraday.dart';
import '../logic/match.dart';
import '../logic/match_report.dart';
import '../logic/matchmaking.dart';
import '../data/prices.dart';
import '../models.dart';
import '../logic/achievements.dart';
import '../logic/cosmetics.dart';
import '../logic/estate.dart';
import '../logic/level_rewards.dart';
import '../logic/progression.dart';
import '../logic/season_pass.dart';
import '../theme.dart';

/// Server-Zugang wird beim Build übergeben:
/// flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
bool get hasBackend => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

/// Liga und Kurse vom Server erst, wenn dort Kursabruf und Saison-Abrechnung laufen:
/// zusätzlich --dart-define=SERVER_LEAGUE=true. Bis dahin: Konten, Spielstand und Freunde
/// über den Server, Liga und Kurse simuliert.
const serverLeague = bool.fromEnvironment('SERVER_LEAGUE');

/// Version für Spieleportale (z. B. --dart-define=PORTAL=crazygames): schneller Einstieg,
/// keine eigene Anmeldung (Portale haben eigene Konten), Hinweis statt Hinweis-Seite.
const portal = String.fromEnvironment('PORTAL');
bool get isPortal => portal.isNotEmpty;

/// Echte Profile von Freunden, nach Spielername. player_card.dart liest sie für friendInfo().
final Map<String, CloudProfile> cloudProfiles = {};

/// Etwas zum Feiern: neues Level oder Liga-Aufstieg (Animation mit Geräusch).
class Celebration {
  final int? level; // neues Level
  final int fromLevel; // Level davor
  final Tier? tier; // neue Liga
  final int bricks; // Belohnung, die dabei gutgeschrieben wurde
  final SeasonResult? season; // Liga-Belohnung zum Saisonende
  final String? frameId; // dabei neu freigeschalteter Rahmen
  const Celebration.level(int this.level, {int? from}) : fromLevel = from ?? level - 1, bricks = 0, tier = null, season = null, frameId = null;
  const Celebration.promotion(Tier this.tier, {this.bricks = 0}) : level = null, fromLevel = 0, season = null, frameId = null;
  const Celebration.season(SeasonResult this.season, {this.bricks = 0, this.frameId}) : level = null, fromLevel = 0, tier = null;
}

/// Ein Kauf oder die Depot-Wahl gegen einen echten Spieler kam nicht beim Server an und gilt darum nicht.
class DepotNotSaved implements Exception {
  const DepotNotSaved();
}

class AppState extends ChangeNotifier {
  /// Nur für Tests: neue Spieler starten mit Beispiel-Matches.
  static bool demoSeed = false;

  late final PriceRepository prices;
  late LeagueService league;
  DuelService? duelService; // echte Gegner, nur mit Server
  SharedPreferences? _prefs;
  Cloud? cloud; // nur mit Server
  String? cloudError; // letzte Fehlermeldung vom Server, für die Einstellungen
  Timer? _syncTimer;
  bool _applyingCloud = false;
  final Map<String, String> _friendIds = {}; // Spielername -> Konto-ID

  List<UserIndex> indices = [];
  bool disclaimerAccepted = false;
  bool introDone = false; // Name, Profilbild und Spiel-Erklärung beim ersten Start
  int? riskScore; // 1..5
  String displayName = 'Du';
  Accent accent = Accent.ice;
  int xp = 0;
  String titleId = 'newcomer';
  Tier tier = Tier.bronze;
  int streak = 0;
  String? lastActiveDay;
  int bricks = Bricks.starter;
  Map<String, int> estate = {'trade': 1};
  Set<String> doneMissions = {};
  Set<String> readLessons = {};
  List<Match> matches = [];
  Map<String, int> seasonLp = {}; // Saison-ID -> LP aus Matches
  Map<String, List<int>> seasonRecord = {}; // Saison-ID -> [Siege, Unentschieden, Niederlagen]
  Map<String, int> bailoutsUsed = {};
  int winStreak = 0;
  int bestStreak = 0;
  bool crisisWin = false;
  bool contrarianWin = false; // 3 Matches in Folge im Plus, Gegner und Welt-ETF im Minus (früher reichte eins)
  int contrarianStreak = 0; // aktuelle Serie dafür
  int crisisCount = 0; // Siege, während der Welt-ETF fiel (Rahmen Krisen-Veteran)
  bool titanWin = false; // 5 Matches in Folge vor Gegner und Welt-ETF
  int titanStreak = 0; // aktuelle Serie vor Gegner und Welt-ETF
  int contrarianCount = 0; // so oft im Plus, während Gegner und Welt-ETF im Minus lagen
  int titanCount = 0; // so oft vor Gegner und Welt-ETF (insgesamt)
  Set<String> achClaimed = {}; // Erfolge, deren XP schon gutgeschrieben sind
  Set<String> achReady = {}; // geschafft, XP noch nicht abgeholt: diese Erfolge leuchten
  AchReward? achReward; // gerade abgeholt, für die Anzeige (siehe widgets/ach_reward.dart)
  int xpBoostLeft = 0; // Matches mit Doppel-XP (Level-Extra)
  int blueprints = 0; // Baupläne: nächster Ausbau −50 %
  int bonusOrders = 0; // Gratis-Orders fürs nächste Match
  Map<String, int> seasonXp = {}; // XP je Saison für den Saison-Pass
  Map<String, int> passGot = {}; // je Saison die höchste Stufe, deren Belohnung schon gutgeschrieben ist
  Set<String> keptFrames = {}; // nach den alten, leichteren Bedingungen verdiente Rahmen
  Set<String> passItems = {}; // dauerhaft freigeschaltet über den Pass (f:winter; p:quant usw. aus dem alten Pass)
  int seasonTitles = 0; // Saisons auf Platz 1 beendet (wird vom Server gesetzt)
  Set<String> seasonTitleTiers = {}; // Ligen, in denen man eine Saison auf Platz 1 beendet hat (Server)
  Set<String> seasonsDone = {}; // Ligen, in denen man schon eine Saison abgeschlossen hat (Saison-Rahmen)
  String portraitId = 'broker';
  String frameId = 'plain';
  List<String> friends = []; // Freundesliste (Namen)
  List<String> friendIn = []; // eingegangene Freundschaftsanfragen
  List<String> friendOut = []; // gesendete, noch offene Anfragen
  String friendCode = '';

  int get level => levelForXp(xp);
  PlayerTitle get title => titles.firstWhere((t) => t.id == titleId, orElse: () => titles.first);
  Set<AssetClass> get unlocked => unlockedClasses(tier);
  static String _day(DateTime d) => '${d.year}-${d.month}-${d.day}';
  String get today => _day(DateTime.now());
  bool dark = true;
  bool music = true; // Hintergrundmusik
  String lang = 'de';

  /// Kurze Übersetzung direkt im Code: tr('Depot', 'Portfolio').
  String tr(String de, String en) => lang == 'en' ? en : de;

  static const _starter = UserIndex(
    id: 'starter',
    name: 'Mein Welt-Plus',
    holdings: [Holding('IWDA', 0.45), Holding('EIMI', 0.15), Holding('SXR8', 0.25), Holding('NVDA', 0.15)], // nur, was in Bronze erlaubt ist
  );

  Future<void> init() async {
    if (hasBackend) {
      await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseAnonKey);
      cloud = Cloud(Supabase.instance.client);
    }
    if (hasBackend && serverLeague) {
      prices = SupabasePriceRepository(Supabase.instance.client);
    } else {
      // Echte historische Monatskurse aus der App; nur wenn die Datei fehlt, Beispieldaten.
      try {
        prices = await BundledPriceRepository.load();
      } catch (_) {
        prices = DemoPriceRepository();
      }
    }
    // Liga-Gruppen laufen über den Server, sobald einer da ist (sonst nur auf dem Gerät).
    league = hasBackend && !isPortal ? SupabaseLeagueService(Supabase.instance.client) : LocalLeagueService();
    if (hasBackend && !isPortal) duelService = SupabaseDuelService(Supabase.instance.client);
    _prefs = await SharedPreferences.getInstance();
    if (cloud != null) {
      try {
        // Nicht ewig auf den Server warten: Ohne Netz startet das Spiel mit dem Gerätespeicher.
        await (() async {
          await cloud!.ensureSession();
          await _pullSave();
        })().timeout(const Duration(seconds: 8));
      } catch (e) {
        cloudError = '$e';
      }
    }
    await _load();
    if (cloud != null) unawaited(_afterLoadSync());
    unawaited(syncDuels()); // vielleicht wurde man zugelost, während die App zuging
    unawaited(ensureGroup().then((_) {}, onError: (_) {}));
  }

  bool _loading = false;

  /// Liest den Spielstand aus dem Gerätespeicher.
  Future<void> _load() async {
    _loading = true;
    try {
      await _loadInner();
    } finally {
      _loading = false;
    }
    await _rollSeason();
  }

  /// Neue Woche, neue Saison: Abrechnung der alten Gruppe. Der Platz entscheidet
  /// (Top-Plätze steigen auf, die letzten ab), siehe logic/cohort.dart.
  Future<SeasonResult?> _rollSeason() async {
    final seen = _prefs!.getString('seasonSeen');
    final now = seasonId;
    if (seen == now) return null;
    // Erst abrechnen, wenn auch die Duelle vom letzten Abend gewertet sind (dafür braucht es den Server, höchstens einen Tag lang)
    final n = DateTime.now();
    if (matches.any((m) => m.isDuel && !m.settled && m.isOver(n) && m.season.id == seen && n.isBefore(m.end.add(const Duration(days: 1))))) return null;
    await _prefs!.setString('seasonSeen', now);
    // Umstellung von Monats- auf Wochensaisons: die alte Monatssaison nicht mehr abrechnen.
    if (seen == null || !seen.contains('-W')) return null;
    final g = group;
    if (g == null || g.season != seen) return null; // in der alten Saison keiner Gruppe beigetreten
    List<GroupMember> humans = const [];
    try {
      humans = await league.humans(g).timeout(const Duration(seconds: 6));
    } catch (_) {}
    final st = _buildStatus(g, humans, at: g.end, season: seen);
    final rec = seasonRecord[seen] ?? const [0, 0, 0];
    final finished = rec.fold(0, (a, b) => a + b);
    final rank = st.myRank;
    final before = tier;
    final o = groupOutcome(tier, rank, finished, size: st.members.length, islandOk: canPromoteFrom(tier, estate));
    lastSeason = SeasonResult(season: seen, tier: before, rank: rank, size: st.members.length, outcome: o, lp: st.me?.points ?? 0);
    await _prefs!.setString('lastSeason', jsonEncode(lastSeason!.toJson()));
    seasonHistory = [lastSeason!, ...seasonHistory.where((s) => s.season != seen)];
    await _prefs!.setString('seasonHistory', jsonEncode([for (final s in seasonHistory) s.toJson()]));
    // Liga-Belohnung: wer mitgespielt hat, bekommt Münzen nach Liga und Platz,
    // beim ersten Abschluss in dieser Liga mit genug Matches dazu ihren Saison-Rahmen.
    if (finished > 0) {
      final coins = before.seasonCoins(rank) + perks.seasonEndBonusCoins(rec[0]);
      bricks += coins;
      await _prefs!.setInt('bricks', bricks);
      final first = finished >= seasonFrameMatches && seasonsDone.add(before.name);
      if (first) await _prefs!.setStringList('seasonsDone', seasonsDone.toList());
      celebrations.add(Celebration.season(lastSeason!, bricks: coins, frameId: first ? before.seasonFrameId : null));
    }
    if (o != Outcome.stayed) {
      final next = nextTier(tier, o);
      // Aufstiegs-Münzen nur einmal je Liga, sonst lohnt sich Auf- und Absteigen
      final first = o == Outcome.promoted && !seasonHistory.any((s) => s.tier.index >= next.index);
      final coins = first ? next.promotionCoins : 0;
      if (coins > 0) {
        bricks += coins;
        await _prefs!.setInt('bricks', bricks);
      }
      await setTier(next, coins: coins);
    }
    return lastSeason;
  }

  /// Ewige Rendite: Summe und Anzahl aller je abgerechneten Matches (bleibt über alle Saisons).
  double lifeReturnSum = 0;
  int lifeMatches = 0;

  /// Ewige Siegesquote: Siege geteilt durch alle beendeten Matches aller Saisons, Unentschieden zählen mit
  /// (null ohne Matches). Aus den Saison-Bilanzen, weil [matches] nur die letzten 20 beendeten behält.
  double? get lifeWinRate {
    final n = seasonRecord.values.fold(0, (a, r) => a + r[0] + r[1] + r[2]);
    return n == 0 ? null : seasonRecord.values.fold(0, (a, r) => a + r[0]) / n;
  }

  // ---------------- Liga-Gruppe ----------------

  /// Gruppe der laufenden (oder zuletzt gespielten) Saison.
  LeagueGroup? group;

  /// Ergebnis der letzten abgerechneten Saison.
  SeasonResult? lastSeason;

  /// Alle abgerechneten Saisons, neueste zuerst (Saisonhistorie unten auf der Liga-Seite).
  List<SeasonResult> seasonHistory = [];

  /// Tritt der Gruppe der laufenden Saison bei (oder behält die bisherige).
  Future<LeagueGroup> ensureGroup() async {
    // Spiel über Sonntag Mitternacht offen gelassen: erst die alte Woche abrechnen, dann der neuen Gruppe beitreten.
    final seen = _prefs?.getString('seasonSeen');
    if (seen != null && seen != seasonId) await settleMatches();
    final g0 = group;
    // Die alte Woche wartet noch auf den Server: so lange in der alten Gruppe bleiben, sonst ginge ihre Abrechnung verloren
    if (seen != null && seen != seasonId && g0 != null && g0.season == seen && _prefs?.getString('seasonSeen') == seen) return g0;
    LeagueGroup g;
    try {
      g = await league.join(tier, current: g0);
    } catch (_) {
      g = await LocalLeagueService().join(tier, current: g0);
    }
    if (g0?.id != g.id) {
      group = g;
      await _prefs?.setString('leagueGroup', jsonEncode(g.toJson()));
    }
    // Der Server kann in eine höhere Liga einteilen (einmaliger Silber-Aufstieg, 0005_silber_start.sql).
    if (g.tier.index > tier.index) await setTier(g.tier);
    return g;
  }

  /// Rangliste der eigenen Gruppe: ich, echte Mitspieler (Server) und Bots, nach LP sortiert.
  Future<LeagueStatus> leagueStatus() async {
    final g = await ensureGroup();
    try {
      _humans = await league.humans(g);
      _humansFor = g.id;
    } catch (_) {}
    return _buildStatus(g, g.id == _humansFor ? _humans : const []);
  }

  /// Zuletzt geladene echte Mitspieler der Gruppe (für den Stand ohne Server-Abfrage).
  List<GroupMember> _humans = const [];

  /// Stand der eigenen Gruppe sofort, mit den zuletzt geladenen Mitspielern (null ohne Gruppe).
  /// [live]: laufende Matches als Prognose mitzählen (Tabelle), sonst nur beendete (Match-Auswertung).
  LeagueStatus? statusNow({bool live = true}) {
    final g = group;
    return g == null ? null : _buildStatus(g, g.id == _humansFor ? _humans : const [], live: live);
  }

  String? _humansFor;

  /// Ergebnisse meiner Matches gegen Bots der Gruppe: Gruppen-ID -> Bot-ID -> [LP, S, U, N].
  /// Sie kommen zum simulierten Stand des Bots dazu, damit die Tabelle zu den Matches passt.
  Map<String, Map<String, List<int>>> duels = {};

  /// Bots der Gruppe mit ihren Ergebnissen gegen mich.
  List<BotStanding> _groupBotsWithDuels(LeagueGroup g, int count, {DateTime? at}) {
    final d = duels[g.id] ?? const {};
    return [for (final b in groupBots(g, count, at: at)) withDuels(b, d[b.bot.id])];
  }

  /// Prognose der laufenden Matches dieser Saison: LP für mich und für die Bot-Gegner (Bot-ID -> LP),
  /// so wie es stünde, wenn die Matches jetzt endeten. Damit lebt die Tabelle schon während der Matches.
  (int, Map<String, int>) liveProjection(LeagueGroup g) {
    var mine = 0;
    final bots = <String, int>{};
    for (final m in matches) {
      if (m.settled || m.isOver() || m.season.id != g.season) continue;
      final (a, b, c) = matchPaths(m);
      final me = a.length == 1 ? 0 - m.feesPaid / m.capital : a.last;
      final sc = projectMatch(m, me, b.last, c.last);
      mine += sc.total;
      if (m.opponentIsBot) {
        final id = m.opponentId ?? 'bot_${m.opponent}';
        bots[id] = (bots[id] ?? 0) + botDuelResult(myReturn: me, botReturn: b.last, benchReturn: c.last)[0];
      }
    }
    return (mine, bots);
  }

  /// Live-LP eines Bots: sein Duell gegen mich plus seine laufenden Matches gegen andere Bots.
  static int _botLive(BotStanding b, Map<String, int> vsMe, bool live) => live ? (vsMe[b.bot.id] ?? 0) + b.live : 0;

  /// Hochrechnung eines Matches mit den aktuellen Gebäude-Boni.
  MatchScore projectMatch(Match m, double me, double opp, double bench) {
    final bailout = (bailoutsUsed[seasonId] ?? 0) < perks.bailoutsPerSeason && me < opp - Lp.drawBand;
    return scoreMatch(myReturn: me, oppReturn: opp, benchReturn: bench, perks: perks, streakBefore: winStreak, bailout: bailout, portBonus: m.portBonus);
  }

  LeagueStatus _buildStatus(LeagueGroup g, List<GroupMember> humans, {DateTime? at, String? season, bool live = true}) {
    final sid = season ?? g.season;
    // Live-Prognose nur für den aktuellen Stand, nie für die Saison-Abrechnung
    final (liveMe, liveBots) = at == null && live ? liveProjection(g) : (0, const <String, int>{});
    final me = GroupMember(
      userId: 'me',
      name: displayName,
      live: liveMe,
      points: perks.seasonStartBonus + (seasonLp[sid] ?? 0) + liveMe,
      excessReturn: 0,
      isMe: true,
      holdings: current.holdings,
      record: seasonRecord[sid] ?? const [0, 0, 0],
      portraitId: portraitId,
      frameId: frameId,
    );
    // Die gemeinsame Silber-Gruppe darf mehr als 20 echte Spieler haben: alle zeigen, Bots füllen nur auf 20 auf.
    final others = humans;
    final unlockedHere = unlockedClasses(g.tier);
    final bots = [
      for (final b in _groupBotsWithDuels(g, max(0, groupSize - 1 - others.length), at: at))
        if (_botLive(b, liveBots, at == null && live) case final l)
          GroupMember(
            userId: b.bot.id,
            name: b.bot.name,
            points: b.lp + l,
            live: l,
            excessReturn: 0,
            holdings: botPortfolio(b.bot.strategy!, unlockedHere, seed: botSeed(b.bot.id)),
            record: b.record,
            isBot: true,
            botStyleDe: b.bot.strategy!.name2('de'),
            botStyleEn: b.bot.strategy!.name2('en'),
          ),
    ];
    // Bei Gleichstand steht der Spieler vor Bots (wer früher dran war, zuerst).
    final members = [me, ...others, ...bots]..sort((a, b) => b.points != a.points ? b.points.compareTo(a.points) : (a.isBot ? 1 : 0) - (b.isBot ? 1 : 0));
    const wd = ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'];
    const wdEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final day = g.startDay.weekday - 1;
    return LeagueStatus(
      season: currentSeason(g.startDay),
      tier: g.tier,
      groupName: tr('Start ${wd[day]} ${g.startDay.day}.${g.startDay.month}.', 'Start ${wdEn[day]} ${g.startDay.month}/${g.startDay.day}'),
      members: members,
      challenges: demoChallenges,
      movesLeft: 0,
      streak: streak,
    );
  }

  /// Eigenen Stand an den Server melden (nur mit Server, Fehler stören das Spiel nicht).
  Future<void> _reportLeague() async {
    try {
      final g = await ensureGroup();
      await league.report(g, myLp, myRecord);
    } catch (_) {}
  }

  Future<void> _loadInner() async {
    final raw = _prefs!.getString('indices');
    indices = raw == null ? [_starter] : (jsonDecode(raw) as List).map((e) => UserIndex.fromJson(Map<String, dynamic>.from(e as Map))).toList();
    if (indices.isEmpty) indices = [_starter];
    // Altes Startdepot enthielt Gold und Bitcoin, die in Bronze gesperrt sind: gegen das neue tauschen.
    indices = [
      for (final i in indices)
        if (i.id == 'starter' && i.holdings.any((h) => h.symbol == 'BTC' || h.symbol == 'SGLD') && i.holdings.length == 6) _starter else i,
    ];
    disclaimerAccepted = _prefs!.getBool('disclaimer') ?? isPortal;
    final gRaw = _prefs!.getString('leagueGroup');
    group = gRaw == null ? null : LeagueGroup.fromJson(Map<String, dynamic>.from(jsonDecode(gRaw) as Map));
    final lsRaw = _prefs!.getString('lastSeason');
    lastSeason = lsRaw == null ? null : SeasonResult.fromJson(Map<String, dynamic>.from(jsonDecode(lsRaw) as Map));
    final shRaw = _prefs!.getString('seasonHistory');
    seasonHistory = shRaw == null
        ? [?lastSeason] // ältere Spielstände: die letzte Saison ist der Anfang der Historie
        : [for (final e in jsonDecode(shRaw) as List) SeasonResult.fromJson(Map<String, dynamic>.from(e as Map))];
    duels = {
      for (final e in (jsonDecode(_prefs!.getString('duels') ?? '{}') as Map).entries)
        e.key as String: {for (final b in (e.value as Map).entries) b.key as String: List<int>.from(b.value as List)},
    };
    final mrRaw = _prefs!.getString('matchReport');
    matchReport = mrRaw == null ? null : MatchReport.fromJson(Map<String, dynamic>.from(jsonDecode(mrRaw) as Map));
    introDone = _prefs!.getBool('introDone') ?? _prefs!.containsKey('name');
    riskScore = _prefs!.getInt('risk');
    displayName = _prefs!.getString('name') ?? 'Du';
    accent = Accent.values.asNameMap()[_prefs!.getString('accent')] ?? Accent.ice;
    dark = _prefs!.getBool('dark') ?? true;
    music = _prefs!.getBool('music') ?? true;
    Music.instance.configure(music);
    Music.instance.onToggle = (on) {
      music = on;
      _prefs?.setBool('music', on);
      notifyListeners();
    };
    lang = _prefs!.getString('lang') ?? (PlatformDispatcher.instance.locale.languageCode == 'de' ? 'de' : 'en');
    setNumberLocale(lang);
    xp = _prefs!.getInt('xp') ?? 0;
    titleId = _prefs!.getString('title') ?? 'newcomer';
    tier = Tier.values.asNameMap()[_prefs!.getString('tier')] ?? Tier.bronze;
    streak = _prefs!.getInt('streak') ?? 0;
    lastActiveDay = _prefs!.getString('lastDay');
    bricks = _prefs!.getInt('bricks') ?? Bricks.starter;
    worldPortBooked = _prefs!.getBool('worldPortBooked') ?? false;
    final es = _prefs!.getString('estate');
    estate = es != null ? Map<String, int>.from(jsonDecode(es) as Map) : {'trade': 1};
    doneMissions = (_prefs!.getStringList('missions') ?? []).toSet();
    readLessons = (_prefs!.getStringList('lessons') ?? []).toSet();
    final ms = _prefs!.getString('matches');
    matches = ms == null ? (demoSeed ? _seedMatches() : []) : [for (final e in jsonDecode(ms) as List) Match.fromJson(Map<String, dynamic>.from(e as Map))];
    seasonLp = Map<String, int>.from(jsonDecode(_prefs!.getString('seasonLp') ?? '{}') as Map);
    seasonRecord = (jsonDecode(_prefs!.getString('seasonRec') ?? '{}') as Map).map((k, v) => MapEntry(k as String, List<int>.from(v as List)));
    bailoutsUsed = Map<String, int>.from(jsonDecode(_prefs!.getString('bailouts') ?? '{}') as Map);
    winStreak = _prefs!.getInt('winStreak') ?? 0;
    bestStreak = _prefs!.getInt('bestStreak') ?? 0;
    lifeReturnSum = _prefs!.getDouble('lifeRetSum') ?? 0;
    lifeMatches = _prefs!.getInt('lifeMatches') ?? 0;
    if (lifeMatches == 0) {
      // ältere Spielstände: aus den gespeicherten Matches nachholen
      for (final m in matches.where((m) => m.settled && m.finalMine != null)) {
        lifeReturnSum += m.finalMine!;
        lifeMatches++;
      }
    }
    crisisWin = _prefs!.getBool('crisisWin') ?? false;
    crisisCount = _prefs!.getInt('crisisCount') ?? (crisisWin ? 1 : 0);
    contrarianWin = _prefs!.getBool('contrarianWin') ?? false;
    contrarianStreak = _prefs!.getInt('contrarianStreak') ?? 0;
    titanWin = _prefs!.getBool('titanWin') ?? false;
    titanStreak = _prefs!.getInt('titanStreak') ?? 0;
    contrarianCount = _prefs!.getInt('contrarianCount') ?? (contrarianWin ? 1 : 0);
    titanCount = _prefs!.getInt('titanCount') ?? titanStreak;
    achClaimed = (_prefs!.getStringList('achClaimed') ?? []).toSet();
    // Ältere App-Versionen auf einem anderen Gerät schreiben die XP noch sofort gut: nicht noch einmal anbieten
    achReady = (_prefs!.getStringList('achReady') ?? []).toSet().difference(achClaimed);
    xpBoostLeft = _prefs!.getInt('xpBoost') ?? 0;
    blueprints = _prefs!.getInt('blueprints') ?? 0;
    bonusOrders = _prefs!.getInt('bonusOrders') ?? 0;
    seasonTitles = _prefs!.getInt('seasonTitles') ?? 0;
    seasonTitleTiers = (_prefs!.getStringList('seasonTitleTiers') ?? const []).toSet();
    seasonsDone = (_prefs!.getStringList('seasonsDone') ?? const []).toSet();
    final sx = _prefs!.getString('seasonXp');
    seasonXp = sx != null ? Map<String, int>.from(jsonDecode(sx) as Map) : {};
    passItems = (_prefs!.getStringList('passItems') ?? const []).toSet();
    portraitId = _prefs!.getString('portrait') ?? 'broker';
    frameId = _prefs!.getString('frame') ?? 'plain';
    await _loadRewardRules();
    friends = _prefs!.getStringList('friends') ?? [];
    friendIn = _prefs!.getStringList('friendIn') ?? (hasBackend ? [] : ['Mara_Invest', 'Kai.Dividende']); // Demo ohne Server
    friendOut = _prefs!.getStringList('friendOut') ?? [];
    friendCode = _prefs!.getString('friendCode') ?? 'INV-${1000 + Random().nextInt(9000)}';
    await _prefs!.setString('friendCode', friendCode);
    _touchStreak();
    await settleMatches();
  }

  // ---------------- Profilbild & Rahmen ----------------

  /// Umstellung auf die strengeren Regeln vom 22.12.2026, einmal je Spielstand: Schon verdiente Rahmen bleiben,
  /// und schon gutgeschriebene Pass-Stufen (damals 30 XP je Stufe) zahlen nicht noch einmal aus.
  Future<void> _loadRewardRules() async {
    passGot = Map<String, int>.from(jsonDecode(_prefs!.getString('passGot') ?? '{}') as Map);
    keptFrames = (_prefs!.getStringList('keptFrames') ?? const []).toSet();
    if ((_prefs!.getInt('rewardRules') ?? 1) >= 2) return;
    keptFrames = framesEarnedByOldRules(tier: tier, bestStreak: bestStreak, crisisWin: crisisWin, estate: estate);
    passGot = {seasonId: (passXp ~/ 30).clamp(0, passTiers)};
    // Rang- und Serien-Rahmen aus dem alten Pass sind wieder gesperrt, bis die Bedingung erfüllt ist
    if (passItems.contains('f:$frameId') && !isFrameUnlocked(frame)) {
      frameId = 'plain';
      await _prefs!.setString('frame', frameId);
    }
    await _prefs!.setStringList('keptFrames', keptFrames.toList());
    await _prefs!.setString('passGot', jsonEncode(passGot));
    await _prefs!.setInt('rewardRules', 2);
  }

  int get rank => rankIndex(level) + 1;
  PortraitDef get portrait => portraits.firstWhere((p) => p.id == portraitId, orElse: () => portraits[1]);
  FrameDef get frame => frames.firstWhere((f) => f.id == frameId, orElse: () => frames.first);
  bool isPortraitUnlocked(PortraitDef p) => passItems.contains('p:${p.id}') || portraitUnlocked(p, rank: rank, tier: tier);
  int get passXp => seasonXp[seasonId] ?? 0;
  int get passTier => passTierForXp(passXp);

  /// Bis zu dieser Stufe sind die Belohnungen da (nach der Umstellung kann das mehr sein als [passTier]).
  int get passReceived => max(passTier, passGot[seasonId] ?? 0);
  bool isFrameUnlocked(FrameDef f) =>
      keptFrames.contains(f.id) ||
      (passItems.contains('f:${f.id}') && passRewards.any((r) => r.key == 'f:${f.id}')) ||
      frameUnlocked(
        f,
        rank: rank,
        tier: tier,
        bestStreak: bestStreak,
        hasBourse: (estate['bourse'] ?? 0) > 0,
        crisisCount: crisisCount,
        contrarianCount: contrarianCount,
        titanCount: titanCount,
        estate: estate,
        seasonWins: seasonRecord.values.fold(0, (m, r) => r[0] > m ? r[0] : m),
        seasonTitles: seasonTitles,
        titleTiers: seasonTitleTiers,
        seasonsDone: seasonsDone,
        seasonTiers: [
          for (final s in seasonHistory)
            if (seasonRecord[s.season]?.any((n) => n > 0) ?? false) s.tier,
        ],
        allLessons: lessons.every((l) => readLessons.contains(l.id)),
      );

  AchStats get achStats {
    var regions = 0;
    for (final m in matches) {
      if (m.settled) continue;
      final r = {for (final h in m.mine) assetBySymbol(h.symbol).region}..remove('');
      if (r.length > regions) regions = r.length;
    }
    return AchStats(
      wins: seasonRecord.values.fold(0, (a, r) => a + r[0]),
      beatWorld: matches.where((m) => m.settled && (m.finalMine ?? 0) > (m.finalBench ?? 0)).length,
      streak: streak,
      lessons: readLessons.length,
      buildings: estate.values.where((v) => v > 0).length,
      maxRegions: regions,
      crisisWin: crisisWin,
      contrarianWin: contrarianWin,
      contrarianStreak: contrarianStreak,
      titanWin: titanWin,
      tier: tier,
    );
  }

  /// Neu geschaffte Erfolge vormerken. Sie leuchten, bis man sie antippt; erst dann kommen die XP
  /// (siehe [collectAchievement]). Vorgemerkte bleiben, auch wenn z. B. die Tages-Serie danach reißt.
  void _noteAchievements() {
    if (_prefs == null) return;
    final st = achStats;
    final fresh = [
      for (final a in achievements)
        if (!achClaimed.contains(a.id) && !achReady.contains(a.id) && a.done(st)) a.id,
    ];
    if (fresh.isEmpty) return;
    achReady.addAll(fresh);
    _prefs!.setStringList('achReady', achReady.toList());
  }

  /// Geschafft, auch wenn die Bedingung heute nicht mehr erfüllt ist (z. B. Serie gerissen).
  bool achDone(Achievement a) => achClaimed.contains(a.id) || achReady.contains(a.id) || a.done(achStats);

  /// Holt die XP eines leuchtenden Erfolgs genau einmal ab und zeigt die Belohnung ([achReward]).
  void collectAchievement(Achievement a) {
    if (achReward != null || !achReady.remove(a.id)) return;
    if (achClaimed.contains(a.id)) {
      // Nur noch einmal ansehen (siehe [replayAchievement]): nichts gutschreiben
      achReward = AchReward(a, max(0, xp - a.xp));
      celebrations.addAll([Celebration.level(level), Celebration.promotion(tier)]);
      notifyListeners();
      return;
    }
    achClaimed.add(a.id);
    achReward = AchReward(a, xp);
    _gainXp(a.xp, pass: false);
    _prefs?.setStringList('achClaimed', achClaimed.toList());
    _prefs?.setStringList('achReady', achReady.toList());
    _prefs?.setInt('xp', xp);
    _prefs?.setInt('bricks', bricks);
    notifyListeners();
  }

  /// Lässt den zuletzt abgeholten Erfolg noch einmal leuchten, nur zum Ansehen (Link mit „?erfolg-ansehen“).
  /// Beim Antippen laufen Erfolg, Level-Feier und Liga-Aufstieg ab, ohne XP, Münzen oder Liga zu ändern.
  void replayAchievement() {
    if (achClaimed.isEmpty) return;
    achReady.add(achClaimed.last);
    notifyListeners();
  }

  void dismissAchReward() {
    if (achReward == null) return;
    achReward = null;
    notifyListeners();
  }

  @override
  void notifyListeners() {
    _noteAchievements();
    super.notifyListeners();
    _scheduleSync();
  }

  // ---------------- Server: Spielstand, Profil, Freunde ----------------

  bool get isGuest => cloud?.isGuest ?? true;
  String? get accountEmail => cloud?.email;

  static const _localOnly = {'_savedAt', '_cloudUser'};

  /// Alle gespeicherten Werte als JSON, mit Typ, damit sie genau so zurückkommen.
  Map<String, dynamic> _snapshot() => {
    for (final k in _prefs!.getKeys())
      if (!_localOnly.contains(k))
        k: switch (_prefs!.get(k)) {
          final bool v => {'b': v},
          final int v => {'i': v},
          final double v => {'d': v},
          final String v => {'s': v},
          final List v => {'l': v.cast<String>()},
          _ => null,
        },
  }..removeWhere((_, v) => v == null);

  Future<void> _restore(Map<String, dynamic> data) async {
    for (final k in _prefs!.getKeys().toList()) {
      if (!_localOnly.contains(k)) await _prefs!.remove(k);
    }
    for (final e in data.entries) {
      final v = Map<String, dynamic>.from(e.value as Map);
      if (v.containsKey('b')) await _prefs!.setBool(e.key, v['b'] as bool);
      if (v.containsKey('i')) await _prefs!.setInt(e.key, (v['i'] as num).toInt());
      if (v.containsKey('d')) await _prefs!.setDouble(e.key, (v['d'] as num).toDouble());
      if (v.containsKey('s')) await _prefs!.setString(e.key, v['s'] as String);
      if (v.containsKey('l')) await _prefs!.setStringList(e.key, (v['l'] as List).cast<String>());
    }
  }

  /// Holt den Spielstand vom Server, wenn er neuer ist als der auf dem Gerät
  /// oder wenn auf diesem Gerät zuletzt ein anderes Konto gespielt hat.
  Future<void> _pullSave() async {
    final c = cloud!;
    final remote = await c.loadSave();
    final sameUser = _prefs!.getString('_cloudUser') == c.uid;
    final localAt = sameUser ? (_prefs!.getInt('_savedAt') ?? 0) : -1;
    if (remote != null && remote.savedAt > localAt) {
      await _restore(remote.data);
      await _prefs!.setInt('_savedAt', remote.savedAt);
    } else if (remote == null && !sameUser && _prefs!.getString('_cloudUser') != null) {
      // Neues Konto auf einem Gerät, auf dem schon jemand gespielt hat: frisch anfangen.
      await _restore(const {});
    }
    await _prefs!.setString('_cloudUser', c.uid!);
  }

  void _scheduleSync() {
    if (cloud == null || _prefs == null || _applyingCloud) return;
    _syncTimer?.cancel();
    _syncTimer = Timer(const Duration(seconds: 3), () => unawaited(_pushSave()));
  }

  /// Spielstand und Profil auf den Server schreiben.
  Future<void> _pushSave() async {
    final c = cloud;
    if (c == null || c.uid == null) return;
    try {
      final at = DateTime.now().millisecondsSinceEpoch;
      await _prefs!.setInt('_savedAt', at);
      await c.storeSave(_snapshot(), at);
      await _pushProfile();
      cloudError = null;
    } catch (e) {
      cloudError = '$e';
    }
  }

  Future<void> _pushProfile() async {
    final p = await cloud!.storeProfile({
      'name': displayName == 'Du' ? 'Spieler' : displayName,
      'portrait': portraitId,
      'frame': frameId,
      'title_index': titles.indexWhere((t) => t.id == titleId).clamp(0, titles.length - 1),
      'tier': tier.name,
      'lp': myLp,
      'best_streak': bestStreak,
      'record': myRecord,
    });
    if (p.friendCode != friendCode) {
      friendCode = p.friendCode;
      await _prefs!.setString('friendCode', friendCode);
      _applyingCloud = true;
      super.notifyListeners();
      _applyingCloud = false;
    }
  }

  Future<void> _afterLoadSync() async {
    try {
      await _pushProfile();
      await refreshFriends();
    } catch (e) {
      cloudError = '$e';
    }
  }

  /// Echtes Profil eines Mitspielers. Ohne Netz oder Server null, dann bleibt die Karte bei dem, was bekannt ist.
  Future<CloudProfile?> playerProfile(String userId) async {
    try {
      return await cloud?.loadProfile(userId).timeout(const Duration(seconds: 8));
    } catch (_) {
      return null;
    }
  }

  /// Freundesliste vom Server laden.
  Future<void> refreshFriends() async {
    final c = cloud;
    if (c == null) return;
    final f = await c.loadFriends();
    _friendIds.clear();
    cloudProfiles.clear();
    for (final p in [...f.friends, ...f.incoming, ...f.outgoing]) {
      _friendIds[p.name] = p.id;
      cloudProfiles[p.name] = p;
    }
    friends = [for (final p in f.friends) p.name];
    friendIn = [for (final p in f.incoming) p.name];
    friendOut = [for (final p in f.outgoing) p.name];
    await _prefs?.setStringList('friends', friends);
    await _prefs?.setStringList('friendIn', friendIn);
    await _prefs?.setStringList('friendOut', friendOut);
    _applyingCloud = true;
    super.notifyListeners();
    _applyingCloud = false;
  }

  /// Gast-Konto mit E-Mail und Passwort sichern. Liefert eine Fehlermeldung oder null.
  Future<String?> secureAccount(String email, String password) async {
    // Vorher prüfen: Der Server speichert die E-Mail zuerst. Scheitert danach das Passwort, wäre das Konto
    // kein Gast-Konto mehr, aber niemand könnte sich damit anmelden.
    if (password.length < 6) return tr('Das Passwort braucht mindestens 6 Zeichen.', 'The password needs at least 6 characters.');
    try {
      await cloud!.secureAccount(email, password);
      notifyListeners();
      return null;
    } on AuthException catch (e) {
      return e.message;
    }
  }

  /// Mit einem gesicherten Konto anmelden und dessen Spielstand laden.
  Future<String?> signIn(String email, String password) async {
    try {
      await _pushSave(); // aktueller Stand des alten Kontos zuerst sichern
      await cloud!.signIn(email, password);
      await _pullSave();
      await _load();
      await _afterLoadSync();
      notifyListeners();
      return null;
    } on AuthException catch (e) {
      return e.message;
    }
  }

  /// Abmelden: Das Gerät startet mit einem neuen Gast-Konto.
  Future<void> signOut() async {
    await _pushSave();
    await cloud!.signOut();
    await _pullSave();
    await _load();
    await _afterLoadSync();
    notifyListeners();
  }

  Future<void> setPortrait(String id) async {
    portraitId = id;
    await _prefs?.setString('portrait', id);
    notifyListeners();
  }

  Future<void> setFrame(String id) async {
    frameId = id;
    await _prefs?.setString('frame', id);
    notifyListeners();
  }

  // ---------------- Matches ----------------

  String get seasonId => currentSeason().id;
  List<Match> get activeMatches => matches.where((m) => !m.settled).toList();

  /// Gerade laufende Matches. Höchstens [maxActiveMatches] gleichzeitig.
  int get runningMatches => matches.where((m) => !m.settled && !m.isOver()).length;

  bool get canStartMatch => runningMatches < maxActiveMatches;
  String get _limitText => tr('Maximale Anzahl an Matches erreicht', 'Maximum number of matches reached');

  /// Liga-Punkte der laufenden Saison inkl. Fondshaus-Startbonus.
  int get myLp => perks.seasonStartBonus + (seasonLp[seasonId] ?? 0);
  List<int> get myRecord => seasonRecord[seasonId] ?? [0, 0, 0];
  int get finishedThisSeason => myRecord.fold(0, (a, b) => a + b);

  /// Gegner-Depot eines Bots: fester Stil, nur erlaubte Anlageklassen, für jedes Match neu zusammengestellt.
  List<Holding> _botPortfolio(Player bot, DateTime start) => botPortfolio(bot.strategy!, unlocked, seed: botSeed('${bot.id}|${start.microsecondsSinceEpoch}'));

  Player get _meAsPlayer => Player(id: 'me', name: displayName, lp: myLp, tier: tier);

  List<Match> _seedMatches() {
    final now = DateTime.now();
    final r = Random(7);
    final mine = current.holdings;
    return [
      for (final (i, ago) in [(0, 18), (1, 11), (2, 5), (3, 31)]) // Stunden
        (() {
          final bot = makeBot(r, tier, 2500);
          final start = now.subtract(Duration(hours: ago));
          return Match(
            id: 'seed$i',
            opponent: bot.name,
            opponentIsBot: true,
            opponentMatches: bot.matchesPlayed,
            start: start,
            mine: mine,
            theirs: _botPortfolio(bot, start),
          );
        })(),
    ];
  }

  /// Anzahl 5-Minuten-Schritte seit Match-Start (höchstens bis Match-Ende).
  static int _steps(Match m, [DateTime? now]) {
    final t = now ?? DateTime.now();
    final until = t.isBefore(m.end) ? t : m.end;
    return max(0, Intraday.stepIndex(until) - Intraday.stepIndex(m.start));
  }

  AssetClass _cls(String s) => assetBySymbol(s).assetClass;

  /// Kurs eines Werts relativ zum Match-Start (1,0 = Startkurs) je 5-Minuten-Schritt.
  List<double> _rel(Match m, String sym, int n) => [for (final r in Intraday.path(sym, _cls(sym), m.start, n)) 1 + r];

  /// Depot-Abschnitt, der im Schritt [k] galt: (Bestände, Bargeld).
  (List<Holding>, double) _legAt(Match m, MatchDepot d, int k) {
    final t = m.start.add(Duration(minutes: k * Intraday.stepMinutes));
    for (final l in d.legs) {
      if (t.isBefore(l.until)) return (l.holdings, l.cash);
    }
    return (d.holdings, d.cash);
  }

  /// Eigene Wertentwicklung je 5 Minuten seit Start. Jeder Wert zählt erst ab seinem Kauf,
  /// Verluste und Gewinne bis zu einem Verkauf bleiben im Bargeld. Gebühren sind abgezogen.
  List<double> _myPath(Match m, int n) => _depotPath(m, MatchDepot(holdings: m.mine, cash: m.cash, fee: m.feesPaid / m.capital, legs: m.legs), n);

  /// Wertentwicklung eines Depots (meins oder das eines echten Gegners), für beide gleich gerechnet.
  List<double> _depotPath(Match m, MatchDepot d, int n) {
    final syms = {for (final l in d.legs) ...l.holdings.map((h) => h.symbol), ...d.holdings.map((h) => h.symbol)};
    final px = {for (final s in syms) s: _rel(m, s, n)};
    return [
      for (var k = 0; k <= n; k++)
        (() {
          final (h, cash) = _legAt(m, d, k);
          return cash + h.fold<double>(0, (a, x) => a + x.weight * px[x.symbol]![k]) - 1 - (k > 0 ? d.fee : 0);
        })(),
    ];
  }

  /// Verlauf über den Tag (ich, Gegner, Welt-ETF) je 5 Minuten seit Match-Start,
  /// aus den simulierten Tageskursen (logic/intraday.dart).
  (List<double>, List<double>, List<double>) matchPaths(Match m, [DateTime? now]) {
    final n = _steps(m, now);
    final theirs = m.isDuel ? _depotPath(m, m.theirDepot, n) : Intraday.portfolio(m.theirs, _cls, m.start, n);
    return (_myPath(m, n), theirs, Intraday.path(benchmarkSymbol, _cls(benchmarkSymbol), m.start, n));
  }

  Future<(double, double, double)> matchReturns(Match m) async {
    if (m.settled) return (m.finalMine!, m.finalTheirs!, m.finalBench!);
    final (a, b, c) = matchPaths(m);
    return (a.length == 1 ? 0 - m.feesPaid / m.capital : a.last, b.last, c.last);
  }

  /// Beitrag jeder eigenen Position zur Match-Rendite (nur die Zeit, in der sie gehalten wurde), absteigend sortiert.
  Future<List<(String, double)>> matchContributions(Match m) async {
    final n = _steps(m);
    final out = <String, double>{};
    var from = 0;
    final segs = [for (final l in m.legs) (l.holdings, (min(n * 1.0, l.until.difference(m.start).inMinutes / Intraday.stepMinutes)).floor()), (m.mine, n)];
    final px = <String, List<double>>{};
    for (final (h, to) in segs) {
      final b = to.clamp(from, n);
      for (final x in h) {
        final p = px.putIfAbsent(x.symbol, () => _rel(m, x.symbol, n));
        out[x.symbol] = (out[x.symbol] ?? 0) + x.weight * (p[b] - p[from]);
      }
      from = b;
    }
    return [for (final e in out.entries) (e.key, e.value)]..sort((a, b) => b.$2.compareTo(a.$2));
  }

  /// Noch nicht gezeigte Feiern, die älteste zuerst (siehe widgets/celebration.dart).
  final List<Celebration> celebrations = [];

  void dismissCelebration() {
    if (celebrations.isEmpty) return;
    celebrations.removeAt(0);
    notifyListeners();
  }

  /// So lange wird nach einem echten Gegner gesucht, danach kommt ein Bot.
  static const humanSearchTime = Duration(seconds: 15);

  /// Gegnersuche: Sobald ein Gegner gefunden ist, steht das Match und die Zeit läuft (siehe matchEnd),
  /// egal ob danach ein Depot gewählt wird. Bis dahin liegt alles als Bargeld im Depot (0 % Rendite).
  /// Erst echte Spieler über den Server (höchstens [humanSearchTime]), dann ein Bot mit ähnlicher Stärke.
  /// [cancelled]: Suche abgebrochen, dann entsteht kein Match (außer der Server hat im selben Moment gelost).
  /// Liefert den Gegner und die ID des neuen Matches oder einen Fehlertext, nach Abbruch nichts davon.
  Future<({Player? opponent, String? matchId, String? error})> findMatchOpponent({bool Function()? cancelled, Duration minSearch = Duration.zero}) async {
    if (!canStartMatch) return (opponent: null, matchId: null, error: _limitText);
    final min = Future<void>.delayed(minSearch);
    final duel = await _searchHuman(cancelled);
    if (minSearch > Duration.zero) await min;
    if (duel != null) {
      final i = matches.indexWhere((x) => x.id == duel);
      // Gegen den echten Gegner steht das Match schon, also kein Bot. Der nächste Abgleich holt es.
      if (i < 0) return (opponent: null, matchId: null, error: _duelLoadingText);
      final m = matches[i];
      return (opponent: Player(id: m.opponentId!, name: m.opponent, lp: (m.rival!['lp'] as num).toInt(), tier: tier), matchId: m.id, error: null);
    }
    if (cancelled?.call() ?? false) return (opponent: null, matchId: null, error: null);
    final opp = _groupOpponent() ?? findOpponent(_meAsPlayer, const []);
    final m = await _createMatch(opp, const []);
    return (opponent: opp, matchId: m.id, error: null);
  }

  String get _duelLoadingText => tr(
    'Ein echter Gegner ist gefunden, aber deine Verbindung hakt gerade. Das Match erscheint gleich in deiner Übersicht.',
    'A real opponent was found, but your connection is unstable. The match will show up in your overview shortly.',
  );

  /// Fragt den Server alle 1 bis 2 Sekunden nach einem echten Gegner. Liefert die ID des Matches oder null.
  /// Fehler beenden die Suche nicht: Echte Gegner gehen vor, ein Bot kommt erst nach [humanSearchTime].
  Future<String?> _searchHuman(bool Function()? cancelled) async {
    final s = duelService;
    if (s == null) return null;
    final id = newSearchId();
    var timeUp = false;
    final timer = Timer(humanSearchTime, () => timeUp = true);
    String? found;
    while (found == null && !timeUp && !(cancelled?.call() ?? false)) {
      try {
        found = await s.search(id, tier, myLp, matchCapital);
      } catch (_) {
        // Klappte die Anmeldung beim Start nicht, fehlt sie hier noch
        try {
          await cloud?.ensureSession().timeout(const Duration(seconds: 4));
        } catch (_) {}
      }
      if (found == null) await Future<void>.delayed(Duration(milliseconds: 1200 + Random().nextInt(600)));
    }
    timer.cancel();
    if (found == null) {
      try {
        found = await s.cancel(id);
      } catch (_) {}
    }
    if (found == null) return null;
    // Das Match steht auf dem Server. Klappt das Laden gerade nicht, holt es der nächste Abgleich.
    for (var i = 0; i < 4; i++) {
      if (i > 0) await Future<void>.delayed(const Duration(seconds: 1));
      if (await syncDuels(force: true) && matches.any((m) => m.id == found)) break;
    }
    return found;
  }

  // ---------------- Matches gegen echte Spieler ----------------

  Future<bool>? _duelSync;
  DateTime? _duelSyncAt;

  /// Beim letzten Abgleich laut Server beendet (oder dort nicht mehr vorhanden): darf abgerechnet werden.
  final Set<String> _duelsOver = {};

  /// Holt die Matches gegen echte Spieler vom Server: neue Zulosungen, Depot und Käufe des Gegners, Ende.
  /// Ohne [force] höchstens alle 15 Sekunden. Liefert true, wenn der Abgleich geklappt hat.
  Future<bool> syncDuels({bool force = false}) async {
    if (duelService == null) return false;
    if (_duelSync != null) {
      final ok = await _duelSync!;
      if (!force) return ok;
    }
    final last = _duelSyncAt;
    if (!force && last != null && DateTime.now().difference(last) < const Duration(seconds: 15)) return false;
    _duelSyncAt = DateTime.now();
    final run = _syncDuels(duelService!);
    _duelSync = run;
    try {
      return await run;
    } finally {
      _duelSync = null;
    }
  }

  Future<bool> _syncDuels(DuelService s) async {
    final List<ServerMatch> rows;
    final user = cloud?.uid;
    try {
      rows = await s.mine();
    } catch (_) {
      return false;
    }
    if (cloud?.uid != user) return false; // inzwischen ein anderes Konto
    var changed = false;
    for (final r in rows) {
      final i = matches.indexWhere((m) => m.id == r.id);
      if (i >= 0 && matches[i].settled) {
        unawaited(s.finish(r.id).then((_) {}, onError: (_) {}));
        continue;
      }
      if (r.isOver) _duelsOver.add(r.id);
      if (i < 0) {
        await _createMatch(
          Player(id: r.opponent.id, name: r.opponent.name, lp: r.opponent.lp, tier: tier),
          const [],
          server: r,
        );
        changed = true;
        continue;
      }
      final m = matches[i];
      // Eigene Käufe, die der Server beim Abruf noch nicht kannte, nicht zurückdrehen
      final own = r.mine.legs.length >= m.legs.length;
      matches[i] = m.copyWith(
        endsAt: r.end,
        mine: own ? r.mine.holdings : null,
        cashShare: own ? r.mine.cash : null,
        legs: own ? r.mine.legs : null,
        feesPaid: own ? r.mine.fee * m.capital : null,
        theirDepot: r.theirs,
        rival: r.opponent.toRow(),
      );
      changed = true;
    }
    final known = {for (final r in rows) r.id};
    for (final m in matches) {
      if (m.isDuel && !m.settled && m.isOver() && !known.contains(m.id)) _duelsOver.add(m.id);
    }
    if (changed) {
      await _saveMatches();
      notifyListeners();
    }
    return true;
  }

  /// Gegner aus der eigenen Liga-Gruppe: ein Bot mit ähnlichen Punkten (zufällig unter den fünf nächsten).
  Player? _groupOpponent() {
    final g = group;
    if (g == null || g.season != seasonId) return null;
    final bots = _groupBotsWithDuels(g, groupSize - 1);
    if (bots.isEmpty) return null;
    final me = myLp;
    final near = [...bots]..sort((a, b) => (a.lp - me).abs().compareTo((b.lp - me).abs()));
    final pick = near[Random().nextInt(min(5, near.length))];
    final b = pick.bot;
    return Player(id: b.id, name: b.name, lp: pick.lp, tier: tier, isBot: true, strategy: b.strategy, matchesPlayed: b.matchesPlayed);
  }

  /// Welthafen: offen, sobald einmal Liga Legendär erreicht wurde (auch nach einem Abstieg).
  bool get worldPortOpen => tier == Tier.legendary || seasonHistory.any((s) => s.tier == Tier.legendary);

  /// Getauschter LP-Bonus wartet auf das nächste Match.
  bool worldPortBooked = false;

  /// Tauscht Münzen gegen LP bei einem Sieg im nächsten Match. false, wenn zu, schon gebucht oder zu wenig Münzen.
  Future<bool> tradeAtWorldPort() async {
    if (!worldPortOpen || worldPortBooked || bricks < WorldPort.cost) return false;
    worldPortBooked = true;
    bricks -= WorldPort.cost;
    await _prefs?.setBool('worldPortBooked', true);
    await _prefs?.setInt('bricks', bricks);
    notifyListeners();
    return true;
  }

  /// Startet direkt ein Match mit fertigem Depot (Testlabor, „Im Match nutzen“).
  Future<String?> startMatch(List<Holding> holdings) async {
    if (!canStartMatch) return _limitText;
    await _createMatch(findOpponent(_meAsPlayer, const []), holdings);
    return null;
  }

  /// Depot-Wahl nach der Gegnersuche: kostenlos und nur einmal pro Match.
  /// Die Werte zählen erst ab jetzt, nicht rückwirkend ab dem Match-Start.
  Future<String?> setMatchDepot(String matchId, List<Holding> holdings) async {
    final i = matches.indexWhere((x) => x.id == matchId);
    if (i < 0 || matches[i].settled || matches[i].isOver()) return tr('Dieses Match ist schon beendet.', 'This match is already over.');
    final m = matches[i];
    if (!m.noDepot) return tr('Für dieses Match steht dein Depot schon.', 'Your portfolio for this match is already set.');
    try {
      await _changeDepot(
        m,
        mine: [for (final h in holdings) Holding(h.symbol, h.weight / _relNow(m, h.symbol))],
        cash: max(0.0, 1 - holdings.fold<double>(0, (a, h) => a + h.weight)),
      );
    } on DepotNotSaved {
      return depotNotSavedText;
    }
    return null;
  }

  String get depotNotSavedText =>
      tr('Keine Verbindung zum Server. Bitte versuch es gleich noch einmal.', 'No connection to the server. Please try again in a moment.');

  /// Neuer Depotstand ab jetzt. Gegen echte Spieler zählt er erst, wenn der Server ihn gespeichert hat
  /// (mit Serverzeit), sonst sähen beide Spieler verschiedene Ergebnisse. Wirft dann [DepotNotSaved].
  Future<void> _changeDepot(Match m, {required List<Holding> mine, required double cash, int freeUsed = 0, double fee = 0}) async {
    final feesPaid = m.feesPaid + fee;
    var at = DateTime.now();
    if (m.isDuel) {
      try {
        at = await duelService!.setDepot(m.id, m.legs.length, mine, cash, feesPaid / m.capital);
      } catch (_) {
        unawaited(syncDuels(force: true)); // vielleicht kam der Stand an und nur die Antwort nicht
        throw const DepotNotSaved();
      }
    }
    final i = matches.indexWhere((x) => x.id == m.id);
    // Hat ein Abgleich den neuen Stand schon mitgebracht, kommt er nicht doppelt dazu
    final synced = matches[i].legs.length > m.legs.length;
    matches[i] = matches[i].copyWith(
      mine: synced ? null : mine,
      cashShare: synced ? null : cash,
      legs: synced ? null : [...m.legs, MatchLeg(at, m.mine, m.cash)],
      freeOrdersLeft: m.freeOrdersLeft - freeUsed,
      feesPaid: feesPaid,
    );
    await _saveMatches();
    notifyListeners();
  }

  /// Legt ein Match an. [server]: Match gegen einen echten Spieler, das auf dem Server schon steht.
  Future<Match> _createMatch(Player opp, List<Holding> holdings, {ServerMatch? server}) async {
    final start = server?.start ?? DateTime.now();
    final capital = server?.myCapital ?? matchCapital;
    final m = Match(
      id: server?.id ?? 'm${start.microsecondsSinceEpoch}',
      opponent: opp.name,
      opponentId: opp.id,
      opponentIsBot: opp.isBot,
      opponentMatches: opp.matchesPlayed,
      start: start,
      endsAt: server?.end ?? matchEnd(start),
      capital: capital,
      mine: server?.mine.holdings ?? holdings,
      cashShare: server?.mine.cash,
      legs: server?.mine.legs ?? const [],
      feesPaid: (server?.mine.fee ?? 0) * capital,
      theirs: server?.theirs.holdings ?? _botPortfolio(opp, start),
      oppCapital: server?.theirCapital ?? matchCapital,
      theirCash: server?.theirs.cash ?? 0,
      theirFee: server?.theirs.fee ?? 0,
      theirLegs: server?.theirs.legs ?? const [],
      rival: server?.opponent.toRow(),
      portBonus: worldPortBooked ? WorldPort.bonus : 0,
      freeOrdersLeft: freeOrdersPerMatch + perks.extraFreeOrders + bonusOrders,
    );
    bonusOrders = 0;
    await _prefs?.setInt('bonusOrders', 0);
    worldPortBooked = false;
    await _prefs?.setBool('worldPortBooked', false);
    matches.insert(0, m);
    await _saveMatches();
    track('match-gestartet', 'Match gestartet');
    if (lifeMatches == 0 && matches.where((x) => !x.id.startsWith('seed') && !x.settled).length == 1) track('erstes-match', 'Erstes Match gestartet');
    notifyListeners();
    return m;
  }

  /// Aktueller Kurs eines Werts relativ zum Match-Start.
  double _relNow(Match m, String sym) {
    final n = _steps(m);
    return _rel(m, sym, n)[n];
  }

  /// Bargeld im Match in ganzen Euro.
  int matchCash(Match m) => (m.capital * m.cash).round().clamp(0, 1 << 30);

  /// Aktueller Wert einer Position im Match in ganzen Euro (mit Kursgewinnen oder -verlusten seit dem Kauf).
  int matchHeld(Match m, String sym) => m.mine.where((h) => h.symbol == sym).fold<double>(0, (a, h) => a + m.capital * h.weight * _relNow(m, sym)).round();

  /// Aktueller Depotwert im Match in Euro (Positionen plus Bargeld, ohne Gebühren).
  double matchValue(Match m) => m.capital * m.cash + m.mine.fold<double>(0, (a, h) => a + m.capital * h.weight * _relNow(m, h.symbol));

  /// Kaufen (+) oder Verkaufen (−) von [deltaEur] Euro zum aktuellen Kurs. Gibt die Kosten zurück (1 € Gebühr, außer bei Gratis-Orders, plus Spread).
  /// Die Rendite des gekauften Teils zählt erst ab jetzt; der bisherige Verlauf bleibt als Abschnitt gespeichert.
  Future<double> tradeMatch(Match m, String sym, int deltaEur) async {
    final cur = matchHeld(m, sym);
    final cash = matchCash(m);
    final next = (cur + deltaEur).clamp(0, cur + cash);
    final d = next - cur;
    if (d == 0) return 0;
    final plan = planRebalance(
      from: [Holding(sym, cur / m.capital)],
      to: [Holding(sym, next / m.capital)],
      value: m.capital,
      classOf: (s) => assetBySymbol(s).assetClass,
      freeLeft: m.freeOrdersLeft,
      discount: perks.feeDiscount,
    );
    final units = next / (m.capital * _relNow(m, sym));
    final h = [
      for (final x in m.mine)
        if (x.symbol != sym) x,
      if (next > 0) Holding(sym, units),
    ];
    await _changeDepot(m, mine: h, cash: max(0.0, m.cash - d / m.capital), freeUsed: plan.freeUsed, fee: plan.total);
    return plan.total;
  }

  /// Match-Auswertung, die beim nächsten Öffnen gezeigt wird (null: nichts Neues).
  MatchReport? matchReport;

  Future<void> dismissMatchReport() async {
    matchReport = null;
    await _prefs?.remove('matchReport');
    notifyListeners();
  }

  bool _settling = false;

  /// Läuft ein Match gerade ab, während die App offen ist? Dann gleich abrechnen.
  Future<void> settleIfDue() async {
    // Gegen echte Spieler: Käufe des Gegners etwa jede Minute nachladen
    final last = _duelSyncAt;
    if (matches.any((m) => m.isDuel && !m.settled) && (last == null || DateTime.now().difference(last) > const Duration(seconds: 55))) await syncDuels();
    if (matches.any((m) => !m.settled && m.isOver())) await settleMatches();
  }

  /// Rechnet beendete Matches ab: LP für die Saison, XP und Bausteine. Das Ergebnis kommt in die
  /// Liga-Tabelle (bei mir und beim Bot-Gegner) und in die Match-Auswertung. Erst danach wird eine
  /// vergangene Saison abgerechnet, damit Matches, die vor Sonntag Mitternacht endeten, noch zählen.
  Future<void> settleMatches() async {
    if (_settling) return;
    _settling = true;
    try {
      await _settleMatches();
    } finally {
      _settling = false;
    }
  }

  Future<void> _settleMatches() async {
    // Echte Duelle erst abrechnen, wenn der letzte Stand beider Depots vom Server da ist
    bool waiting(Match m) => m.isDuel && !_duelsOver.contains(m.id);
    if (matches.any((m) => !m.settled && m.isOver() && waiting(m))) await syncDuels();
    final due = [
      for (final m in matches)
        if (!m.settled && m.isOver() && !waiting(m)) m,
    ];
    final g = group;
    // Platz vorher und nachher nur, wenn alle Matches zur Saison der Gruppe gehören
    final sameSeason = g != null && due.every((m) => m.season.id == g.season);
    final before = sameSeason && due.isNotEmpty ? statusNow(live: false) : null;
    final entries = <ReportEntry>[];
    final finished = <String>[];
    for (final m in due.reversed) {
      // älteste zuerst (neue Matches stehen vorne in der Liste)
      final (me, opp, bench) = await matchReturns(m);
      final i = matches.indexWhere((x) => x.id == m.id); // ein Abgleich kann inzwischen ein Match eingefügt haben
      final sid = m.season.id;
      final bailout = (bailoutsUsed[sid] ?? 0) < perks.bailoutsPerSeason && me < opp - Lp.drawBand;
      final sc = scoreMatch(myReturn: me, oppReturn: opp, benchReturn: bench, perks: perks, streakBefore: winStreak, bailout: bailout, portBonus: m.portBonus);
      if (bailout) bailoutsUsed[sid] = (bailoutsUsed[sid] ?? 0) + 1;
      seasonLp[sid] = (seasonLp[sid] ?? 0) + sc.total;
      final rec = seasonRecord[sid] ?? [0, 0, 0];
      rec[sc.outcome.index]++;
      seasonRecord[sid] = rec;
      // Bot-Gegner aus der eigenen Gruppe: sein Ergebnis gegen mich kommt in seine Zeile der Tabelle
      if (m.opponentIsBot && g != null && g.season == sid) {
        final botId = m.opponentId ?? 'bot_${m.opponent}';
        final d = botDuelResult(myReturn: me, botReturn: opp, benchReturn: bench);
        final cur = (duels[g.id] ??= {})[botId] ?? const [0, 0, 0, 0];
        duels[g.id]![botId] = [for (var k = 0; k < 4; k++) cur[k] + d[k]];
      }
      winStreak = sc.outcome == MatchOutcome.win ? winStreak + 1 : 0;
      if (winStreak > bestStreak) bestStreak = winStreak;
      if (sc.outcome == MatchOutcome.win && bench < 0) {
        crisisWin = true;
        crisisCount++;
      }
      if (me > 0 && opp < 0 && bench < 0) {
        contrarianCount++;
        contrarianStreak++;
        if (contrarianStreak >= contrarianStreakNeeded) contrarianWin = true;
      } else {
        contrarianStreak = 0;
      }
      titanStreak = me > opp && me > bench ? titanStreak + 1 : 0;
      if (me > opp && me > bench) titanCount++;
      if (titanStreak >= titanStreakNeeded) titanWin = true;
      final leagueXp = (sc.xp * (100 + tier.xpBonus) / 100).round() - sc.xp;
      final expXp = experienceBonusXp(m.opponentMatches);
      var gain = sc.xp + leagueXp + expXp;
      final benchXp = me > bench ? MatchRewards.xpBench : 0;
      final xpLines = [
        ScoreLine(sc.lines.first.de, sc.lines.first.en, sc.xp - benchXp),
        if (benchXp > 0) const ScoreLine('Welt-ETF geschlagen', 'Beat the world ETF', MatchRewards.xpBench),
        if (leagueXp > 0) ScoreLine('${tier.name2('de')}-Liga +${tier.xpBonus} %', '${tier.name2('en')} league +${tier.xpBonus} %', leagueXp),
        if (expXp > 0) ScoreLine('Erfahrener Gegner', 'Experienced opponent', expXp),
      ];
      if (xpBoostLeft > 0) {
        xpLines.add(ScoreLine('XP-Boost ×2', 'XP boost ×2', gain));
        gain *= 2;
        xpBoostLeft--;
      }
      final xpBefore = xp;
      _gainXp(gain);
      final brickGain = sc.bricks;
      bricks += brickGain;
      matches[i] = m.copyWith(settledLp: sc.total, finalMine: me, finalTheirs: opp, finalBench: bench);
      lifeReturnSum += me;
      lifeMatches++;
      track('match-beendet', 'Match beendet');
      if (m.isDuel) finished.add(m.id);
      entries.add(
        ReportEntry(
          opponent: m.opponent,
          opponentIsBot: m.opponentIsBot,
          me: me,
          opp: opp,
          bench: bench,
          outcome: sc.outcome,
          lines: sc.lines,
          xp: gain,
          bricks: brickGain,
          xpLines: xpLines,
          xpBefore: xpBefore,
        ),
      );
    }
    if (entries.isNotEmpty) {
      // duels alter Gruppen aufräumen: nur die aktuelle Gruppe zählt noch
      duels.removeWhere((k, _) => k != g?.id);
      final after = before == null ? null : statusNow(live: false);
      final sid = sameSeason ? g.season : seasonId;
      final rep = MatchReport(
        matches: entries,
        tier: tier,
        rankBefore: before?.myRank,
        rankAfter: after?.myRank,
        size: after?.members.length,
        lpBefore: before?.me?.points ?? 0,
        lpAfter: after?.me?.points ?? (perks.seasonStartBonus + (seasonLp[sid] ?? 0)),
        finished: (seasonRecord[sid] ?? const [0, 0, 0]).fold(0, (a, b) => a + b),
      );
      matchReport = matchReport?.merge(rep) ?? rep;
      // nur die letzten 20 beendeten Matches behalten
      final done = matches.where((m) => m.settled).toList();
      if (done.length > 20) matches.removeWhere((m) => m.settled && done.indexOf(m) >= 20);
      await _saveMatches();
      await _prefs?.setString('seasonLp', jsonEncode(seasonLp));
      await _prefs?.setString('seasonRec', jsonEncode(seasonRecord));
      await _prefs?.setString('bailouts', jsonEncode(bailoutsUsed));
      await _prefs?.setString('duels', jsonEncode(duels));
      await _prefs?.setInt('winStreak', winStreak);
      await _prefs?.setInt('bestStreak', bestStreak);
      await _prefs?.setDouble('lifeRetSum', lifeReturnSum);
      await _prefs?.setInt('lifeMatches', lifeMatches);
      await _prefs?.setBool('crisisWin', crisisWin);
      await _prefs?.setInt('crisisCount', crisisCount);
      await _prefs?.setBool('contrarianWin', contrarianWin);
      await _prefs?.setInt('contrarianStreak', contrarianStreak);
      await _prefs?.setBool('titanWin', titanWin);
      await _prefs?.setInt('titanStreak', titanStreak);
      await _prefs?.setInt('contrarianCount', contrarianCount);
      await _prefs?.setInt('titanCount', titanCount);
      await _prefs?.setInt('xp', xp);
      await _prefs?.setInt('bricks', bricks);
    }
    for (final id in finished) {
      unawaited(duelService?.finish(id).then((_) {}, onError: (_) {})); // klappt es nicht, meldet es der nächste Abgleich
    }
    // Matches vom letzten Abend: Endstand noch an die alte Gruppe melden, bevor die neue Woche beginnt
    if (entries.isNotEmpty && g != null && g.season != seasonId) {
      final lp = perks.seasonStartBonus + (seasonLp[g.season] ?? 0);
      unawaited(league.report(g, lp, seasonRecord[g.season] ?? const [0, 0, 0]).then((_) {}, onError: (_) {}));
    }
    // Saisonende erst jetzt: die eben abgerechneten Matches zählen noch für die alte Woche
    final season = _prefs != null ? await _rollSeason() : null;
    if (season != null && (matchReport != null || (seasonRecord[season.season]?.any((x) => x > 0) ?? false))) {
      final base =
          matchReport ??
          MatchReport(matches: const [], tier: season.tier, lpBefore: season.lp, lpAfter: season.lp, finished: 0, rankAfter: season.rank, size: season.size);
      matchReport = base.withSeason(season);
    }
    if (matchReport != null && (entries.isNotEmpty || season != null)) {
      await _prefs?.setString('matchReport', jsonEncode(matchReport!.toJson()));
    }
    if (entries.isEmpty && season == null) return;
    notifyListeners();
    if (entries.isNotEmpty) unawaited(_reportLeague());
  }

  Future<void> _saveMatches() async => _prefs?.setString('matches', jsonEncode(matches.map((m) => m.toJson()).toList()));

  void _touchStreak() {
    final t = today;
    if (lastActiveDay == t) return;
    final y = _day(DateTime.now().subtract(const Duration(days: 1)));
    streak = lastActiveDay == y ? streak + 1 : 1;
    lastActiveDay = t;
    _gainXp(Xp.dailyLogin);
    _prefs?.setInt('bricks', bricks);
    _prefs?.setInt('streak', streak);
    _prefs?.setString('lastDay', t);
    _prefs?.setInt('xp', xp);
  }

  /// XP gutschreiben; jedes neu erreichte Level bringt seine Bausteine (siehe level_rewards.dart).
  /// Mit [pass] zählen sie auch für den Saison-Pass (alles außer Erfolgen).
  void _gainXp(int amount, {bool pass = true}) {
    final before = level;
    xp += amount;
    if (level > before && _prefs != null && !_loading) celebrations.add(Celebration.level(level, from: before));
    for (var l = before + 1; l <= level; l++) {
      bricks += levelBricks(l);
      switch (levelPerk(l)) {
        case LevelPerk.xpBoost:
          xpBoostLeft += xpBoostMatches;
        case LevelPerk.blueprint:
          blueprints++;
        case LevelPerk.orders:
          bonusOrders += bonusOrdersPerPerk;
        case null:
          break;
      }
    }
    _prefs?.setInt('xpBoost', xpBoostLeft);
    _prefs?.setInt('blueprints', blueprints);
    _prefs?.setInt('bonusOrders', bonusOrders);
    if (!pass) return;
    // Saison-Pass: neue Stufen geben ihre Belohnung sofort
    final got = passReceived;
    seasonXp[seasonId] = passXp + amount;
    for (final r in passRewards.where((r) => r.tier > got && r.tier <= passTier)) {
      switch (r.kind) {
        case PassKind.bricks:
          bricks += r.amount;
        case PassKind.orders:
          bonusOrders += r.amount;
        case PassKind.frame:
          passItems.add(r.key);
      }
    }
    _prefs?.setInt('bonusOrders', bonusOrders);
    passGot[seasonId] = passReceived;
    _prefs?.setString('passGot', jsonEncode(passGot));
    _prefs?.setString('seasonXp', jsonEncode(seasonXp));
    _prefs?.setStringList('passItems', passItems.toList());
  }

  /// Gibt true zurück, wenn dadurch ein neues Level erreicht wurde.
  Future<bool> addXp(int amount) async {
    final before = level;
    _gainXp(amount);
    await _prefs?.setInt('xp', xp);
    await _prefs?.setInt('bricks', bricks);
    notifyListeners();
    return level > before;
  }

  Future<void> completeMission(String id, int reward) async {
    final key = '$today:$id';
    if (doneMissions.contains(key)) return;
    final firstTime = !doneMissions.any((k) => k.endsWith(':$id'));
    doneMissions.add(key);
    await _prefs?.setStringList('missions', doneMissions.toList());
    if (firstTime) bricks += Bricks.mission; // Münzen nur beim ersten Mal, XP täglich
    await _prefs?.setInt('bricks', bricks);
    await addXp(reward);
  }

  bool missionDone(String id) => doneMissions.contains('$today:$id');

  Perks get perks => Perks(estate);

  /// Bonus-Münzen vom Containerschiff: höchstens so viele pro Tag, und jede braucht so viel Zeit im offenen Spiel.
  static const islandCoinsPerDay = 5;
  static const islandCoinEvery = Duration(minutes: 15);
  int get islandCoinsToday => _prefs?.getString('islandCoinDay') == today ? (_prefs?.getInt('islandCoins') ?? 0) : 0;

  /// Sekunden im offenen Spiel seit der letzten Schiffsmünze. Beim Schließen bleibt der Stand stehen.
  int get islandCoinSeconds => _prefs?.getInt('islandCoinSec') ?? 0;

  /// Über dem Schiff wartet eine Münze, bis sie eingesammelt ist.
  bool get islandCoinReady => islandCoinsToday < islandCoinsPerDay && islandCoinSeconds >= islandCoinEvery.inSeconds;

  /// Zählt Zeit im offenen Spiel für die nächste Schiffsmünze. Nach der letzten Münze des Tages ruht der Zähler bis morgen.
  Future<void> addPlayTime(Duration d) async {
    if (islandCoinReady || islandCoinsToday >= islandCoinsPerDay) return;
    await _prefs?.setInt('islandCoinSec', islandCoinSeconds + d.inSeconds);
    if (islandCoinReady) notifyListeners();
  }

  /// Bonus-Münze über dem Containerschiff eingesammelt. Liefert false, wenn gerade keine da ist.
  Future<bool> collectIslandCoin() async {
    if (!islandCoinReady) return false;
    final n = islandCoinsToday + 1;
    // Alles vor dem ersten await setzen, damit ein Doppeltipp nicht zweimal zählt
    final saved = [_prefs?.setInt('islandCoinSec', 0), _prefs?.setString('islandCoinDay', today), _prefs?.setInt('islandCoins', n)];
    for (final f in saved) {
      await f;
    }
    await addBricks(1);
    return true;
  }

  Future<void> addBricks(int n) async {
    bricks += n;
    await _prefs?.setInt('bricks', bricks);
    notifyListeners();
  }

  /// Kosten des nächsten Ausbaus, mit Bauplan zum halben Preis.
  int costFor(Building b) {
    final c = upgradeCost(b, estate[b.id] ?? 0);
    return blueprints > 0 ? (c / 2).ceil() : c;
  }

  /// Baut oder erweitert ein Gebäude. false, wenn zu wenig Bausteine oder Maximalstufe.
  Future<bool> upgrade(String id) async {
    final b = buildingById(id);
    final lv = estate[id] ?? 0;
    if (lv >= maxBuildingLevel || level < b.levelReq) return false;
    final cost = costFor(b);
    if (bricks < cost) return false;
    bricks -= cost;
    if (blueprints > 0) {
      blueprints--;
      await _prefs?.setInt('blueprints', blueprints);
    }
    estate[id] = lv + 1;
    await _prefs?.setInt('bricks', bricks);
    await _prefs?.setString('estate', jsonEncode(estate));
    notifyListeners();
    return true;
  }

  Future<void> markLesson(String id) async {
    if (readLessons.add(id)) {
      await _prefs?.setStringList('lessons', readLessons.toList());
      bricks += Bricks.lesson;
      await _prefs?.setInt('bricks', bricks);
      await addXp((Xp.lesson * (1 + perks.lessonXpBonus)).round());
    }
  }

  // ---------------- Freunde ----------------

  bool isFriend(String name) => friends.contains(name);
  bool isRequested(String name) => friendOut.contains(name);

  Future<void> _saveFriends() async {
    await _prefs?.setStringList('friends', friends);
    await _prefs?.setStringList('friendIn', friendIn);
    await _prefs?.setStringList('friendOut', friendOut);
    notifyListeners();
  }

  /// Anfrage senden. Liegt schon eine Anfrage dieser Person vor, seid ihr direkt befreundet.
  /// Ergebnis: 'sent', 'friends', 'already', 'self' oder 'empty'.
  Future<String> sendFriendRequest(String raw) async {
    final name = raw.trim();
    if (name.isEmpty) return 'empty';
    if (cloud != null) {
      final String r;
      try {
        r = await cloud!.sendFriendRequest(name);
      } catch (e) {
        cloudError = '$e';
        return 'error';
      }
      // Die Anfrage ist raus. Klappt nur das Nachladen der Liste nicht, ist das kein Fehler beim Senden.
      try {
        await refreshFriends();
      } catch (e) {
        cloudError = '$e';
      }
      return r;
    }
    if (name == displayName || name.toUpperCase() == friendCode) return 'self';
    if (friends.contains(name) || friendOut.contains(name)) return 'already';
    if (friendIn.remove(name)) {
      friends.add(name);
      await _saveFriends();
      return 'friends';
    }
    friendOut.add(name);
    await _saveFriends();
    return 'sent';
  }

  Future<void> acceptFriend(String name) async {
    if (cloud != null && _friendIds[name] != null) {
      await cloud!.acceptFriend(_friendIds[name]!);
      return refreshFriends();
    }
    if (!friendIn.remove(name)) return;
    if (!friends.contains(name)) friends.add(name);
    await _saveFriends();
  }

  Future<void> declineFriend(String name) async {
    if (cloud != null && _friendIds[name] != null) {
      await cloud!.removeFriendship(_friendIds[name]!);
      return refreshFriends();
    }
    friendIn.remove(name);
    await _saveFriends();
  }

  Future<void> cancelFriendRequest(String name) async {
    if (cloud != null && _friendIds[name] != null) {
      await cloud!.removeFriendship(_friendIds[name]!);
      return refreshFriends();
    }
    friendOut.remove(name);
    await _saveFriends();
  }

  Future<void> removeFriend(String name) async {
    if (cloud != null && _friendIds[name] != null) {
      await cloud!.removeFriendship(_friendIds[name]!);
      return refreshFriends();
    }
    friends.remove(name);
    await _saveFriends();
  }

  Future<void> setName(String n) async {
    displayName = n.trim().isEmpty ? displayName : n.trim();
    await _prefs?.setString('name', displayName);
    notifyListeners();
  }

  Future<void> setTitle(String id) async {
    titleId = id;
    await _prefs?.setString('title', id);
    notifyListeners();
  }

  Future<void> setTier(Tier t, {int coins = 0}) async {
    if (t.index > tier.index) celebrations.add(Celebration.promotion(t, bricks: coins));
    tier = t;
    await _prefs?.setString('tier', t.name);
    notifyListeners();
  }

  UserIndex get current => indices.first;

  Future<void> saveIndex(UserIndex idx) async {
    final i = indices.indexWhere((e) => e.id == idx.id);
    if (i >= 0) {
      indices[i] = idx;
    } else {
      indices.insert(0, idx);
    }
    await _prefs?.setString('indices', jsonEncode(indices.map((e) => e.toJson()).toList()));
    notifyListeners();
  }

  Future<void> deleteIndex(String id) async {
    if (indices.length <= 1) return;
    indices.removeWhere((e) => e.id == id);
    await _prefs?.setString('indices', jsonEncode(indices.map((e) => e.toJson()).toList()));
    notifyListeners();
  }

  Future<void> setAccent(Accent a) async {
    accent = a;
    await _prefs?.setString('accent', a.name);
    notifyListeners();
  }

  Future<void> setMusic(bool v) async {
    music = v;
    await _prefs?.setBool('music', v);
    await Music.instance.setEnabled(v);
    notifyListeners();
  }

  Future<void> setDark(bool v) async {
    dark = v;
    await _prefs?.setBool('dark', v);
    notifyListeners();
  }

  Future<void> setLang(String l) async {
    lang = l;
    setNumberLocale(l);
    await _prefs?.setString('lang', l);
    notifyListeners();
  }

  Future<void> deleteLocalData() async {
    await _prefs?.clear();
    indices = [_starter];
    disclaimerAccepted = false;
    introDone = false;
    riskScore = null;
    notifyListeners();
  }

  Future<void> finishIntro() async {
    introDone = true;
    await _prefs?.setBool('introDone', true);
    track('intro-fertig', 'Einführung abgeschlossen');
    notifyListeners();
  }

  Future<void> acceptDisclaimer() async {
    disclaimerAccepted = true;
    await _prefs?.setBool('disclaimer', true);
    notifyListeners();
  }

  Future<void> setRisk(int score) async {
    riskScore = score;
    await _prefs?.setInt('risk', score);
    notifyListeners();
  }
}

/// Einfacher Zugriff auf den App-Zustand im Widget-Baum.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);
  static AppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

extension TrX on BuildContext {
  AppState get app => AppScope.of(this);
  String tr(String de, String en) => AppScope.of(this).tr(de, en);
}
