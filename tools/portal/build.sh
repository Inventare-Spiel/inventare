#!/usr/bin/env bash
# Baut die Version für Spieleportale als ZIP zum Hochladen.
#   tools/portal/build.sh crazygames      -> build/inventare-crazygames.zip
# Unterschiede zur Website: schneller Einstieg ohne Hinweis-Seite, keine eigene Anmeldung,
# relative Pfade (die Portale hosten das Spiel unter eigener Adresse).
set -euo pipefail
PORTAL="${1:-crazygames}"
URL="${SUPABASE_URL:-https://vvukeyeheytixsskigfd.supabase.co}"
KEY="${SUPABASE_ANON_KEY:-sb_publishable_e6k-yCyufTbH3u41htxgzw_oKIxkJZ0}"
OUT="build/portal-$PORTAL"
flutter build web --release --wasm --no-web-resources-cdn --base-href / -o "$OUT" \
  --dart-define=PORTAL="$PORTAL" --dart-define=SUPABASE_URL="$URL" --dart-define=SUPABASE_ANON_KEY="$KEY"
# Relative Pfade statt "/"
sed -i 's#<base href="/">#<base href="./">#' "$OUT/index.html"
# Kein Service Worker: Portale liefern selbst aus und cachen selbst
rm -f "$OUT/flutter_service_worker.js" "$OUT/.last_build_id"
(cd "$OUT" && rm -f "../inventare-$PORTAL.zip" && zip -qr "../inventare-$PORTAL.zip" .)
echo "Fertig: build/inventare-$PORTAL.zip ($(du -h "build/inventare-$PORTAL.zip" | cut -f1), $(find "$OUT" -type f | wc -l) Dateien)"
