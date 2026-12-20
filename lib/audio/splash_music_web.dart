import 'dart:js_interop';

@JS('inventareMusic')
external _SplashMusic? get _music;

extension type _SplashMusic(JSObject _) implements JSObject {
  external JSBoolean playing();
  external void handOver(JSNumber ms);
}

/// Läuft die Lademusik aus dem Ladebildschirm gerade?
bool splashMusicPlaying() {
  try {
    return _music?.playing().toDart ?? false;
  } catch (_) {
    return false;
  }
}

/// Lademusik über [ms] Millisekunden ausblenden (die App blendet gleichzeitig ihre Musik ein).
void splashMusicHandOver(int ms) {
  try {
    _music?.handOver(ms.toJS);
  } catch (_) {}
}
