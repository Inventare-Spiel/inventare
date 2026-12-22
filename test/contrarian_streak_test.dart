import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/logic/achievements.dart';
import 'package:inventare/logic/league.dart';
import 'package:inventare/logic/match.dart';
import 'package:inventare/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Spielstand mit festen Ergebnissen: (ich, Gegner, Welt-ETF).
class _Fixed extends AppState {
  (double, double, double) result = (0, 0, 0);
  @override
  Future<(double, double, double)> matchReturns(Match m) async => result;
}

const _tide = (.02, -.01, -.03); // im Plus, Gegner und Welt-ETF im Minus

void main() {
  final a = achievements.firstWhere((a) => a.id == 'contrarian');
  var n = 0;

  Future<_Fixed> start(Map<String, Object> more) async {
    SharedPreferences.setMockInitialValues({'disclaimer': true, 'lang': 'de', 'name': 'Schaf', 'seasonSeen': currentSeason().id, 'matches': '[]', ...more});
    final app = _Fixed();
    await app.init();
    return app;
  }

  Future<void> play(_Fixed app, (double, double, double) result) async {
    app.result = result;
    final m = Match(id: 'm${n++}', opponent: 'Jonas', start: DateTime.now().subtract(const Duration(days: 30)), mine: const [], theirs: const [], capital: 10000);
    app.matches.insert(0, m);
    await app.settleMatches();
    expect(app.matches.firstWhere((x) => x.id == m.id).settled, isTrue);
  }

  test('Gegen den Strom: erst nach 3 Matches in Folge, Fortschritt sichtbar', () async {
    final app = await start({});
    await play(app, _tide);
    await play(app, _tide);
    expect(a.progress(app.achStats), 2);
    expect(a.done(app.achStats), isFalse);
    await play(app, _tide);
    expect(a.done(app.achStats), isTrue);
    await play(app, (-.01, .02, .01));
    expect(a.done(app.achStats), isTrue, reason: 'geschafft bleibt geschafft');
    expect(app.contrarianCount, 3, reason: 'der Rahmen zählt weiter alle solchen Matches');
  });

  test('Gegen den Strom: jedes andere Ergebnis setzt die Serie zurück', () async {
    for (final miss in const [(.02, .01, -.03), (.02, -.01, .01), (-.01, -.02, -.03), (.0, -.02, -.03)]) {
      final app = await start({});
      await play(app, _tide);
      await play(app, _tide);
      await play(app, miss);
      expect(a.progress(app.achStats), 0, reason: '$miss');
      await play(app, _tide);
      expect(a.done(app.achStats), isFalse, reason: '$miss');
    }
  });

  test('Gegen den Strom: Serie übersteht einen Neustart, alte Erfolge bleiben', () async {
    final app = await start({});
    await play(app, _tide);
    await play(app, _tide);
    final again = _Fixed();
    await again.init();
    expect(again.contrarianStreak, 2);
    await play(again, _tide);
    expect(a.done(again.achStats), isTrue);

    final old = await start({'contrarianWin': true});
    expect(a.done(old.achStats), isTrue);
    expect(a.progress(old.achStats), a.goal);
  });
}
