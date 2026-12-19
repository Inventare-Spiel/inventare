import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Fragt E-Mail und Passwort ab.
Future<(String, String)?> askCredentials(BuildContext context, {required String title, required String button, String? hint}) {
  final app = context.app;
  final mail = TextEditingController(), pw = TextEditingController();
  return showDialog<(String, String)>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hint != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(hint, style: const TextStyle(fontSize: 13)),
            ),
          TextField(
            key: const Key('accountMail'),
            controller: mail,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(labelText: app.tr('E-Mail', 'Email')),
          ),
          TextField(
            key: const Key('accountPassword'),
            controller: pw,
            obscureText: true,
            autofillHints: const [AutofillHints.password],
            decoration: InputDecoration(labelText: app.tr('Passwort (mind. 6 Zeichen)', 'Password (at least 6 characters)')),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(app.tr('Abbrechen', 'Cancel'))),
        FilledButton(onPressed: () => Navigator.pop(ctx, (mail.text, pw.text)), child: Text(button)),
      ],
    ),
  );
}

void showAccountResult(BuildContext context, String? error, String ok) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error ?? ok)));
}

/// Konto in den Einstellungen: Gast-Konto sichern, auf anderem Gerät anmelden, abmelden.
class AccountCard extends StatelessWidget {
  const AccountCard({super.key});

  Future<(String, String)?> _ask(BuildContext context, {required String title, required String button, String? hint}) =>
      askCredentials(context, title: title, button: button, hint: hint);

  void _show(BuildContext context, String? error, String ok) => showAccountResult(context, error, ok);

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final guest = app.isGuest;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(app.tr('Konto', 'Account'), style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text(
            guest
                ? app.tr(
                    'Du spielst als Gast. Dein Fortschritt wird online gespeichert. Sichere dein Konto mit E-Mail und Passwort, um auf anderen Geräten weiterzuspielen.',
                    'You are playing as a guest. Your progress is saved online. Secure your account with email and password to continue on other devices.',
                  )
                : app.tr(
                    'Angemeldet als ${app.accountEmail}. Dein Fortschritt wird online gespeichert.',
                    'Signed in as ${app.accountEmail}. Your progress is saved online.',
                  ),
            style: TextStyle(color: p.sub, fontSize: 13),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (guest)
                FilledButton(
                  key: const Key('accountSecure'),
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                  onPressed: () async {
                    final r = await _ask(context, title: app.tr('Konto sichern', 'Secure account'), button: app.tr('Sichern', 'Secure'));
                    if (r == null || !context.mounted) return;
                    final err = await app.secureAccount(r.$1, r.$2);
                    if (context.mounted) _show(context, err, app.tr('Konto gesichert', 'Account secured'));
                  },
                  child: Text(app.tr('Konto sichern', 'Secure account')),
                ),
              if (guest)
                OutlinedButton(
                  key: const Key('accountSignIn'),
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                  onPressed: () async {
                    final r = await _ask(
                      context,
                      title: app.tr('Anmelden', 'Sign in'),
                      button: app.tr('Anmelden', 'Sign in'),
                      hint: app.tr(
                        'Lädt den Spielstand deines gesicherten Kontos. Der Gast-Spielstand auf diesem Gerät wird ersetzt.',
                        'Loads the progress of your secured account. The guest progress on this device is replaced.',
                      ),
                    );
                    if (r == null || !context.mounted) return;
                    final err = await app.signIn(r.$1, r.$2);
                    if (context.mounted) _show(context, err, app.tr('Angemeldet', 'Signed in'));
                  },
                  child: Text(app.tr('Anmelden', 'Sign in')),
                ),
              if (!guest)
                OutlinedButton(
                  key: const Key('accountSignOut'),
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                  onPressed: () async {
                    await app.signOut();
                    if (context.mounted) _show(context, null, app.tr('Abgemeldet', 'Signed out'));
                  },
                  child: Text(app.tr('Abmelden', 'Sign out')),
                ),
            ],
          ),
          if (app.cloudError != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                app.tr(
                  'Server gerade nicht erreichbar. Gespielt wird trotzdem, gespeichert wird beim nächsten Mal.',
                  'Server not reachable right now. You can keep playing; progress is saved next time.',
                ),
                style: TextStyle(color: p.sub, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }
}
