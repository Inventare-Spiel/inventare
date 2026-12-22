import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'splash_music.dart';

/// Musikstücke (assets/audio, selbst komponiert mit tools/audio/orchestral.py, frei von Rechten).
/// Stücke derselben [family] haben gleiches Tempo und gleiche Länge: der Wechsel blendet im Takt über.
enum Track {
  menu('audio/insel-saga.mp3', 0.34, 'insel'), // Start, Einführung
  game('audio/insel-saga.mp3', 0.34, 'insel'), // Insel, Liga, Profil …
  match('audio/insel-saga-match.mp3', 0.36, 'insel'), // Matches und Duelle
  search('audio/gegnersuche.mp3', 0.42, 'suche'); // dramatisch bei der Gegnersuche

  final String asset;
  final double volume;
  final String family;
  const Track(this.asset, this.volume, this.family);
}

/// Hintergrundmusik in Dauerschleife und leise Klick-Geräusche.
/// Browser erlauben Ton erst nach der ersten Berührung, darum startet [kick] dort beim ersten Tippen.
class Music {
  Music._();
  static final Music instance = Music._();

  /// Nur die App selbst (main.dart) schaltet Ton frei, Tests bleiben stumm.
  bool active = false;

  AudioPlayer? _player; // spielt gerade
  AudioPlayer? _spare; // für den Übergang
  bool _enabled = true;

  /// Läuft gerade Musik? Für das Musik-Symbol am Rand.
  final ValueNotifier<bool> playing = ValueNotifier(false);
  bool _unlocked = false; // erste Berührung war schon
  Track _want = Track.menu;
  Track? _playing;
  final List<Track> _stack = []; // für vorübergehende Musik (Gegnersuche)

  final List<AudioPlayer> _sfx = [];
  int _sfxNext = 0;
  DateTime _lastClick = DateTime(2000);

  bool _background = false; // App im Hintergrund: nichts starten

  // Geräusche: Bei der Match-Auswertung pausiert die Musik, bei Erfolgen und Feiern läuft sie deutlich leiser weiter.
  // Danach blendet sie sanft wieder ein.
  static const _hushOut = Duration(milliseconds: 350), _hushIn = Duration(milliseconds: 1600);
  static const _duckLevel = 0.2; // Anteil der normalen Lautstärke
  Timer? _hushTimer;
  bool _paused = false; // aktuelle Pause ist ganz still, nicht nur leiser
  DateTime _hushUntil = DateTime(2000);
  bool _faded = false; // Musik wurde ausgeblendet, beim Weiterspielen wieder einblenden

  bool get _hushed => _hushTimer != null;

  bool get enabled => _enabled;

  void configure(bool on) => _enabled = on;

  Future<void> setEnabled(bool on) async {
    _enabled = on;
    if (!active) return;
    if (!on) {
      await _player?.pause();
      playing.value = false;
    } else {
      await _apply();
    }
  }

  /// Gewünschtes Stück setzen (wechselt sofort, wenn schon Ton erlaubt ist).
  Future<void> play(Track t) async {
    _want = t;
    await _apply();
  }

  /// Grundstück (Menü oder Spiel). Läuft gerade vorübergehende Musik, gilt es danach.
  void base(Track t) {
    if (_stack.isNotEmpty) {
      _stack[0] = t;
    } else if (_want != t) {
      play(t);
    }
  }

  /// Stück vorübergehend wechseln, mit [pop] zurück zum vorherigen.
  Future<void> push(Track t) async {
    _stack.add(_want);
    await play(t);
  }

  Future<void> pop() async {
    if (_stack.isEmpty) return;
    await play(_stack.removeLast());
  }

  /// Beim Start: Außerhalb des Browsers ist Ton immer erlaubt. Im Browser nur, wenn schon die Lademusik spielt,
  /// dann übernimmt die Insel-Saga gleich.
  Future<void> takeOverSplash() async {
    if (!kIsWeb || splashMusicPlaying()) await kick();
  }

  /// Erste Berührung: Ton ist jetzt erlaubt.
  Future<void> kick() async {
    if (!active || _unlocked) return;
    _unlocked = true;
    _kickedAt = DateTime.now();
    await _apply();
  }

