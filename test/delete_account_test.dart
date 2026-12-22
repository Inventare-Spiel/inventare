import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/data/cloud.dart';
import 'package:inventare/legal.dart';
import 'package:inventare/screens/settings.dart';
import 'package:inventare/state/app_state.dart';
import 'package:inventare/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeCloud extends Cloud {
  String id = 'alt';
  bool fail = false;
  Map<String, dynamic>? saved;
  _FakeCloud() : super(SupabaseClient('http://localhost', 'x', authOptions: const AuthClientOptions(autoRefreshToken: false)));
  @override
  String? get uid => id;
  @override
  bool get isGuest => true;
  @override
  Future<void> deleteAccount() async {
    if (fail) throw Exception('kein Netz');
    id = 'neu';
  }

  @override
  Future<void> storeSave(Map<String, dynamic> data, int savedAt) async => saved = data;
  @override
  Future<({Map<String, dynamic> data, int savedAt})?> loadSave() async => null;
  @override
  Future<void> signOut() async => id = 'neu';
}

void main() {
  const token = 'sb-localhost-auth-token';
  late AppState app;
  late _FakeCloud cloud;

  Future<void> setup(WidgetTester t) async {
    SharedPreferences.setMockInitialValues({'disclaimer': true, 'introDone': true, 'lang': 'de', 'name': 'Mara', 'xp': 900, token: 'geheim'});
    app = AppState();
    await t.runAsync(app.init);
    cloud = _FakeCloud();
    app.cloud = cloud;
  }

  Future<void> tapDelete(WidgetTester t) async {
    t.view.physicalSize = const Size(390, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(theme: buildTheme(app.accent, app.dark), home: const SettingsScreen()),
      ),
    );
    await t.tap(find.byKey(const Key('deleteAccount')));
    await t.pumpAndSettle();
    await t.tap(find.text('Löschen'));
    await t.pumpAndSettle();
  }

  testWidgets('Konto löschen: Server und Gerät sind leer, das neue Gast-Konto bleibt angemeldet', (t) async {
    await setup(t);
    await tapDelete(t);
    expect(cloud.id, 'neu');
    expect(app.xp, lessThan(50)); // höchstens der Tagesbonus eines neuen Spielstands
    expect((app.displayName, app.introDone, app.disclaimerAccepted), ('Du', false, false));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(token), 'geheim');
    expect(prefs.getString('_cloudUser'), 'neu');
    await t.pump(const Duration(seconds: 4)); // Abgleich mit dem Server abwarten
  });

  testWidgets('Klappt das Löschen auf dem Server nicht, bleibt alles da', (t) async {
    await setup(t);
    cloud.fail = true;
    await tapDelete(t);
    expect(find.textContaining('konnte nicht gelöscht werden'), findsOneWidget);
    expect(app.xp, greaterThanOrEqualTo(900));
    expect((app.displayName, app.introDone), ('Mara', true));
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
  });

  testWidgets('Die Anmeldung kommt nie in den Spielstand und übersteht das Laden', (t) async {
    await setup(t);
    await t.runAsync(app.signOut); // lädt den alten Stand hoch und holt den neuen
    expect(cloud.saved, isNotNull);
    expect(cloud.saved!.containsKey('xp'), isTrue);
    expect(cloud.saved!.containsKey(token), isFalse);
    expect((await SharedPreferences.getInstance()).getString(token), 'geheim');
    await t.pump(const Duration(seconds: 4));
  });

  test('Datenschutzerklärung liegt neben dem Spiel', () {
    expect('${privacyPolicyUrl('de')}', 'https://inventare-spiel.github.io/inventare/datenschutz.html');
    expect('${privacyPolicyUrl('en')}', endsWith('datenschutz.html#en'));
  });
}
