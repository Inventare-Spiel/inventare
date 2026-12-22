{{flutter_js}}
{{flutter_build_config}}

// Ladebalken im Startbildschirm (index.html) mit dem echten Fortschritt füttern.
const splash = window.inventareSplash || { step() {}, async ready() {} };
_flutter.loader.load({
  onEntrypointLoaded: async function (engineInitializer) {
    splash.step(0.75);
    const appRunner = await engineInitializer.initializeEngine();
    // Erst nach „Tippen zum Starten“ läuft die App los, dann ist auch der Ton erlaubt.
    await splash.ready();
    await appRunner.runApp();
  },
});
