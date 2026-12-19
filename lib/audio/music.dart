import 'package:audioplayers/audioplayers.dart';

/// Musikstücke (assets/audio, selbst erzeugt mit tools/audio/synth.py, frei von Rechten).
enum Track {
  menu('audio/menu.mp3', 0.35), // Start, Einführung
  game('audio/spiel.mp3', 0.30), // im Spiel
  search('audio/gegnersuche.mp3', 0.40); // dramatisch bei der Gegnersuche

  final String asset;
  final double volume;
  const Track(this.asset, this.volume);
}

/// Hintergrundmusik in Dauerschleife und leise Klick-Geräusche.
/// Browser erlauben Ton erst nach der ersten Berührung, darum startet [kick] beim ersten Tippen.
class Music {
  Music._();
  static final Music instance = Music._();

  /// Nur die App selbst (main.dart) schaltet Ton frei, Tests bleiben stumm.
  bool active = false;

  AudioPlayer? _player;
  bool _enabled = true;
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

  /// Erste Berührung: Ton ist jetzt erlaubt.
  Future<void> kick() async {
    if (!active || _unlocked) return;
    _unlocked = true;
    await _apply();
  }

  Future<void> _apply() async {
    if (!active || !_unlocked || !_enabled) return;
    try {
      final p = _player ??= AudioPlayer();
      if (_playing != _want) {
        _playing = _want;
        await p.stop();
        await p.setReleaseMode(ReleaseMode.loop);
        await p.setVolume(_want.volume);
        await p.play(AssetSource(_want.asset));
      } else if (p.state != PlayerState.playing) {
        await p.resume();
      }
    } catch (_) {
      _playing = null; // beim nächsten Mal erneut versuchen
    }
  }

  /// Leises Klicken beim Tippen. Höchstens alle 60 ms, damit schnelles Tippen nicht rattert.
  Future<void> click() => _effect('audio/klick.mp3', 0.25, throttle: true);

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
  Future<void> pause() async => _player?.pause();
  Future<void> resume() async => _apply();
}
