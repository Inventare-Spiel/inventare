import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'screens/onboarding.dart';
import 'screens/shell.dart';
import 'screens/welcome.dart';
import 'state/app_state.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
  );
}
