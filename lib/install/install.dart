// „Als App aufs Handy“: fragt den Browser, ob und wie sich die Website auf den Startbildschirm legen lässt.
// Die Erkennung selbst steht in web/index.html (window.inventareInstall). In der Android-App gibt es nichts zu tun.
export 'install_stub.dart' if (dart.library.js_interop) 'install_web.dart';
