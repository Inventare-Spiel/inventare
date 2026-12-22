import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../install/install.dart';
import '../screens/account.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'common.dart';

const gameUrl = 'https://inventare-spiel.github.io/inventare/';

Widget _appIcon(double size) => ClipRRect(
  borderRadius: BorderRadius.circular(size * .23),
  child: Image.asset('assets/icon/app.png', width: size, height: size),
);

/// Profil: das Spiel wie eine App auf den Startbildschirm legen.
/// Unsichtbar, wenn es schon als App läuft, am Computer und auf Spieleportalen.
class InstallCard extends StatefulWidget {
  /// Für Tests: Umgebung und Installationsdialog vorgeben.
  final String Function() place;
  final Future<String> Function() prompt;
  const InstallCard({super.key, this.place = installPlace, this.prompt = promptInstall});

  @override
  State<InstallCard> createState() => _InstallCardState();
}

class _InstallCardState extends State<InstallCard> {
  Future<void> _open(String place) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: context.pal.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => InstallSheet(place: place, prompt: widget.prompt),
    );
    if (mounted) setState(() {}); // nach dem Hinzufügen verschwindet die Karte
  }

  @override
  Widget build(BuildContext context) {
    final place = isPortal ? 'none' : widget.place();
    if (place == 'none') return const SizedBox.shrink();
    final app = context.app;
    final p = context.pal;
    return AppCard(
      key: const Key('installCard'),
      onTap: () => _open(place),
      child: Row(
        children: [
          _appIcon(46),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(app.tr('Als App aufs Handy', 'Get it as an app'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                Text(app.tr('Direkt vom Startbildschirm spielen', 'Play straight from your home screen'), style: TextStyle(color: p.sub, fontSize: 12.5)),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: p.sub),
        ],
      ),
    );
  }
}

/// Anleitung passend zum Handy. Auf dem iPhone hat die App einen eigenen, leeren Speicher,
/// deshalb sollen Gäste dort zuerst ihr Konto sichern.
class InstallSheet extends StatefulWidget {
  final String place;
  final Future<String> Function() prompt;
  const InstallSheet({super.key, required this.place, required this.prompt});

  @override
  State<InstallSheet> createState() => _InstallSheetState();
}

class _InstallSheetState extends State<InstallSheet> {
  bool _manual = false; // Android ohne Installationsdialog: Weg über das Browser-Menü
  bool _skipSave = false;
  bool _busy = false;
  bool? _copied;
  String? _error;

  Future<void> _install() async {
    setState(() => _busy = true);
    final r = await widget.prompt();
    if (!mounted) return;
    if (r == 'accepted') return Navigator.pop(context);
    setState(() {
      _busy = false;
      _manual = r == 'unavailable';
    });
  }

