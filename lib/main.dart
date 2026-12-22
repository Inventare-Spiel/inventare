import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'audio/music.dart';
import 'audio/splash_music.dart';

import 'screens/onboarding.dart';
import 'screens/shell.dart';
import 'screens/welcome.dart';
import 'state/app_state.dart';
import 'theme.dart';
import 'widgets/ach_reward.dart';
import 'widgets/celebration.dart';
import 'widgets/match_report_view.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Music.instance.active = true;
  await initializeDateFormatting('de_DE');
  await initializeDateFormatting('en_IE');
  final state = AppState();
  await state.init();
  if (kIsWeb && Uri.base.queryParameters.containsKey('erfolg-ansehen')) {
    shellTab.value = 4; // Profil
    state.replayAchievement();
  }
  runApp(InventareApp(state: state));
  // Nach dem ersten Bild: von der Lademusik fließend in die Insel-Saga
  WidgetsBinding.instance.addPostFrameCallback((_) {
    // Musik-Symbol im Ladebildschirm angetippt, nachdem die Einstellungen schon gelesen waren
    final wanted = splashMusicWanted();
    if (wanted != null && wanted != state.music) state.setMusic(wanted);
    Music.instance.takeOverSplash();
  });
}

class InventareApp extends StatelessWidget {
  final AppState state;
  const InventareApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) => AppScope(
    state: state,
    child: _MusicStarter(
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          if (!(state.disclaimerAccepted && state.introDone)) Music.instance.base(Track.menu); // im Spiel wählt die Shell je nach Tab
          return MaterialApp(
            title: 'Inventare',
            debugShowCheckedModeBanner: false,
            builder: (context, child) =>
                Stack(children: [child ?? const SizedBox(), const MatchReportLayer(), const AchRewardLayer(), const CelebrationLayer(), const _MusicButton()]),
            theme: buildTheme(state.accent, state.dark),
            locale: Locale(state.lang),
            home: !state.disclaimerAccepted
                ? const OnboardingScreen()
                : state.introDone
                ? const Shell()
                : const WelcomeScreen(),
          );
        },
      ),
    ),
  );
}

/// Startet die Musik beim ersten Tippen (vorher erlauben Browser keinen Ton)
/// und pausiert sie, solange die App im Hintergrund ist.
class _MusicStarter extends StatefulWidget {
  final Widget child;
  const _MusicStarter({required this.child});

  @override
  State<_MusicStarter> createState() => _MusicStarterState();
}

class _MusicStarterState extends State<_MusicStarter> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) {
      Music.instance.resume();
    } else if (s == AppLifecycleState.paused || s == AppLifecycleState.hidden) {
      Music.instance.pause();
    }
  }

  Offset? _down;
  DateTime _downAt = DateTime(2000);

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (e) {
      Music.instance.kick();
      _down = e.position;
      _downAt = DateTime.now();
    },
    // Kurzes Tippen ohne Wischen: leises Klicken
    onPointerUp: (e) {
      Music.instance.retry(); // auf Touch-Geräten erlaubt erst das Loslassen Ton
      final d = _down;
      if (d != null && (e.position - d).distance < 12 && DateTime.now().difference(_downAt).inMilliseconds < 400) Music.instance.click();
      _down = null;
    },
    child: widget.child,
  );
}

/// Kleines Musik-Symbol am rechten Rand: durchgestrichen = aus, antippen = Musik an.
class _MusicButton extends StatelessWidget {
  const _MusicButton();

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final h = MediaQuery.sizeOf(context).height;
    return Positioned(
      right: 6,
      top: top + h * 0.22,
      child: ValueListenableBuilder<bool>(
        valueListenable: Music.instance.playing,
        builder: (context, on, _) => Material(
          color: Colors.black.withValues(alpha: on ? 0.22 : 0.45),
          shape: const CircleBorder(),
          child: InkWell(
            key: const Key('musicToggle'),
            customBorder: const CircleBorder(),
            onTap: Music.instance.toggle,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Icon(on ? Icons.music_note_rounded : Icons.music_off_rounded, size: 20, color: Colors.white.withValues(alpha: on ? 0.75 : 0.95)),
            ),
          ),
        ),
      ),
    );
  }
}
