import 'dart:js_interop';

@JS('inventareTrack')
external JSFunction? get _track;

/// Meldet ein anonymes Ereignis (z. B. „Match gestartet“) an den Besucherzähler.
void track(String name, String title) {
  try {
    _track?.callAsFunction(null, name.toJS, title.toJS);
  } catch (_) {}
}