  /// Hat der Browser den Start in [kick] noch abgelehnt, noch einmal versuchen.
  Future<void> retry() async {
    if (_unlocked && _playing == null) await _apply();
  }

  /// Musik für mindestens [d] pausieren, mit [duck] nur deutlich leiser stellen. Weitere Aufrufe verlängern das,
  /// danach blendet sie sanft wieder ein. Eine laufende Pause bleibt still, auch wenn leiser gewünscht ist.
  void hush(Duration d, {bool duck = false}) {
    if (!active) return;
    final first = !_hushed;
    final silence = !duck && !_paused; // jetzt erst ganz still
    final until = DateTime.now().add(d);
    if (first || !until.isBefore(_hushUntil)) {
      _hushUntil = until;
      _hushTimer?.cancel();
      _hushTimer = Timer(d, () {
        _hushTimer = null;
        _paused = false;
        _apply();
      });
    }
    if (!duck) _paused = true;
    if (!first && !silence) return;
    if (splashMusicPlaying()) splashMusicHandOver(_hushOut.inMilliseconds);
    final p = _player;
    if (p == null || p.state != PlayerState.playing) return;
    _faded = true;
    unawaited(
      _fade(p, p.volume, _paused ? 0 : _want.volume * _duckLevel, _hushOut).then((done) async {
        if (done && _hushed && _paused) await p.pause();
      }),
    );
  }

  Future<void> _apply() async {
    if (!active || !_unlocked || !_enabled || _background) return;
    if (_hushed) {
      playing.value = true; // Musik ist an und kommt nach den Geräuschen von selbst wieder
      return;
    }
    try {
      if (_playing?.asset != _want.asset) {
        final old = _player;
        final from = _playing;
        final next = _spare ??= AudioPlayer();
        _spare = old;
        _player = next;
        _playing = _want;
        // Gleiche Familie (ruhig <-> Match): an derselben Stelle weiterspielen und länger überblenden
        final sameFamily = from != null && from.family == _want.family && old != null;
        Duration? at;
        if (sameFamily) {
          try {
            at = await old.getCurrentPosition();
          } catch (_) {}
        }
        await next.setReleaseMode(ReleaseMode.loop);
        await next.setVolume(0);
        await next.play(AssetSource(_want.asset), position: at);
        playing.value = true;
        // Weicher Übergang: altes Stück aus-, neues einblenden. Das erste Stück übernimmt
        // langsam von der Lademusik („Horizont“ im Ladebildschirm).
        final fromSplash = old == null && splashMusicPlaying();
        if (fromSplash) splashMusicHandOver(4000);
        final d = Duration(milliseconds: fromSplash ? 4000 : (sameFamily ? 2400 : 1400));
        if (_hushed) {
          // Pause kam, während das Stück noch geladen hat
          _faded = true;
          if (_paused) {
            await next.pause();
          } else {
            unawaited(_fade(next, 0, _want.volume * _duckLevel, d));
          }
        } else {
          _faded = false;
          unawaited(_fade(next, 0, _want.volume, d));
        }
        if (old != null) {
          unawaited(
            _fade(old, old.volume, 0, d).then((done) {
              if (done && _player != old) old.stop();
            }),
          );
        }
      } else if (_faded) {
        _faded = false;
        _playing = _want;
        final p = _player!;
        await p.resume();
        playing.value = true;
        unawaited(_fade(p, p.volume, _want.volume, _hushIn));
      } else if (_playing != _want) {
        _playing = _want; // gleiches Stück (Menü -> Spiel): einfach weiterlaufen lassen
        unawaited(_fade(_player!, _player!.volume, _want.volume, const Duration(milliseconds: 600)));
      } else if (_player?.state != PlayerState.playing) {
        await _player?.resume();
        playing.value = true;
      }
    } catch (_) {
      _playing = null; // beim nächsten Mal erneut versuchen
      playing.value = false;
    }
  }

  final Map<AudioPlayer, int> _fadeGen = {};

