import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../legal.dart';
import '../widgets/common.dart';
import 'account.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final names = {
      Accent.ice: app.tr('Eisblau', 'Ice blue'),
      Accent.gold: app.tr('Champagner', 'Champagne'),
      Accent.rose: 'Rosé',
      Accent.emerald: app.tr('Smaragd', 'Emerald'),
    };
    return Scaffold(
      appBar: AppBar(title: Text(app.tr('Einstellungen', 'Settings'))),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        children: [
          if (hasBackend && !isPortal) const AccountCard(),
          AppCard(
            child: SwitchListTile(
              key: const Key('musicSwitch'),
              contentPadding: EdgeInsets.zero,
              title: Text(app.tr('Musik', 'Music'), style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(app.tr('Ruhige Hintergrundmusik', 'Calm background music')),
              value: app.music,
              onChanged: app.setMusic,
            ),
          ),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(app.tr('Farbwelt', 'Colour theme'), style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (final a in Accent.values)
                      Expanded(
                        child: GestureDetector(
                          onTap: () => app.setAccent(a),
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: p.card2,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: app.accent == a ? p.acc : Colors.transparent, width: 2),
                            ),
                            child: Column(
                              children: [
                                Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(colors: [Pal.swatch(a), Pal.swatch2(a)]),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(names[a]!, style: const TextStyle(fontSize: 12)),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(app.tr('Darstellung', 'Appearance'), style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<bool>(
                    segments: [
                      ButtonSegment(value: true, label: Text(app.tr('Dunkel', 'Dark')), icon: const Icon(Icons.dark_mode_outlined)),
                      ButtonSegment(value: false, label: Text(app.tr('Hell', 'Light')), icon: const Icon(Icons.light_mode_outlined)),
                    ],
                    selected: {app.dark},
                    onSelectionChanged: (s) => app.setDark(s.first),
                  ),
                ),
              ],
            ),
          ),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(app.tr('Sprache', 'Language'), style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'de', label: Text('Deutsch')),
                      ButtonSegment(value: 'en', label: Text('English')),
                    ],
                    selected: {app.lang},
                    onSelectionChanged: (s) => app.setLang(s.first),
                  ),
                ),
              ],
            ),
          ),
          AppCard(
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.storage_outlined),
                  title: Text(app.tr('Datenquelle', 'Data source')),
                  subtitle: Label(
                    app.prices.isDemo ? app.tr('Beispieldaten (Server noch nicht verbunden)', 'Sample data (server not connected yet)') : app.prices.sourceNote,
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.info_outline),
                  title: Text(app.tr('Hinweis', 'Notice')),
                  subtitle: Label(
                    app.tr(
                      'Inventare ist eine Lern- und Spiel-App. Alle Depots sind simuliert, es fließt kein echtes Geld. Keine Anlageberatung.',
                      'Inventare is a learning and game app. All portfolios are simulated and no real money is involved. Not investment advice.',
                    ),
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: Text(app.tr('Datenschutzerklärung', 'Privacy policy')),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () => openPrivacyPolicy(app.lang),
                ),
                ListTile(
                  key: const Key('deleteAccount'),
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.delete_outline, color: p.down),
                  title: Text(app.tr('Konto und Daten löschen', 'Delete account and data'), style: TextStyle(color: p.down)),
                  onTap: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: Text(app.tr('Wirklich löschen?', 'Really delete?')),
                        content: Text(
                          app.tr(
                            'Dein Konto wird mit allen Daten endgültig gelöscht: Spielstand, Profil, Freunde, E-Mail und Einstellungen. Das lässt sich nicht rückgängig machen. Danach beginnst du von vorn.',
                            'Your account and all its data will be permanently deleted: progress, profile, friends, email and settings. This cannot be undone. You then start over.',
                          ),
                        ),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(app.tr('Abbrechen', 'Cancel'))),
                          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(app.tr('Löschen', 'Delete'))),
                        ],
                      ),
                    );
                    if (ok == true) {
                      final err = await app.deleteAccount();
                      if (!context.mounted) return;
                      if (err != null) {
                        showAccountResult(context, err, '');
                      } else {
                        Navigator.of(context).popUntil((r) => r.isFirst);
                      }
                    }
                  },
                ),
              ],
            ),
          ),
          const Center(
            child: Padding(padding: EdgeInsets.all(16), child: Label('Inventare 0.1.0')),
          ),
        ],
      ),
    );
  }
}
