// Insel-Grundfläche (eigene Zeichnung), viewBox 0 0 340 300.
// Gebäude stehen auf den Rasterpunkten gx = 0..3, gy = 0..2: P(gx, gy).
const OX = 146, OY = 100, TW = 48, TH = 24, GX = 4, GY = 3;
const P = (x, y) => [OX + (x - y) * TW, OY + (x + y) * TH];
const f = n => +n.toFixed(1);
function rounded(e, k, dz = 0) { // abgerundete Grundfläche um das Raster, Rand e
  const x0 = -e, y0 = -e, x1 = GX - 1 + e, y1 = GY - 1 + e;
  const pts = [P(x0, y0), P(x1, y0), P(x1, y1), P(x0, y1)].map(([x, y]) => [x, y + dz]);
  let d = "";
  for (let i = 0; i < 4; i++) { const a = pts[(i + 3) % 4], p = pts[i], n = pts[(i + 1) % 4]; const s = [p[0] + (a[0] - p[0]) * k, p[1] + (a[1] - p[1]) * k], e = [p[0] + (n[0] - p[0]) * k, p[1] + (n[1] - p[1]) * k]; d += (i ? "L" : "M") + f(s[0]) + " " + f(s[1]) + "Q" + f(p[0]) + " " + f(p[1]) + " " + f(e[0]) + " " + f(e[1]) }
  return d + "Z";
}
function palm(x, y, s = 1, flip = 1) {
  return `<g transform="translate(${x} ${y}) scale(${s * flip} ${s})"><ellipse cx="0" cy="0" rx="6" ry="2.2" fill="#0b1220" opacity=".2"/><path d="M0 0C1-6 3-12 2-18" stroke="#8a5a2b" stroke-width="2" fill="none" stroke-linecap="round"/><g fill="#2f9e4f"><path d="M2-18C-3-21-8-20-11-16C-7-18-3-18 2-18Z"/><path d="M2-18C6-22 11-21 14-17C10-19 6-19 2-18Z"/><path d="M2-18C0-24 4-27 8-27C5-25 3-22 2-18Z"/><path d="M2-18C-2-23-6-25-9-24C-5-23-2-21 2-18Z" fill="#3fbf63"/></g><circle cx="1" cy="-17" r="1.3" fill="#7c4a1e"/></g>`;
}
function boat(x, y, s = 1) {
  return `<g transform="translate(${x} ${y}) scale(${s})"><path d="M-10 0H10L7 4H-7Z" fill="#f8fafc" stroke="#334155" stroke-width=".6"/><path d="M0 0V-16" stroke="#334155" stroke-width=".8"/><path d="M0-15L9-2H0Z" fill="#fff"/><path d="M0-13L-6-2H0Z" fill="#f2c14e"/><path d="M-12 6q4-2 8 0t8 0t8 0" stroke="#e0f4ff" stroke-width=".8" fill="none" opacity=".7"/></g>`;
}
function lighthouse(x, y) {
  return `<g transform="translate(${x} ${y})"><ellipse cx="0" cy="2" rx="16" ry="6" fill="#64748b"/><ellipse cx="0" cy="0" rx="14" ry="5" fill="#94a3b8"/><path d="M-5 0L-3.6-26H3.6L5 0Z" fill="#f8fafc"/><path d="M-4.6-6H4.6L4.4-10H-4.4ZM-4.1-16H4.1L3.9-20H-3.9Z" fill="#dc2626"/><rect x="-4.6" y="-31" width="9.2" height="5" rx="1" fill="#1f2937"/><rect x="-3.4" y="-30" width="6.8" height="3.2" fill="#fde68a"/><path d="M-5.6-31L0-36L5.6-31Z" fill="#dc2626"/><path d="M4-29L24-34V-24Z" fill="#fde68a" opacity=".25"/></g>`;
}
function islandBase() {
  let s = `<defs><radialGradient id="isea" cx=".5" cy=".55" r=".75"><stop offset="0" stop-color="#5fd0f2"/><stop offset=".55" stop-color="#2a9ad6"/><stop offset="1" stop-color="#155a9c"/></radialGradient><linearGradient id="igr" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#93dc7d"/><stop offset="1" stop-color="#55b061"/></linearGradient><linearGradient id="icl" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#c8a26a"/><stop offset="1" stop-color="#8a6438"/></linearGradient></defs>`;
  s += `<rect width="340" height="300" fill="url(#isea)"/>`;
  // Lichtreflexe und Wellen
  for (let k = 0; k < 14; k++) { const x = (k * 53) % 330 + 6, y = 20 + ((k * 37) % 260); if (y > 70 && y < 270 && x > 20 && x < 320) continue; s += `<path d="M${x} ${y}q5-3 10 0t10 0" fill="none" stroke="#e0f4ff" stroke-opacity=".5" stroke-width="1.2" class="wave"/>` }
  // Flachwasser-Ring
  s += `<path d="${rounded(.8, .3, 6)}" fill="#7fe0f5" opacity=".55"/>`;
  // Klippe
  s += `<path d="${rounded(.5, .28, 14)}" fill="url(#icl)"/>`;
  s += `<path d="${rounded(.5, .28, 7)}" fill="#a77d47"/>`;
  // Strand und Gras
  s += `<path d="${rounded(.5, .28)}" fill="#f3dfa8"/>`;
  s += `<path d="${rounded(.38, .26)}" fill="url(#igr)"/>`;
  // Wege zwischen den Plätzen
  const line = (x0, y0, x1, y1, st) => { const a = P(x0, y0), b = P(x1, y1); return `<path d="M${f(a[0])} ${f(a[1])}L${f(b[0])} ${f(b[1])}" ${st}/>` };
  const roads = [];
  for (let k = .5; k < GX - 1; k++) roads.push([k, -.2, k, GY - .8]);
  for (let k = .5; k < GY - 1; k++) roads.push([-.2, k, GX - .8, k]);
  for (const r of roads) s += line(...r, `stroke="#e8dcc0" stroke-width="6.5" stroke-linecap="round"`);
  for (const r of roads) s += line(...r, `stroke="#fff" stroke-width=".7" stroke-dasharray="3 3" opacity=".7"`);
  // Plätze
  for (let gx = 0; gx < GX; gx++) for (let gy = 0; gy < GY; gy++) {
    const pts = [P(gx - .4, gy - .4), P(gx + .4, gy - .4), P(gx + .4, gy + .4), P(gx - .4, gy + .4)];
    s += `<path d="M${pts.map(p => f(p[0]) + " " + f(p[1])).join("L")}Z" fill="#7cc46c" stroke="#5fa356" stroke-width=".6"/>`;
  }
  // Deko am Rand
  s += palm(...P(-.36, .9), 1) + palm(...P(-.3, 1.9), .85, -1) + palm(...P(3.3, -.36), .9, -1) + palm(...P(1.6, -.4), .85) + palm(...P(3.36, 1.6), .9);
  // Steg am Hafen
  const d0 = P(.75, 2.45), d1 = P(.75, 3.15), d2 = P(1.05, 3.15), d3 = P(1.05, 2.45);
  s += `<path d="M${[d0, d1, d2, d3].map(p => f(p[0]) + " " + f(p[1])).join("L")}Z" fill="#a0703f" stroke="#6b4423" stroke-width=".6"/>`;
  s += lighthouse(304, 54);
  return s;
}
// Leben auf der Insel (nur Vorschau, SMIL-Animation): Frachter, Segelboote, Leute
function ship(c = "#1f2937") { return `<g><path d="M-12 0L10-5L14-2L-8 4Z" fill="${c}"/><path d="M-12 0L-8 4L-8 6L-12 2Z" fill="#111827"/><path d="M-8 -1.2L7-4.6L7-6.6L-8-3.2Z" fill="#ef4444"/><path d="M-4-2.2L3-3.8L3-5.8L-4-4.2Z" fill="#2563eb"/><path d="M7-5L11-6V-10L7-9Z" fill="#f8fafc"/><path d="M-16 3q4-2 8 0" stroke="#e0f4ff" stroke-width=".8" fill="none" opacity=".7"/></g>` }
function person(c) { return `<g><circle cy="-4.2" r="1.1" fill="#f1c7a5"/><path d="M-1-3H1L1.2 0H-1.2Z" fill="${c}"/></g>` }
function islandLife() {
  const dock = P(.9, 3.0), sea = [-40, 300], away = [-40, 230];
  let s = `<g>${ship()}<animateMotion dur="24s" repeatCount="indefinite" keyTimes="0;.35;.6;1" keyPoints="0;.5;.5;1" calcMode="linear" path="M${sea[0]} ${sea[1]}L${f(dock[0] - 6)} ${f(dock[1] + 6)}L${away[0]} ${away[1]}"/></g>`;
  s += `<g>${boat(0, 0, .7)}<animateMotion dur="40s" repeatCount="indefinite" rotate="0" path="M270 270C330 250 345 200 330 150C320 120 300 110 280 105C320 140 330 200 300 245C290 262 280 268 270 270Z"/></g>`;
  s += `<g>${boat(0, 0, .6)}<animateMotion dur="34s" repeatCount="indefinite" path="M30 60C70 30 140 25 200 40C150 50 90 55 30 60Z"/></g>`;
  const walk = (pts, dur, c, begin = 0) => `<g>${person(c)}<animateMotion dur="${dur}s" begin="${begin}s" repeatCount="indefinite" path="M${pts.map(p => f(p[0]) + " " + f(p[1])).join("L")}"/></g>`;
  // Leute aus dem Parlament
  s += walk([P(3, .42), P(3, .5), P(.5, .5), P(.5, 1.5), P(2.5, 1.5), P(2.5, .5), P(3, .5), P(3, .42)], 26, "#1e3a8a");
  s += walk([P(3, .42), P(3, .5), P(1.5, .5), P(1.5, 1.8), P(1.5, .5), P(3, .5), P(3, .42)], 20, "#9f1239", 4);
  s += walk([P(3, .42), P(3, .5), P(2.5, .5), P(2.5, 1.9), P(2.5, .5), P(3, .5), P(3, .42)], 16, "#166534", 9);
  // Spaziergänger und Hafenarbeiter
  s += walk([P(-.15, 1.5), P(2.85, 1.5), P(-.15, 1.5)], 30, "#f59e0b", 2);
  s += walk([P(.5, -.15), P(.5, 2.4), P(.5, -.15)], 22, "#7c3aed", 6);
  s += walk([P(.8, 2.5), P(.9, 2.9), P(.8, 2.5)], 8, "#ea580c");
  return s;
}
if (typeof module !== "undefined") module.exports = { islandBase, islandLife, P };
