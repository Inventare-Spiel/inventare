import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'audio/music.dart';

import 'screens/onboarding.dart';
import 'screens/shell.dart';
import 'screens/welcome.dart';
import 'state/app_state.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Music.instance.active = true;
  await initializeDateFormatting('de_DE');
  await initializeDateFormatting('en_IE');
  final state = AppState();
  await state.init();
  runApp(InventareApp(state: state));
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
        builder: (context, _) => MaterialApp(
          title: 'Inventare',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(state.accent, state.dark),
          locale: Locale(state.lang),
          home: !state.disclaimerAccepted
              ? const OnboardingScreen()
              : state.introDone
              ? const Shell()
              : const WelcomeScreen(),
        ),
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

  @override
  Widget build(BuildContext context) => Listener(behavior: HitTestBehavior.translucent, onPointerDown: (_) => Music.instance.kick(), child: widget.child);
}
