import 'package:flutter/material.dart';

import '../audio/music.dart';
import '../state/app_state.dart';
import 'builder.dart';
import 'estate.dart';
import 'league.dart';
import 'matches.dart';
import 'profile.dart';

/// Aktiver Tab, damit andere Screens z. B. nach einem Match-Start zur Übersicht springen.
final shellTab = ValueNotifier<int>(0);

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  // Matches-Tab: Match-Version der Musik, sonst die ruhige. Der Wechsel blendet im Takt über.
  void _music() => Music.instance.base(shellTab.value == 0 ? Track.match : Track.game);

  @override
  void initState() {
    super.initState();
    shellTab.addListener(_music);
    _music();
  }

  @override
  void dispose() {
    shellTab.removeListener(_music);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    const pages = [MatchesScreen(), LeagueScreen(), EstateScreen(), BuilderScreen(), ProfileScreen()];
    return ValueListenableBuilder<int>(
      valueListenable: shellTab,
      builder: (context, i, _) => Scaffold(
        body: IndexedStack(index: i, children: pages),
        bottomNavigationBar: NavigationBar(
          selectedIndex: i,
          onDestinationSelected: (v) => shellTab.value = v,
          destinations: [
            NavigationDestination(icon: const Icon(Icons.sports_kabaddi_outlined), selectedIcon: const Icon(Icons.sports_kabaddi), label: 'Matches'),
            NavigationDestination(icon: const Icon(Icons.emoji_events_outlined), selectedIcon: const Icon(Icons.emoji_events), label: app.tr('Liga', 'League')),
            NavigationDestination(icon: const Icon(Icons.cottage_outlined), selectedIcon: const Icon(Icons.cottage), label: app.tr('Insel', 'Island')),
            NavigationDestination(icon: const Icon(Icons.science_outlined), selectedIcon: const Icon(Icons.science), label: app.tr('Testlabor', 'Test lab')),
            NavigationDestination(icon: const Icon(Icons.person_outline), selectedIcon: const Icon(Icons.person), label: app.tr('Profil', 'Profile')),
          ],
        ),
      ),
    );
  }
}
