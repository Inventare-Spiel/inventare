import 'package:audioplayers/audioplayers.dart';

/// Ruhige Hintergrundmusik in Dauerschleife (assets/audio/musik.mp3, selbst erzeugt, frei von Rechten).
/// Browser erlauben Ton erst nach der ersten Berührung, darum startet [kick] beim ersten Tippen.
class Music {
  Music._();
  static final Music instance = Music._();

  AudioPlayer? _player;
  bool _enabled = true;
  bool _started = false;

  bool get enabled => _enabled;

  /// Nur die App selbst (main.dart) schaltet Ton frei, Tests bleiben stumm.
  bool active = false;

  void configure(bool on) => _enabled = on;

  Future<void> setEnabled(bool on) async {
    _enabled = on;
    if (!active) return;
    if (!on) {
      await _player?.pause();
    } else if (_started) {
      await _player?.resume();
    } else {
      await kick();
    }
  }

  /// Startet die Musik, falls eingeschaltet und noch nicht gestartet.
  Future<void> kick() async {
    if (!active || !_enabled || _started) return;
    _started = true;
    try {
      final p = _player ??= AudioPlayer();
      await p.setReleaseMode(ReleaseMode.loop);
      await p.setVolume(0.35);
      await p.play(AssetSource('audio/musik.mp3'));
    } catch (_) {
      _started = false; // z. B. Browser hat noch nicht erlaubt: beim nächsten Tippen erneut
    }
  }

  /// Leiser oder aus, wenn die App in den Hintergrund geht.
  Future<void> pause() async => _player?.pause();
  Future<void> resume() async {
    if (_enabled && _started) await _player?.resume();
  }
}
