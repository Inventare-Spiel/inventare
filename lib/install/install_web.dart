import 'dart:js_interop';

@JS('inventareInstall')
external _Install? get _install;

extension type _Install(JSObject _) implements JSObject {
  external String place();
  external JSPromise<JSString> prompt();
}

/// Wo das Spiel gerade läuft: `none` (schon als App, am Computer oder auf einem Portal), `android`,
/// `safari`, `iphone` (anderer Browser auf dem iPhone) oder `inapp` (Fenster in TikTok, Instagram …).
String installPlace() {
  try {
    return _install?.place() ?? 'none';
  } catch (_) {
    return 'none';
  }
}

/// Öffnet den Installationsdialog von Android: `accepted`, `dismissed` oder `unavailable`.
Future<String> promptInstall() async {
  try {
    return (await _install!.prompt().toDart).toDart;
  } catch (_) {
    return 'unavailable';
  }
}
