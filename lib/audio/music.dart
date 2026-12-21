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
/// Browser erlauben Ton erst nach der ersten Berührung, darum startet [kick] beim ersten Tippen.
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

  /// Beim Start: Spielt schon die Lademusik, ist Ton erlaubt und die Insel-Saga übernimmt gleich.
  Future<void> takeOverSplash() async {
    if (active && !_unlocked && splashMusicPlaying()) await kick();
  }

  /// Erste Berührung: Ton ist jetzt erlaubt.
  Future<void> kick() async {
    if (!active || _unlocked) return;
    _unlocked = true;
    _kickedAt = DateTime.now();
    await _apply();
  }

  Future<void> _apply() async {
    if (!active || !_unlocked || !_enabled) return;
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
        unawaited(_fade(next, 0, _want.volume, d));
        if (old != null) {
          unawaited(
            _fade(old, old.volume, 0, d).then((done) {
              if (done && _player != old) old.stop();
            }),
          );
        }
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
    const steps = 20;
    for (var i = 1; i <= steps; i++) {
      await Future<void>.delayed(d ~/ steps);
      if (_fadeGen[p] != gen) return false;
      try {
        await p.setVolume(from + (to - from) * i / steps);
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

  /// Level-up: helles Glitzern. Musik wird kurz leiser.
  Future<void> levelUp() async {
    _duck(const Duration(milliseconds: 1800));
    await _effect('audio/levelup.mp3', 0.7);
  }

  /// Liga-Aufstieg: Pauken und Fanfare. Musik wird kurz leiser.
  Future<void> promotion() async {
    _duck(const Duration(milliseconds: 3400));
    await _effect('audio/aufstieg.mp3', 0.8);
  }

  void _duck(Duration d) {
    final p = _player;
    if (p == null || !playing.value) return;
    final v = _want.volume;
    unawaited(
      _fade(
        p,
        v,
        v * 0.25,
        const Duration(milliseconds: 250),
      ).then((_) => Future<void>.delayed(d)).then((_) => _fade(p, v * 0.25, v, const Duration(milliseconds: 800))),
    );
  }

  /// Match-Auswertung: weicher Blubb je LP-Zeile, Glitzer je XP-Zeile, Aufsteigen der XP-Leiste,
  /// Münzklang für Bausteine, zwei tiefe Töne bei einer Niederlage.
  Future<void> lpPop() => _effect('audio/lp-pop.mp3', 0.45);
  Future<void> xpGain() => _effect('audio/xp.mp3', 0.45);
  Future<void> xpFill() => _effect('audio/fuellen.mp3', 0.35);
  Future<void> bricksGain() => _effect('audio/bausteine.mp3', 0.45);
  Future<void> defeat() {
    _duck(const Duration(milliseconds: 1400));
    return _effect('audio/niederlage.mp3', 0.5);
  }

  /// Sieg in der Match-Auswertung: Pauke, Bläser-Akkord und Becken.
  Future<void> victory() {
    _duck(const Duration(milliseconds: 1800));
    return _effect('audio/sieg.mp3', 0.55);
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
    await _player?.pause();
    playing.value = false;
  }

  Future<void> resume() async => _apply();
}
