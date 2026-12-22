import 'package:flutter/material.dart';

import '../logic/cosmetics.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../legal.dart';
import '../widgets/profile_avatar.dart';
import 'account.dart';

/// Nach dem Hinweis beim ersten Start: Spielername, Profilbild und eine kurze Erklärung in vier Seiten.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final _pages = PageController();
  final _name = TextEditingController();
  final _mail = TextEditingController();
  final _pw = TextEditingController();
  int _page = 0;
  bool _busy = false;
  String? _accountMsg;

  bool get _accountStep => hasBackend && !isPortal;
  int get _count => _accountStep ? 5 : 4;

  bool get _nameOk => _name.text.trim().length >= 2;

  @override
  void dispose() {
    _pages.dispose();
    _name.dispose();
    _mail.dispose();
    _pw.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    final app = context.app;
    if (_page == 0) {
      if (!_nameOk) return;
      await app.setName(_name.text);
    }
    if (_page == _count - 1) {
      await app.finishIntro();
      return;
    }
    await _pages.nextPage(duration: const Duration(milliseconds: 280), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final last = _page == _count - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: Row(
                children: [
                  for (var i = 0; i < _count; i++)
                    Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        height: 4,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(color: i <= _page ? p.acc : p.line, borderRadius: BorderRadius.circular(2)),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pages,
                physics: _nameOk ? null : const NeverScrollableScrollPhysics(),
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  _profilePage(context),
                  if (_accountStep) _accountPage(context),
                  _explain(
                    context,
                    icon: Icons.sports_mma_outlined,
                    title: app.tr('Matches: 1 gegen 1', 'Matches: 1 vs 1'),
                    points: [
                      app.tr(
                        'Du trittst gegen einen anderen Spieler an. Jeder startet mit 10.000 € Startkapital.',
                        'You face another player. Each starts with €10,000 starting capital.',
                      ),
                      app.tr(
                        'Stell dein Depot aus ETFs und Aktien zusammen. Weitere Anlageklassen kommen mit höheren Ligen. Alles ist simuliert, es geht nie um echtes Geld.',
                        'Build your portfolio from ETFs and stocks. More asset classes come with higher leagues. Everything is simulated, no real money is ever involved.',
                      ),
                      app.tr(
                        'Nach 24 Stunden (oder wenn die Liga endet) gewinnt, wer mehr Rendite gemacht hat. Schlägst du auch den Welt-ETF, gibt es einen Bonus.',
                        'After 24 hours (or when the league ends), the higher return wins. Beat the world ETF too for a bonus.',
                      ),
                      app.tr('Bis zu 5 Matches laufen gleichzeitig. Handeln kannst du jederzeit.', 'Up to 5 matches run at once. You can trade any time.'),
                    ],
                  ),
                  _explain(
                    context,
                    icon: Icons.emoji_events_outlined,
                    title: app.tr('Liga-Punkte und Saisons', 'League points and seasons'),
                    points: [
                      app.tr(
                        'Siege bringen Liga-Punkte (LP), Niederlagen kosten welche, aber weniger.',
                        'Wins earn league points (LP); losses cost some, but less.',
                      ),
                      app.tr('Jeden Montag startet eine neue Saison in Gruppen zu 20 Spielern.', 'Every Monday a new season starts in groups of 20 players.'),
                      app.tr(
                        'Die Besten steigen auf: von Bronze bis Legendär. Höhere Ligen schalten neue Anlageklassen frei.',
                        'The best move up, from Bronze to Legendary. Higher leagues unlock new asset classes.',
                      ),
                      app.tr(
                        'Mit XP steigst du im Rang und bekommst Titel, Profilbilder und Rahmen.',
                        'XP raises your rank and earns titles, avatars and frames.',
                      ),
                    ],
                  ),
                  _explain(
                    context,
                    icon: Icons.cottage_outlined,
                    title: app.tr('Deine Insel', 'Your island'),
                    points: [
                      app.tr(
                        'Siege, Level und Saisons bringen Münzen. Damit baust du Gebäude auf deiner Insel.',
                        'Wins, levels and seasons earn coins. Use them to build on your island.',
                      ),
                      app.tr(
                        'Gebäude geben dir Vorteile: weniger Gebühren, mehr Punkte für Siege, Schutz bei Niederlagen.',
                        'Buildings give you perks: lower fees, more points for wins, protection from losses.',
                      ),
                      app.tr(
                        'Tipp: Unter „Matches“ startest du dein erstes Duell. Das „i“ oben erklärt die Punkte jederzeit.',
                        'Tip: start your first duel under “Matches”. The “i” at the top explains the points any time.',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
              child: Row(
                children: [
                  if (_page > 0)
                    TextButton(
                      onPressed: () => _pages.previousPage(duration: const Duration(milliseconds: 280), curve: Curves.easeOutCubic),
                      child: Text(app.tr('Zurück', 'Back')),
                    ),
                  const Spacer(),
                  FilledButton(
                    key: const Key('welcomeNext'),
                    style: FilledButton.styleFrom(minimumSize: const Size(140, 52)),
                    onPressed: _page == 0 && !_nameOk ? null : _next,
                    child: Text(last ? app.tr('Los geht\'s', 'Let\'s go') : app.tr('Weiter', 'Next')),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _profilePage(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final open = portraits.where(app.isPortraitUnlocked).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      children: [
        Text(
          app.tr('Willkommen bei Inventare!', 'Welcome to Inventare!'),
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: p.acc),
        ),
        const SizedBox(height: 6),
        Text(
          app.tr('Richte zuerst dein Profil ein. So sehen dich andere Spieler.', 'First set up your profile. This is how other players see you.'),
          style: TextStyle(color: p.sub),
        ),
        const SizedBox(height: 24),
        Center(
          child: ProfileAvatar(portrait: app.portrait, frame: app.frame, size: 120, lang: app.lang),
        ),
        const SizedBox(height: 20),
        TextField(
          key: const Key('welcomeName'),
          controller: _name,
          maxLength: 20,
          textInputAction: TextInputAction.next,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _next(),
          decoration: InputDecoration(
            labelText: app.tr('Dein Spielername', 'Your player name'),
            helperText: app.tr('Mind. 2 Zeichen, später änderbar', 'At least 2 characters, can be changed later'),
          ),
        ),
        const SizedBox(height: 16),
        Text(app.tr('Profilbild', 'Avatar'), style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final pt in open)
              GestureDetector(
                onTap: () => app.setPortrait(pt.id),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: app.portraitId == pt.id ? p.acc : Colors.transparent, width: 2),
                  ),
                  child: ProfileAvatar(portrait: pt, frame: frames.first, size: 64, lang: app.lang),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          app.tr('Weitere Profilbilder und Rahmen schaltest du im Spiel frei.', 'You unlock more avatars and frames as you play.'),
          style: TextStyle(color: p.sub, fontSize: 12),
        ),
        if (isPortal) ...[
          const SizedBox(height: 16),
          Text(
            app.tr(
              'Inventare ist eine Simulation zum Lernen und Spielen. Es wird kein echtes Geld angelegt, und nichts im Spiel ist eine Anlageberatung.',
              'Inventare is a simulation for learning and fun. No real money is invested, and nothing in the game is investment advice.',
            ),
            style: TextStyle(color: p.sub, fontSize: 11),
          ),
        ],
        if (_accountStep) ...[
          const SizedBox(height: 20),
          Center(
            child: TextButton(
              key: const Key('welcomeSignIn'),
              onPressed: () async {
                final r = await askCredentials(context, title: app.tr('Anmelden', 'Sign in'), button: app.tr('Anmelden', 'Sign in'));
                if (r == null || !context.mounted) return;
                final err = await app.signIn(r.$1, r.$2);
                if (!context.mounted) return;
                if (err != null) {
                  showAccountResult(context, err, '');
                } else {
                  await app.finishIntro();
                }
              },
              child: Text(app.tr('Du hast schon ein Konto? Anmelden', 'Already have an account? Sign in')),
            ),
          ),
        ],
      ],
    );
  }

  Widget _accountPage(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final secured = !app.isGuest;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(18)),
            child: Icon(Icons.lock_person_outlined, color: p.acc, size: 34),
          ),
        ),
        const SizedBox(height: 20),
        Text(app.tr('Konto erstellen', 'Create account'), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        Text(
          app.tr(
            'Mit E-Mail und Passwort bleibt dein Fortschritt sicher, und du spielst auf jedem Gerät weiter. Du kannst das auch später in den Einstellungen machen.',
            'With email and password your progress stays safe and you can play on any device. You can also do this later in the settings.',
          ),
          style: TextStyle(color: p.sub, height: 1.4),
        ),
        const SizedBox(height: 20),
        if (secured)
          Row(
            children: [
              Icon(Icons.check_circle, color: p.up),
              const SizedBox(width: 8),
              Expanded(child: Text(app.tr('Konto erstellt: ${app.accountEmail}', 'Account created: ${app.accountEmail}'))),
            ],
          )
        else ...[
          TextField(
            key: const Key('welcomeMail'),
            controller: _mail,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(labelText: app.tr('E-Mail', 'Email')),
          ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('welcomePassword'),
            controller: _pw,
            obscureText: true,
            autofillHints: const [AutofillHints.newPassword],
            decoration: InputDecoration(labelText: app.tr('Passwort (mind. 6 Zeichen)', 'Password (at least 6 characters)')),
          ),
          const SizedBox(height: 14),
          FilledButton(
            key: const Key('welcomeCreate'),
            onPressed: _busy
                ? null
                : () async {
                    setState(() {
                      _busy = true;
                      _accountMsg = null;
                    });
                    final err = await app.secureAccount(_mail.text, _pw.text);
                    if (!mounted) return;
                    setState(() {
                      _busy = false;
                      _accountMsg = err;
                    });
                    if (err == null) await _next();
                  },
            child: Text(app.tr('Konto erstellen', 'Create account')),
          ),
          if (_accountMsg != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(_accountMsg!, style: TextStyle(color: p.down)),
            ),
          const SizedBox(height: 6),
          Text(
            app.tr('Oder unten auf „Weiter“: Dann spielst du erst mal als Gast.', 'Or tap “Next” below to play as a guest for now.'),
            style: TextStyle(color: p.sub, fontSize: 12),
          ),
        ],
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => openPrivacyPolicy(app.lang),
            child: Text(app.tr('Datenschutzerklärung', 'Privacy policy')),
          ),
        ),
      ],
    );
  }

  Widget _explain(BuildContext context, {required IconData icon, required String title, required List<String> points}) {
    final p = context.pal;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(18)),
            child: Icon(icon, color: p.acc, size: 34),
          ),
        ),
        const SizedBox(height: 20),
        Text(title, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
        const SizedBox(height: 20),
        for (final t in points)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 7),
                  child: Icon(Icons.circle, size: 8, color: p.acc),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(t, style: const TextStyle(fontSize: 16, height: 1.4))),
              ],
            ),
          ),
      ],
    );
  }
}
