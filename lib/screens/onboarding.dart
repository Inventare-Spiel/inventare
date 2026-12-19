import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme.dart';

/// Erster Start: kurze Vorstellung und Pflicht-Hinweis "keine Anlageberatung".
class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    Widget point(IconData i, String t, String s) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(12)),
            child: Icon(i, color: p.acc),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(s, style: TextStyle(color: p.sub)),
              ],
            ),
          ),
        ],
      ),
    );
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Spacer(),
              Text(
                'Inventare',
                style: TextStyle(fontSize: 44, fontWeight: FontWeight.w800, color: p.acc, letterSpacing: -1),
              ),
              Text(app.tr('Investieren lernen. Spielerisch.', 'Learn to invest. Playfully.'), style: const TextStyle(fontSize: 20)),
              const SizedBox(height: 32),
              point(
                Icons.donut_large,
                app.tr('Eigenen Index bauen', 'Build your own index'),
                app.tr('Aus ETFs, Aktien und mehr, verglichen mit dem Welt-ETF.', 'From ETFs, stocks and more, compared with the world ETF.'),
              ),
              point(
                Icons.emoji_events_outlined,
                app.tr('In Ligen aufsteigen', 'Climb the leagues'),
                app.tr('Wöchentliche Saisons von Bronze bis Legendär.', 'Weekly seasons from Bronze to Legendary.'),
              ),
              point(
                Icons.cottage_outlined,
                app.tr('Deine Insel ausbauen', 'Build your island'),
                app.tr('Mit XP und Bausteinen Gebäude und Fähigkeiten freischalten.', 'Unlock buildings and abilities with XP and bricks.'),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: p.line),
                ),
                child: Text(
                  app.tr(
                    'Wichtig: Inventare ist eine Simulation zu Lern- und Spielzwecken. Es wird kein echtes Geld angelegt, es gibt keine Geldpreise, und nichts in der App ist eine Anlageberatung. Vergangene Wertentwicklung ist kein verlässlicher Indikator für die Zukunft.',
                    'Important: Inventare is a simulation for learning and fun. No real money is invested, there are no cash prizes, and nothing in the app is investment advice. Past performance is not a reliable indicator of future results.',
                  ),
                  style: TextStyle(fontSize: 13, color: p.sub, height: 1.4),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(onPressed: app.acceptDisclaimer, child: Text(app.tr('Verstanden, los geht\'s', 'Got it, let\'s go'))),
              const SizedBox(height: 8),
              Center(
                child: TextButton(onPressed: () => app.setLang(app.lang == 'de' ? 'en' : 'de'), child: Text(app.lang == 'de' ? 'English' : 'Deutsch')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