  Future<void> _secure() async {
    final app = context.app;
    final title = app.tr('Konto sichern', 'Secure account');
    final r = await askCredentials(context, title: title, button: app.tr('Sichern', 'Secure'));
    if (r == null || !mounted) return;
    setState(() => _busy = true);
    final err = await app.secureAccount(r.$1, r.$2);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = err;
    });
  }

  Future<void> _copy() async {
    var ok = true;
    try {
      await Clipboard.setData(const ClipboardData(text: gameUrl));
    } catch (_) {
      ok = false; // manche App-Fenster verbieten das Kopieren, dann steht der Link zum Markieren da
    }
    if (mounted) setState(() => _copied = ok);
  }

  Widget _button(String text, IconData icon, VoidCallback onTap, String key) => FilledButton.icon(
    key: Key(key),
    style: FilledButton.styleFrom(minimumSize: const Size(0, 50)),
    onPressed: _busy ? null : onTap,
    icon: Icon(icon, size: 20),
    label: Text(text),
  );

  Widget _step(int n, String text, IconData icon) {
    final p = context.pal;
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          CircleAvatar(
            radius: 13,
            backgroundColor: p.acc,
            child: Text(
              '$n',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: p.onAcc),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, height: 1.25)),
          ),
          const SizedBox(width: 8),
          Icon(icon, size: 25, color: p.acc),
        ],
      ),
    );
  }

  List<Widget> _steps(List<(String, IconData)> steps) => [for (final (i, s) in steps.indexed) _step(i + 1, s.$1, s.$2)];

  (String, String, List<Widget>) _android(AppState app) {
    final title = app.tr('Inventare als App', 'Inventare as an app');
    final close = TextButton(onPressed: () => Navigator.pop(context), child: Text(app.tr('Später', 'Later')));
    if (!_manual) {
      return (
        title,
        app.tr(
          'Mit eigenem Symbol und ohne Adressleiste. Dein Spielstand bleibt, wie er ist.',
          'With its own icon and no address bar. Your progress stays as it is.',
        ),
        [
          _button(app.tr('Zum Startbildschirm hinzufügen', 'Add to home screen'), Icons.add_to_home_screen, _install, 'installAdd'),
          const SizedBox(height: 4),
          close,
        ],
      );
    }
    return (
      title,
      app.tr('So geht es in deinem Browser. Dein Spielstand bleibt, wie er ist.', 'Here is how to do it in your browser. Your progress stays as it is.'),
      [
        ..._steps([
          (app.tr('Öffne das Menü des Browsers, meist drei Punkte', 'Open the browser menu, usually three dots'), Icons.more_vert),
          (
            app.tr('Wähle „Zum Startbildschirm hinzufügen“ oder „App installieren“', 'Choose “Add to home screen” or “Install app”'),
            Icons.add_to_home_screen,
          ),
        ]),
        const SizedBox(height: 4),
        _button(app.tr('Verstanden', 'Got it'), Icons.check, () => Navigator.pop(context), 'installDone'),
      ],
    );
  }

  (String, String, List<Widget>) _iphone(AppState app) {
    final hasAccounts = app.cloud != null;
    if (hasAccounts && app.isGuest && !_skipSave) {
      const warn = Color(0xFFFFB020);
      return (
        app.tr('Erst Spielstand sichern', 'Save your progress first'),
        app.tr(
          'Auf dem iPhone startet die App mit einem leeren Spielstand. Sichere dein Konto mit E-Mail und Passwort und melde dich danach in der App an. Dann ist alles wieder da.',
          'On iPhone the app starts with empty progress. Secure your account with email and password, then sign in inside the app. Everything will be back.',
        ),
        [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: warn.withValues(alpha: .14),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: warn.withValues(alpha: .6)),
            ),
            child: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: warn),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    app.tr('Ohne Sichern beginnst du in der App von vorn, bei null.', 'Without this you start from zero in the app.'),
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _button(app.tr('Konto sichern', 'Secure account'), Icons.lock_outline, _secure, 'installSecure'),
          const SizedBox(height: 4),
          TextButton(
            key: const Key('installSkip'),
            onPressed: _busy ? null : () => setState(() => _skipSave = true),
            child: Text(app.tr('Ohne Spielstand weiter', 'Continue without progress')),
          ),
        ],
      );
    }
    final safari = widget.place == 'safari';
    final signIn = hasAccounts && !app.isGuest;
    return (
      app.tr('In ${signIn ? 4 : 3} Schritten zur App', '${signIn ? 4 : 3} steps to the app'),
      safari ? app.tr('So geht es in Safari:', 'Here is how in Safari:') : app.tr('So geht es:', 'Here is how:'),
      [
        ..._steps([
          (
            safari
                ? app.tr('Tippe auf „Teilen“, bei neueren iPhones zuerst auf die drei Punkte', 'Tap “Share”, on newer iPhones tap the three dots first')
                : app.tr('Tippe auf „Teilen“ in der Adressleiste oder im Menü', 'Tap “Share” in the address bar or menu'),
            Icons.ios_share,
          ),
          (app.tr('Wähle „Zu Home-Bildschirm hinzufügen“', 'Choose “Add to Home Screen”'), Icons.add_box_outlined),
          (
            app.tr('Lass „Als Web-App öffnen“ an und tippe auf „Hinzufügen“', 'Leave “Open as Web App” on and tap “Add”'),
            Icons.check_circle_outline,
          ),
          if (signIn) (app.tr('Öffne die App und melde dich mit deiner E-Mail an', 'Open the app and sign in with your email'), Icons.login),
        ]),
        const SizedBox(height: 4),
        _button(app.tr('Verstanden', 'Got it'), Icons.check, () => Navigator.pop(context), 'installDone'),
      ],
    );
  }

  (String, String, List<Widget>) _inApp(AppState app) {
    final guest = app.cloud != null && app.isGuest;
    return (
      app.tr('Erst im Browser öffnen', 'Open it in your browser first'),
      app.tr(
        'TikTok, Instagram und andere Apps öffnen das Spiel in einem eigenen Fenster. Von dort geht es nicht auf den Startbildschirm.',
        'TikTok, Instagram and other apps open the game in their own window. It cannot be added to the home screen from there.',
      ),
      [
        ..._steps([
          if (guest) (app.tr('Sichere dein Konto, falls du schon gespielt hast', 'Secure your account if you have already played'), Icons.lock_outline),
          (app.tr('Kopiere den Link und öffne ihn in Safari oder Chrome', 'Copy the link and open it in Safari or Chrome'), Icons.open_in_browser),
          (
            app.tr('Melde dich dort an und öffne wieder diesen Punkt im Profil', 'Sign in there and open this item in your profile again'),
            Icons.person_outline,
          ),
        ]),
        const SizedBox(height: 4),
        _button(
          _copied == true ? app.tr('Link kopiert', 'Link copied') : app.tr('Link kopieren', 'Copy link'),
          _copied == true ? Icons.check : Icons.copy,
          _copy,
          'installCopy',
        ),
        if (_copied == false)
          const Padding(
            padding: EdgeInsets.only(top: 10),
            child: SelectableText(gameUrl, textAlign: TextAlign.center),
          ),
        if (guest) ...[
          const SizedBox(height: 4),
          TextButton(key: const Key('installSecure'), onPressed: _busy ? null : _secure, child: Text(app.tr('Konto sichern', 'Secure account'))),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final (title, text, body) = switch (widget.place) {
      'android' => _android(app),
      'inapp' => _inApp(app),
      _ => _iphone(app),
    };
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _appIcon(54),
              const SizedBox(width: 14),
              Expanded(
                child: Text(title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, height: 1.15)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(text, style: TextStyle(fontSize: 14.5, height: 1.4, color: p.sub)),
          const SizedBox(height: 14),
          ...body,
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: p.down)),
            ),
        ],
      ),
    );
  }
}
