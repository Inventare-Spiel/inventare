{{flutter_js}}
{{flutter_build_config}}

// Ladebalken im Startbildschirm (index.html) mit dem echten Fortschritt füttern.
const splash = window.inventareSplash || { step() {} };
_flutter.loader.load({
  onEntrypointLoaded: async function (engineInitializer) {
    splash.step(0.75);
    const appRunner = await engineInitializer.initializeEngine();
    splash.step(0.9);
    await appRunner.runApp();
  },
});
