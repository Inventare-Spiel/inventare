// Besucherzähler: meldet anonyme Spiel-Ereignisse an den Zähler im Browser (web/index.html).
// In der Android-App passiert nichts.
export 'track_stub.dart' if (dart.library.js_interop) 'track_web.dart';