  /// Blendet die Lautstärke über. Ein neuerer Übergang auf demselben Player bricht diesen ab (Ergebnis false).
  Future<bool> _fade(AudioPlayer p, double from, double to, Duration d) async {
    final gen = (_fadeGen[p] ?? 0) + 1;
    _fadeGen[p] = gen;
    // Nach echter Zeit statt fester Schritte: dauert auch auf langsamen Handys nicht länger
    final clock = Stopwatch()..start();
    var k = 0.0;
    while (k < 1) {
      await Future<void>.delayed(d ~/ 20);
      if (_fadeGen[p] != gen) return false;
      k = (clock.elapsedMilliseconds / d.inMilliseconds).clamp(0.0, 1.0);
      try {
        await p.setVolume(from + (to - from) * k);
      } catch (_) {
        return false;
      }
    }
    return true;
  }

  /// Musik-Symbol am Rand: an/aus. Antippen zählt auch als erste Berührung.
  DateTime _kickedAt = DateTime(2000);

  Future<void> toggle() async {
    _unlocked = true;
    // Dieselbe Berührung hat die Musik gerade erst gestartet: anlassen.
    if (_enabled && DateTime.now().difference(_kickedAt).inMilliseconds < 800) return;
    if (playing.value) {
      _enabled = false;
      await _player?.pause();
      playing.value = false;
    } else {
      _enabled = true;
      await _apply();
    }
    onToggle?.call(_enabled);
  }

  /// Wird beim Umschalten über das Symbol aufgerufen (Einstellung speichern).
  void Function(bool on)? onToggle;

  /// Leises Klicken beim Tippen. Höchstens alle 60 ms, damit schnelles Tippen nicht rattert.
  Future<void> click() => _effect('audio/klick.mp3', 0.12, throttle: true);

  /// Level-up: helles Glitzern.
  Future<void> levelUp({bool duck = false}) => _solo('audio/levelup.mp3', 0.7, 1830, duck: duck);

  /// Liga-Aufstieg: Pauken und Fanfare.
  Future<void> promotion({bool duck = false}) => _solo('audio/aufstieg.mp3', 0.8, 3450, duck: duck);

  /// Match-Auswertung: weicher Blubb je LP-Zeile, Glitzer je XP-Zeile, Aufsteigen der XP-Leiste,
  /// Münzklang für Bausteine, zwei tiefe Töne bei einer Niederlage.
  Future<void> lpPop({bool duck = false}) => _solo('audio/lp-pop.mp3', 0.45, 1650, duck: duck);
  Future<void> xpGain({bool duck = false}) => _solo('audio/xp.mp3', 0.45, 3240, duck: duck);
  Future<void> xpFill({bool duck = false}) => _solo('audio/fuellen.mp3', 0.35, 1340, duck: duck);
  Future<void> bricksGain({bool duck = false}) => _solo('audio/bausteine.mp3', 0.45, 2430, duck: duck);
  Future<void> defeat() => _solo('audio/niederlage.mp3', 0.5, 3840);

  /// Sieg in der Match-Auswertung: Pauke, Bläser-Akkord und Becken.
  Future<void> victory() => _solo('audio/sieg.mp3', 0.55, 4440);

  /// Geräusch ohne Musik darunter (mit [duck] nur leiser), bis es nach [ms] (Länge der Datei) verklungen ist.
  Future<void> _solo(String asset, double volume, int ms, {bool duck = false}) {
    hush(Duration(milliseconds: ms), duck: duck);
    return _effect(asset, volume);
  }

  /// Kurze Fanfare, z. B. wenn ein Gegner gefunden ist.
  Future<void> success() => _effect('audio/gefunden.mp3', 0.5);

  Future<void> _effect(String asset, double volume, {bool throttle = false}) async {
    if (!active || !_unlocked || !_enabled) return;
    final now = DateTime.now();
    if (throttle && now.difference(_lastClick).inMilliseconds < 60) return;
    _lastClick = now;
    try {
      if (_sfx.length < 4) _sfx.add(AudioPlayer()..setPlayerMode(PlayerMode.lowLatency));
      final p = _sfx[_sfxNext++ % _sfx.length];
      await p.stop();
      await p.setVolume(volume);
      await p.play(AssetSource(asset));
    } catch (_) {}
  }

  /// Pause, solange die App im Hintergrund ist.
  Future<void> pause() async {
    _background = true;
    await _player?.pause();
    playing.value = false;
  }

  Future<void> resume() async {
    _background = false;
    await _apply();
  }
}
