import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/data/cloud.dart';
import 'package:inventare/state/app_state.dart';
import 'package:inventare/theme.dart';
import 'package:inventare/widgets/install_card.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeCloud extends Cloud {
  bool guest;
  _FakeCloud(this.guest) : super(SupabaseClient('http://localhost', 'x', authOptions: const AuthClientOptions(autoRefreshToken: false)));
  @override
  bool get isGuest => guest;
  @override
  String? get uid => null; // nichts zum Server schicken
  @override
  Future<void> secureAccount(String email, String password) async => guest = false;
}

void main() {
  late AppState app;

  Future<void> open(WidgetTester t, String Function() place, {Future<String> Function()? prompt, bool? guest}) async {
    SharedPreferences.setMockInitialValues({'disclaimer': true, 'lang': 'de', 'introDone': true});
    app = AppState();
    await t.runAsync(app.init);
    if (guest != null) app.cloud = _FakeCloud(guest);
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(
          theme: buildTheme(app.accent, app.dark),
          home: Scaffold(body: InstallCard(place: place, prompt: prompt ?? () async => 'unavailable')),
        ),
      ),
    );
    if (place() == 'none') return;
    await t.tap(find.byKey(const Key('installCard')));
    await t.pumpAndSettle();
  }

  testWidgets('keine Karte, wenn das Spiel schon als App läuft', (t) async {
    await open(t, () => 'none');
    expect(find.byKey(const Key('installCard')), findsNothing);
  });

  testWidgets('Android: nach dem Hinzufügen verschwindet die Karte', (t) async {
    var place = 'android';
    await open(
      t,
      () => place,
      prompt: () async {
        place = 'none';
        return 'accepted';
      },
    );
    await t.tap(find.byKey(const Key('installAdd')));
    await t.pumpAndSettle();
    expect(find.byType(InstallSheet), findsNothing);
    expect(find.byKey(const Key('installCard')), findsNothing);
  });

  testWidgets('Android ohne Installationsdialog zeigt den Weg über das Menü', (t) async {
    await open(t, () => 'android');
    await t.tap(find.byKey(const Key('installAdd')));
    await t.pumpAndSettle();
    expect(find.textContaining('App installieren'), findsOneWidget);
  });

  testWidgets('iPhone: Gäste werden gewarnt und sichern zuerst ihr Konto', (t) async {
    await open(t, () => 'safari', guest: true);
    expect(find.textContaining('bei null'), findsOneWidget);

    Future<void> secure(String pw) async {
      await t.tap(find.byKey(const Key('installSecure')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('accountMail')), 'a@example.com');
      await t.enterText(find.byKey(const Key('accountPassword')), pw);
      await t.tap(find.text('Sichern'));
      await t.pumpAndSettle();
    }

    // zu kurzes Passwort: Konto bleibt unverändert, Hinweis steht im Fenster
    await secure('123');
    expect(app.isGuest, isTrue);
    expect(find.textContaining('mindestens 6 Zeichen'), findsOneWidget);

    await secure('123456');
    expect(find.text('In 4 Schritten zur App'), findsOneWidget);
    expect(find.textContaining('melde dich mit deiner E-Mail an'), findsOneWidget);
    await t.pump(const Duration(seconds: 4)); // Speicher-Timer
  });

  testWidgets('iPhone: ohne Spielstand weiter überspringt nur die Anmeldung', (t) async {
    await open(t, () => 'safari', guest: true);
    await t.tap(find.byKey(const Key('installSkip')));
    await t.pumpAndSettle();
    expect(find.text('In 3 Schritten zur App'), findsOneWidget);
  });

  testWidgets('TikTok und Instagram: Link kopieren', (t) async {
    String? copied;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
      if (c.method == 'Clipboard.setData') copied = (c.arguments as Map)['text'] as String;
      return null;
    });
    await open(t, () => 'inapp', guest: false);
    await t.tap(find.byKey(const Key('installCopy')));
    await t.pumpAndSettle();
    expect(copied, gameUrl);
    expect(find.text('Link kopiert'), findsOneWidget);
  });
}
