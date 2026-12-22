// Insel-Stadt (eigene Zeichnung), viewBox 0 0 420 300.
// Gebäude und Stadt-Deko stehen auf den Rasterpunkten gx = 0..5, gy = 0..3: P(gx, gy).
const VW = 420, VH = 300, OX = 170, OY = 88, TW = 40, TH = 20, GX = 6, GY = 4, SC = TW / 48;
// viewBox von assets/island/base.svg: links und rechts breiter als das Raster, damit das Flachwasser nicht abgeschnitten wird
// (steht auch in lib/widgets/island.dart, IslandView.baseRect)
const BASE = [-45, 0, 510, 300];
const P = (x, y) => [OX + (x - y) * TW, OY + (x + y) * TH];
const f = n => +n.toFixed(1);
const shade = (hex, k) => { const n = parseInt(hex.slice(1), 16); const m = c => Math.max(0, Math.min(255, Math.round(k >= 0 ? c + (255 - c) * k : c * (1 + k)))); return "#" + [n >> 16, (n >> 8) & 255, n & 255].map(c => m(c).toString(16).padStart(2, "0")).join("") };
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
// Stadtplan: Spielgebäude (aus estate) und feste Deko-Kacheln
const DECO = [["houses0", 1, 0], ["school", 3, 0], ["houses1", 5, 0], ["park", 3, 1], ["pond", 5, 1], ["houses2", 0, 2], ["houses3", 3, 2], ["mall", 4, 2], ["parking", 5, 2], ["houses4", 0, 3], ["houses5", 3, 3], ["sports", 4, 3], ["houses1", 5, 3]];
// Natürliche Küstenlinie um das Raster (Superellipse mit sanften Buchten), Rand e in Rasterfeldern
function coast(e, amp = .08, dz = 0, seed = 0, n = 180) {
  const cx = (GX - 1) / 2, cy = (GY - 1) / 2, a0 = cx + e, b0 = cy + e; let d = "";
  for (let i = 0; i < n; i++) {
    const t = i / n * Math.PI * 2, c = Math.cos(t), sn = Math.sin(t);
    const bump = amp * (.55 * Math.sin(3 * t + seed) + .3 * Math.sin(5 * t + 2 + seed) + .15 * Math.sin(11 * t + seed * 2));
    const x = cx + (a0 + bump) * Math.sign(c) * Math.pow(Math.abs(c), .42), y = cy + (b0 + bump) * Math.sign(sn) * Math.pow(Math.abs(sn), .42);
    const [px, py] = P(x, y); d += (i ? "L" : "M") + f(px) + " " + f(py + dz);
  }
  return d + "Z";
}
// Wie coast, aber der Rand e(x, y) hängt von der Stelle ab: damit wird der Strand vorne breiter und am Hafen schmaler
function shore(e, amp = .08, seed = 0, n = 240) {
  const cx = (GX - 1) / 2, cy = (GY - 1) / 2; let d = "";
  for (let i = 0; i < n; i++) {
    const t = i / n * Math.PI * 2, c = Math.cos(t), sn = Math.sin(t), px = Math.sign(c) * Math.pow(Math.abs(c), .42), py = Math.sign(sn) * Math.pow(Math.abs(sn), .42);
    const r = e(cx + (cx + .8) * px, cy + (cy + .8) * py) + amp * (.55 * Math.sin(3 * t + seed) + .3 * Math.sin(5 * t + 2 + seed) + .15 * Math.sin(11 * t + seed * 2));
    const q = P(cx + (cx + r) * px, cy + (cy + r) * py); d += (i ? "L" : "M") + f(q[0]) + " " + f(q[1]);
  }
  return d + "Z";
}
const rnd = k => { const x = Math.sin(k * 127.1 + 311.7) * 43758.5453; return x - Math.floor(x) };
function bush(x, y, s = 1, c = "#3f9a45") { return `<ellipse cx="${f(x)}" cy="${f(y)}" rx="${f(4 * s)}" ry="${f(1.6 * s)}" fill="#0b1220" opacity=".15"/><circle cx="${f(x - 1.6 * s)}" cy="${f(y - 1.8 * s)}" r="${f(2.2 * s)}" fill="${c}"/><circle cx="${f(x + 1.4 * s)}" cy="${f(y - 1.6 * s)}" r="${f(2 * s)}" fill="${shade(c, -.1)}"/><circle cx="${f(x)}" cy="${f(y - 3 * s)}" r="${f(2.3 * s)}" fill="${shade(c, .15)}"/><circle cx="${f(x - .6 * s)}" cy="${f(y - 3.8 * s)}" r="${f(.9 * s)}" fill="${shade(c, .45)}"/>` }
function flowers(x, y, k) { const cs = ["#f472b6", "#fde047", "#ffffff", "#fb923c", "#a78bfa"]; let o = ""; for (let i = 0; i < 5; i++) o += `<circle cx="${f(x + (rnd(k + i) - .5) * 7)}" cy="${f(y + (rnd(k + i + 9) - .5) * 3)}" r=".75" fill="${cs[(k + i) % 5]}"/>`; return o }
function tree2(x, y, s = 1, k = 0) { const c = ["#3f9a45", "#4caf50", "#2f8a4a"][k % 3]; return `<ellipse cx="${f(x)}" cy="${f(y)}" rx="${f(4 * s)}" ry="${f(1.6 * s)}" fill="#0b1220" opacity=".18"/><path d="M${f(x)} ${f(y)}v${f(-5 * s)}" stroke="#7a4a22" stroke-width="${f(1.3 * s)}"/><circle cx="${f(x)}" cy="${f(y - 8 * s)}" r="${f(4.6 * s)}" fill="${c}"/><circle cx="${f(x - 1.8 * s)}" cy="${f(y - 9.4 * s)}" r="${f(2.4 * s)}" fill="${shade(c, .25)}"/><circle cx="${f(x + 2 * s)}" cy="${f(y - 6.6 * s)}" r="${f(2 * s)}" fill="${shade(c, -.12)}"/>` }
function rock(x, y, s = 1) { return `<path d="M${f(x - 4 * s)} ${f(y)}Q${f(x - 3 * s)} ${f(y - 3.6 * s)} ${f(x)} ${f(y - 3.8 * s)}Q${f(x + 3.4 * s)} ${f(y - 3 * s)} ${f(x + 4 * s)} ${f(y)}Z" fill="#8b8f96"/><path d="M${f(x)} ${f(y - 3.8 * s)}Q${f(x + 3.4 * s)} ${f(y - 3 * s)} ${f(x + 4 * s)} ${f(y)}H${f(x + .6 * s)}Z" fill="#6b7078"/><path d="M${f(x - 5 * s)} ${f(y + .3)}q2.5 -1.2 5 0t5 0" stroke="#fff" stroke-width=".7" fill="none" opacity=".8"/>` }
function umbrella(x, y, c) { return `<path d="M${f(x)} ${f(y)}v-8" stroke="#6b4a2c" stroke-width=".7"/><path d="M${f(x - 5)} ${f(y - 7)}Q${f(x)} ${f(y - 12)} ${f(x + 5)} ${f(y - 7)}Z" fill="${c}"/><path d="M${f(x - 1.7)} ${f(y - 7.2)}Q${f(x)} ${f(y - 11.6)} ${f(x + 1.7)} ${f(y - 7.2)}Z" fill="#fff"/><rect x="${f(x + 1.5)}" y="${f(y - 1)}" width="5" height="2" rx=".6" fill="${c}" opacity=".85" transform="rotate(20 ${f(x + 1.5)} ${f(y)})"/>` }
// Liegende Person auf einem Handtuch (Draufsicht, leicht schräg)
function sunbather(x, y, towel, trunks, flip = 1) {
  return `<g transform="translate(${f(x)} ${f(y)}) scale(${flip} 1) rotate(-27)"><rect x="-4.6" y="-1.6" width="9.2" height="3.2" rx=".5" fill="${towel}"/><path d="M-4.6-.6h9.2M-4.6.6h9.2" stroke="#fff" stroke-width=".35" opacity=".7"/><path d="M-3.2 0H2.6" stroke="#f1c7a5" stroke-width="1.5" stroke-linecap="round"/><path d="M-.6 0H.6" stroke="${trunks}" stroke-width="1.7"/><path d="M1.4-.5L3.6-.7M1.4.5L3.6.7" stroke="#f1c7a5" stroke-width=".55" stroke-linecap="round"/><circle cx="-3.6" cy="0" r="1.05" fill="#f1c7a5"/><path d="M-4.6-.5a1.05 1.05 0 0 1 0 1" fill="#5b3a1e"/></g>`;
}
// Ringe aus Flachwasser, Schaum, Felskante und Oberfläche für kleine Inseln; ohne edge flacher Sandstrand
function isletBody(x, y, rx, ry, top, edge, seed) {
  const blob = (k, dy = 0, j = .08) => { let d = ""; for (let i = 0; i < 40; i++) { const a = i / 40 * Math.PI * 2, r = 1 + j * Math.sin(3 * a + seed) + j * .6 * Math.sin(5 * a + seed * 2); d += (i ? "L" : "M") + f(x + Math.cos(a) * rx * k * r) + " " + f(y + dy + Math.sin(a) * ry * k * r) } return d + "Z" };
  if (!edge) return `<path d="${blob(1.5, 0, .05)}" fill="#93e6f0" opacity=".4"/><path d="${blob(1.32, 0, .06)}" fill="#a8eef0" opacity=".45"/><path d="${blob(1.18, 0, .07)}" fill="#c0f4ee" opacity=".6"/><path d="${blob(1.06)}" fill="#e2c288" stroke="#fff" stroke-width="1.5"/><path d="${blob(1)}" fill="${top}"/>`;
  return `<path d="${blob(1.55, 3, .05)}" fill="#9be7f1" opacity=".55"/><path d="${blob(1.25, 2.5, .06)}" fill="#c4f3f2" opacity=".6"/><path d="${blob(1.04, 4.5)}" fill="${shade(edge, -.3)}"/><path d="${blob(1.04, 2.8)}" fill="${edge}"/><path d="${blob(1.07, .8)}" fill="#fff" opacity=".8"/><path d="${blob(1)}" fill="${top}"/>`;
}
// Felsige Leuchtturm-Insel mit Wärterhaus
function lighthouseIslet(x, y) {
  let s = isletBody(x, y, 26, 11, "#a9b2bd", "#7b8591", 1.3);
  s += `<path d="${(() => { let d = ""; for (let i = 0; i < 30; i++) { const a = i / 30 * Math.PI * 2, r = 1 + .1 * Math.sin(4 * a + 1); d += (i ? "L" : "M") + f(x - 6 + Math.cos(a) * 15 * r) + " " + f(y - 1 + Math.sin(a) * 6 * r) } return d + "Z" })()}" fill="#8fcf6e"/>`;
  for (const [dx, dy, k] of [[-20, 2, .8], [19, 3, .9], [-12, 8, .6], [24, -2, .5], [8, 9, .55]]) s += rock(x + dx, y + dy, k);
  // Wärterhaus mit rotem Dach
  const hx = x - 13, hy = y - 1;
  s += `<path d="M${hx - 5} ${hy}V${hy - 5}L${hx} ${hy - 7.2}V${hy - 2.2}Z" fill="#e5e7eb"/><path d="M${hx} ${hy - 2.2}V${hy - 7.2}L${hx + 6} ${hy - 4.8}V${hy + .2}Z" fill="#cbd5e1"/><path d="M${hx - 5.8} ${hy - 4.6}L${hx - .8} ${hy - 11}L${hx + 6.6} ${hy - 8}L${hx + 6.6} ${hy - 4.4}L${hx} ${hy - 7.6}Z" fill="#b91c1c"/><path d="M${hx - .8} ${hy - 11}L${hx} ${hy - 7.6}L${hx - 5.8} ${hy - 4.6}Z" fill="#dc2626"/><rect x="${hx + 2}" y="${hy - 4}" width="1.6" height="2.6" fill="#1e3a8a" transform="skewY(22)" transform-origin="${hx + 2} ${hy - 4}"/><rect x="${hx - 3.4}" y="${hy - 4.4}" width="1.6" height="1.6" fill="#fde68a"/>`;
  s += bush(x - 4, y + 4, .55) + bush(x - 20, y - 2, .5, "#4caf50");
  // kleiner Bootssteg mit Ruderboot
  s += `<path d="M${x + 14} ${y + 5}l9 4.5l-1.6.8l-9-4.5z" fill="#b07f4e" stroke="#7a5634" stroke-width=".4"/><g transform="translate(${x + 27} ${y + 12})"><path d="M-4.5 0Q0 2.6 4.5 0L3.6-1.4H-3.6Z" fill="#f97316"/><path d="M-3.6-1.4H3.6" stroke="#7c2d12" stroke-width=".4"/></g>`;
  s += lighthouse(x + 6, y + 1);
  return s;
}
// Badeinsel: Sandstrand, Leute auf Handtüchern, Schirme, Rettungsturm
function beachIslet(x, y) {
  let s = isletBody(x, y, 34, 12, "#fbe7b6", null, 2.1);
  s += `<path d="${(() => { let d = ""; for (let i = 0; i < 30; i++) { const a = i / 30 * Math.PI * 2; d += (i ? "L" : "M") + f(x - 14 + Math.cos(a) * 12) + " " + f(y - 3 + Math.sin(a) * 4.6) } return d + "Z" })()}" fill="#86d273"/>`;
  s += palm(x - 20, y - 2, .75) + palm(x - 9, y - 4, .65, -1) + bush(x - 15, y + 1, .5);
  // Rettungsturm
  const tx = x + 22, ty = y - 2;
  s += `<path d="M${tx - 3} ${ty}L${tx - 2} ${ty - 9}M${tx + 3} ${ty}L${tx + 2} ${ty - 9}M${tx - 2.6} ${ty - 4}H${tx + 2.6}" stroke="#f8fafc" stroke-width=".8"/><rect x="${tx - 3.4}" y="${ty - 14}" width="6.8" height="5" fill="#ef4444"/><rect x="${tx - 2.4}" y="${ty - 13}" width="4.8" height="2" fill="#fde68a"/><path d="M${tx - 4.4} ${ty - 14}L${tx} ${ty - 16.6}L${tx + 4.4} ${ty - 14}Z" fill="#f8fafc"/><path d="M${tx} ${ty - 16.6}v-4" stroke="#334155" stroke-width=".4"/><path d="M${tx} ${ty - 20.6}l3 .9l-3 .9z" fill="#ef4444"/>`;
  s += umbrella(x + 4, y + 2, "#3b82f6") + umbrella(x - 4, y + 6, "#ef4444") + umbrella(x + 13, y + 6, "#f59e0b");
  s += sunbather(x + 6, y + 4, "#f472b6", "#1e3a8a") + sunbather(x - 2, y + 8, "#22d3ee", "#dc2626", -1) + sunbather(x + 15, y + 8, "#a78bfa", "#16a34a") + sunbather(x - 13, y + 7, "#fde047", "#0f172a", -1);
  // Wasserball und Sandburg
  s += `<circle cx="${x + 25}" cy="${y + 7}" r="1.5" fill="#fff"/><path d="M${x + 23.5} ${y + 7}a1.5 1.5 0 0 1 1.5-1.5v1.5z" fill="#ef4444"/><path d="M${x + 25} ${y + 8.5}a1.5 1.5 0 0 0 1.5-1.5h-1.5z" fill="#3b82f6"/>`;
  s += `<path d="M${x - 24} ${y + 6}h5v-2h-1v-1.4h-1v1.4h-1v-1.4h-1v1.4h-1z" fill="#d9b77a"/>`;
  return s;
}
// ---------- Strand: flacher Sand rundherum, der über nassen Sand und Schaum ins Flachwasser ausläuft ----------
const bell = (v, m, w) => Math.exp(-((v - m) ** 2) / (2 * w * w)), step = (a, b, v) => { const k = Math.max(0, Math.min(1, (v - a) / (b - a))); return k * k * (3 - 2 * k) };
const harbour = (x, y) => bell(x, 2, .62) * step(2.8, 3.6, y); // Hafenbecken vor dem Kai bleibt frei
function beach({ dry, wet, amp, seed, shoal, extra = "" }) {
  let s = "";
  const w = shoal.length;
  for (const [d, c, o] of shoal) s += `<path d="${shore((x, y) => dry(x, y) + d, amp * 1.25, seed)}" fill="${c}" opacity="${o}"/>`;
  s += `<path d="${shore((x, y) => dry(x, y) + wet + .13, amp, seed + .35)}" fill="none" stroke="#fff" stroke-width=".9" opacity=".55" stroke-dasharray="26 7 11 5"/>`;
  s += `<path d="${shore((x, y) => dry(x, y) + wet, amp, seed)}" fill="#e2c288" stroke="#fff" stroke-width="2" stroke-linejoin="round"/>`;
  s += `<path d="${shore((x, y) => dry(x, y) + wet * .45, amp, seed)}" fill="#edd39c"/>`;
  s += `<path d="${shore(dry, amp, seed)}" fill="url(#isand)"/>`;
  return s + extra;
}
const SHOAL = [[.62, "#6fd3ea", .3], [.52, "#7fdcee", .3], [.42, "#93e6f0", .35], [.33, "#a8eef0", .4], [.24, "#c0f4ee", .5]];
const grain = (n, k0, ok) => { let s = ""; for (let i = 0; i < n; i++) { const [x, y] = ok(rnd(i + k0), rnd(i + k0 + 77), i); const p = P(x, y); s += `<circle cx="${f(p[0])}" cy="${f(p[1])}" r="${f(.3 + rnd(i + k0 + 5) * .3)}" fill="${i % 3 ? "#d9b877" : "#fff6dc"}"/>` } return s };
const duneGrass = (x, y, s = 1) => `<g transform="translate(${f(x)} ${f(y)}) scale(${s})"><ellipse rx="5" ry="1.7" cy=".4" fill="#e6c98d"/><path d="M-2.6 0Q-3.4-3-5-4.4M-1.4 0Q-1.7-4-2.6-6M0 0Q.2-4 .2-6.8M1.3 0Q1.9-3.8 3-5.6M2.4 0Q3.4-2.6 5-3.8" stroke="#7fa650" stroke-width=".75" fill="none" stroke-linecap="round"/><path d="M-.7 0Q-.9-3-1.3-5M.7 0Q1.2-3 1.7-4.6" stroke="#a9c56a" stroke-width=".6" fill="none" stroke-linecap="round"/></g>`;
const shell = (x, y, c) => `<path d="M${f(x - 1)} ${f(y)}q1-1.8 2 0z" fill="${c}"/>`;
const drift = (x, y) => `<path d="M${f(x - 4)} ${f(y + 1)}Q${f(x)} ${f(y - 1.2)} ${f(x + 4.5)} ${f(y - .4)}M${f(x + 1)} ${f(y - .5)}l1.6-2" stroke="#a88a63" stroke-width="1.1" fill="none" stroke-linecap="round"/>`;
const STRAND = process.env.STRAND || "B";
const STYLES = {
  // A: ruhiger, gleichmäßiger Sandstreifen, vorne wie hinten
  A: { body: () => beach({ dry: (x, y) => .82 - .12 * harbour(x, y), wet: .13, amp: .08, seed: 0, shoal: SHOAL }), top: () => "" },
  // B: vorne deutlich breiterer Badestrand mit mehr Leben
  B: { body: () => { const dry = (x, y) => .78 + .3 * step(4.6, 5.6, x) * step(-.6, 1.2, y) + .16 * step(3.1, 4.4, y) * step(2.9, 4, x) + .1 * step(3, 3.6, y) * step(1.2, .2, x) - .1 * harbour(x, y); return beach({ dry, wet: .14, amp: .07, seed: 0, shoal: SHOAL.map(([d, c, o]) => [d * 1.12, c, o]) }) },
    top: () => {
      let s = "";
      const at = (x, y, u, t, tr, fl) => { s += sunbather(...P(x + .13, y + .12), t, tr, fl) + umbrella(...P(x, y), u) };
      at(5.86, .25, "#3b82f6", "#fde047", "#dc2626", 1); at(5.98, .8, "#f59e0b", "#f472b6", "#1e3a8a", -1); at(5.95, 3.0, "#22c55e", "#fde047", "#0f172a", 1); at(4.75, 3.86, "#ef4444", "#a78bfa", "#16a34a", 1); at(3.85, 3.84, "#3b82f6", "#fde047", "#dc2626", -1); at(.35, 3.72, "#f59e0b", "#22d3ee", "#1e3a8a", 1);
      { const [x, y] = P(5.98, 1.45); s += `<circle cx="${f(x)}" cy="${f(y)}" r="1.4" fill="#fff"/><path d="M${f(x - 1.4)} ${f(y)}a1.4 1.4 0 0 1 1.4-1.4v1.4z" fill="#ef4444"/><path d="M${f(x)} ${f(y + 1.4)}a1.4 1.4 0 0 0 1.4-1.4h-1.4z" fill="#3b82f6"/>` }
      s += palm(...P(5.72, .55), .7, -1) + palm(...P(5.35, 3.72), .72);
      return s } },
  // C: Naturstrand mit Dünengras, Felsen, Treibholz und kleinen Buchten
  C: { body: () => beach({ dry: (x, y) => .82 + .07 * Math.sin(x * 2.3 + 1) * step(2.8, 3.4, y) + .1 * Math.sin(y * 2.6 + .4) * step(4.6, 5.4, x) - .12 * harbour(x, y), wet: .15, amp: .13, seed: .6, shoal: SHOAL.map(([d, c, o]) => [d * 1.2, c, o]) }),
    top: () => {
      let s = "";
      for (const [x, y, k] of [[-.62, 1.05, .7], [-.6, 2.35, .8], [-.45, 3.55, .8], [.35, 3.66, .9], [1.2, 3.68, .7], [2.85, 3.66, .9], [3.65, 3.7, .75], [4.55, 3.68, .9], [5.3, 3.62, .9], [5.66, 3.35, .8], [5.68, 2.75, .9], [5.66, 1.45, .8], [5.68, .75, .9], [5.62, .05, .8], [4.6, -.66, .7], [1.1, -.66, .7]]) s += duneGrass(...P(x, y), k);
      s += drift(...P(5.85, .45)) + drift(...P(4.0, 3.86)) + drift(...P(.75, 3.82));
      [[5.86, 1.25], [5.9, 3.0], [4.9, 3.84], [2.95, 3.86], [.1, 3.78], [5.8, -.1]].forEach(([x, y], i) => { s += shell(...P(x, y), ["#fff", "#f7c9b6", "#f3e3ff"][i % 3]) });
      for (const [x, y, k] of [[6.12, .02, .95], [6.22, .22, .6], [6.02, 3.45, .9], [5.8, 3.78, .6], [3.35, 4.02, .65], [-.35, 3.95, .95], [-.05, 4.03, .6], [6.1, 1.1, .5]]) s += rock(...P(x, y), k);
      return s } },
};
function islandBase(o = {}) {
  let s = `<defs><radialGradient id="isea" cx=".5" cy=".5" r=".72"><stop offset="0" stop-color="#7fdcef"/><stop offset=".5" stop-color="#3db2e0"/><stop offset="1" stop-color="#1f7fc4"/></radialGradient><linearGradient id="igr" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#9be27f"/><stop offset=".6" stop-color="#77c95f"/><stop offset="1" stop-color="#5cb352"/></linearGradient><linearGradient id="icl" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#b98a55"/><stop offset=".5" stop-color="#9a6b3e"/><stop offset="1" stop-color="#6e4a2a"/></linearGradient><linearGradient id="isand" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fbeac0"/><stop offset="1" stop-color="#f2d596"/></linearGradient></defs>`;
  // Ohne Meer-Fläche: die App malt das Meer selbst, auch über den Bildrand hinaus
  if (!o.clear && !o.noSeaRect) s += `<rect width="${VW}" height="${VH}" fill="url(#isea)"/>`;
  // Glitzern auf dem Wasser
  if (!o.clear) for (let k = 0; k < 26; k++) { const x = rnd(k) * VW, y = rnd(k + 50) * VH; s += `<path d="M${f(x)} ${f(y - 1.4)}l.9 1.4l-.9 1.4l-.9-1.4z" fill="#fff" opacity="${f(.25 + rnd(k + 9) * .35)}"/>` }
  s += STYLES[STRAND].body();
  s += `<path d="${coast(.5, .1, 0, 2)}" fill="url(#igr)" stroke="#5aa84a" stroke-width=".8"/>`;
  // Grasbüschel
  for (let k = 0; k < 70; k++) { const x = -.45 + rnd(k + 200) * (GX - .1), y = -.45 + rnd(k + 300) * (GY - .1); const fx = x - Math.round(x), fy = y - Math.round(y); if (Math.abs(fx) < .45 && Math.abs(fy) < .45) continue; if (Math.abs(fx) > .38 && Math.abs(fy) > .38) { } const [px, py] = P(x, y); s += `<path d="M${f(px - 1)} ${f(py)}l.6-2M${f(px)} ${f(py)}v-2.4M${f(px + 1)} ${f(py)}l-.5-2" stroke="#4f9a3f" stroke-width=".45"/>` }
  // Straßen (Asphalt mit Mittellinie und Gehweg)
  const line = (x0, y0, x1, y1, st) => { const a = P(x0, y0), b = P(x1, y1); return `<path d="M${f(a[0])} ${f(a[1])}L${f(b[0])} ${f(b[1])}" ${st}/>` };
  const roads = [];
  for (let k = .5; k < GX - 1; k++) roads.push([k, -.42, k, GY - .58]);
  for (let k = .5; k < GY - 1; k++) roads.push([-.42, k, GX - .58, k]);
  for (const r of roads) s += line(...r, `stroke="#e3ddd0" stroke-width="9.5" stroke-linecap="round"`);
  for (const r of roads) s += line(...r, `stroke="#5f6877" stroke-width="7" stroke-linecap="round"`);
  for (const r of roads) s += line(...r, `stroke="#f8fafc" stroke-width=".6" stroke-dasharray="3 3" opacity=".8"`);
  // Grundstücke
  for (let gx = 0; gx < GX; gx++) for (let gy = 0; gy < GY; gy++) {
    const pts = [P(gx - .4, gy - .4), P(gx + .4, gy - .4), P(gx + .4, gy + .4), P(gx - .4, gy + .4)];
    s += `<path d="M${pts.map(p => f(p[0]) + " " + f(p[1])).join("L")}Z" fill="#7cc46c" stroke="#5fa356" stroke-width=".6"/>`;
  }
  // Wald und Büsche am hinteren Rand, Blumen und Büsche am Strandweg
  for (let i = 0; i < GX; i++) { const [x, y] = P(i + .1, -.68); s += tree2(x, y, .8 + rnd(i) * .25, i) }
  for (let j = 0; j < GY; j++) { const [x, y] = P(-.68, j + .2); s += tree2(x, y, .75 + rnd(j + 7) * .25, j + 1) }
  for (const [x0, y0, k] of [[1.5, -.62, 1], [3.5, -.6, 2], [-.6, 1.5, 3], [-.62, .5, 4], [5.55, .5, 5], [5.55, 2.5, 6], [3.5, 3.58, 7], [.5, 3.58, 8], [4.5, 3.56, 9]]) { const [x, y] = P(x0, y0); s += (k % 2 ? bush(x, y, .7) : "") + flowers(x + 3, y + 1, k) }
  // Palmen und Strandleben
  s += palm(...P(-.6, 2.9), .8) + palm(...P(2.4, -.66), .85, -1) + palm(...P(5.62, 1.1), .85) + palm(...P(5.6, 3.1), .8, -1) + palm(...P(.9, 3.66), .8) + palm(...P(4.1, 3.66), .85, -1) + palm(...P(-.66, -.4), .8);
  // Strandtücher mit Sonnenbadenden neben den Schirmen am Ostufer
  s += sunbather(...P(5.76, 1.7), "#fde047", "#2563eb") + sunbather(...P(5.8, 2.56), "#f472b6", "#16a34a", -1) + sunbather(...P(3.3, 3.78), "#22d3ee", "#dc2626");
  s += umbrella(...P(5.66, 1.9), "#ef4444") + umbrella(...P(5.7, 2.35), "#3b82f6") + umbrella(...P(3.1, 3.7), "#f59e0b");
  s += STYLES[STRAND].top();
  // Felsen im Wasser und kleine Nachbarinsel
  s += rock(...P(6.75, -.5), 1) + rock(...P(6.6, -.1), .6) + rock(...P(-1.25, 3.3), .8) + rock(...P(4.2, -1.45), .7);
  { const [x, y] = P(.6, -1.75); s += `<ellipse cx="${f(x)}" cy="${f(y)}" rx="19" ry="7.8" fill="#93e6f0" opacity=".4"/><ellipse cx="${f(x)}" cy="${f(y)}" rx="16" ry="6.4" fill="#c0f4ee" opacity=".6"/><ellipse cx="${f(x)}" cy="${f(y)}" rx="13.2" ry="5.3" fill="#e2c288" stroke="#fff" stroke-width="1.1"/><ellipse cx="${f(x)}" cy="${f(y)}" rx="12" ry="4.6" fill="#f6e2b0"/><ellipse cx="${f(x - 1)}" cy="${f(y - .6)}" rx="7" ry="2.6" fill="#86d273"/>` + palm(x + 1, y - .5, .7) + bush(x - 5, y, .5) }
  // Steg mit Segelboot (rechts)
  { const w = .09; const pl = (x0, x1, z) => [P(x0, 2.2 - w), P(x1, 2.2 - w), P(x1, 2.2 + w), P(x0, 2.2 + w)].map(p => f(p[0]) + " " + f(p[1] - z)).join("L");
    for (let i = 0; i <= 4; i++) { const p = P(5.7 + i * .2, 2.2 + w); s += `<rect x="${f(p[0] - .5)}" y="${f(p[1] - 2)}" width="1" height="4" fill="#5e3f24"/>` }
    s += `<path d="M${pl(5.6, 6.55, 1.5)}Z" fill="#b07f4e" stroke="#7a5634" stroke-width=".5"/>` + boat(...P(6.72, 2.62), .7) }
  // Kai am Hafen
  const q = [P(1.55, 3.4), P(2.45, 3.4), P(2.45, 3.95), P(1.55, 3.95)];
  s += `<path d="M${q.map(p => f(p[0]) + " " + f(p[1] + 5)).join("L")}Z" fill="#5b6470" stroke="#fff" stroke-width="1" stroke-opacity=".7"/><path d="M${q.map(p => f(p[0]) + " " + f(p[1])).join("L")}Z" fill="#a3abb5" stroke="#5b6470" stroke-width=".6"/>`;
  for (let i = 0; i < 4; i++) { const b = P(1.65 + i * .25, 3.93); s += `<circle cx="${f(b[0])}" cy="${f(b[1])}" r="1" fill="#1f2937"/>` }
  if (!o.clear) s += lighthouseIslet(342, 72) + beachIslet(88, 270);
  return s;
}
// ---------- Leben auf der Insel: Containerschiffe, Autos, Leute ----------
// Alle Wege in Rasterkoordinaten; Tiefe = x + y (wie die Gebäude), damit nichts über ein Gebäude läuft.
const SHIP_DOCK = { dur: 48, pts: [[-4.5, 4.35], [2, 4.35], [2, 4.35], [9, 4.35]], times: [0, .3, .55, 1] };
const SHIP_FAR = { dur: 70, pts: [[-1.9, -5], [-1.9, 7]] };
const CARS = [
  { c: "#ef4444", v: .32, route: [[.5, .5], [4.5, .5], [4.5, 2.5], [.5, 2.5]], loop: 1 },
  { c: "#2563eb", v: .28, route: [[3.5, 2.5], [3.5, .5], [1.5, .5], [1.5, 2.5]], loop: 1, off: .4 },
  { c: "#f8fafc", v: .3, park: 1, route: [[.5, 2.5], [4.5, 2.5], [4.5, 2.22], [4.76, 2.22, 14], [4.5, 2.22], [4.5, .5], [2.5, .5], [2.5, 2.5]], loop: 1 },
  { c: "#16a34a", v: .27, park: 1, off: .5, route: [[1.5, .5], [4.5, .5], [4.5, 1.78], [5.24, 1.78, 16], [4.5, 1.78], [4.5, 2.5], [1.5, 2.5]], loop: 1 },
  { c: "#facc15", v: .26, route: [[2.5, -.4], [2.5, 3.4], [2.5, -.4]], loop: 1, off: .6 },
];
const WALKERS = [ // Leute aus dem Parlament, Einkäufer, Spaziergänger
  { c: "#1e3a8a", v: .16, route: [[4, .44], [4, .58], [1.6, .58], [1.6, 1.42], [3.4, 1.42], [3.4, .58], [4, .58]] },
  { c: "#9f1239", v: .14, route: [[4, .44], [4, .58], [4.42, .58], [4.42, 2.4], [4.42, .58], [4, .58]], off: .3 },
  { c: "#166534", v: .15, route: [[4.62, 2.42], [4.62, 2.58], [3.9, 2.58], [3.9, 2.45], [3.9, 2.58], [4.62, 2.58]] },
  { c: "#f59e0b", v: .12, route: [[-.3, 1.58], [5.3, 1.58], [-.3, 1.58]], off: .2 },
  { c: "#7c3aed", v: .13, route: [[.58, -.3], [.58, 3.3], [.58, -.3]], off: .5 },
  { c: "#ea580c", v: .1, route: [[1.7, 3.42], [2.3, 3.42], [2.3, 3.62], [1.7, 3.62]], loop: 1 },
  { c: "#0ea5e9", v: .11, route: [[3.6, 3.42], [4.4, 3.42], [4.4, 2.6], [3.6, 2.6]], loop: 1, off: .5 },
];
// Position auf einer Route mit Wartezeiten; liefert [x, y, dx, dy]
function routeAt(r, t) {
  const segs = []; let total = 0;
  const pts = r.loop ? [...r.route, r.route[0]] : r.route;
  for (let i = 0; i < pts.length; i++) {
    if (pts[i][2]) { segs.push({ w: pts[i][2], a: pts[i], b: pts[i] }); total += pts[i][2] }
    if (i < pts.length - 1) { const d = Math.hypot(pts[i + 1][0] - pts[i][0], pts[i + 1][1] - pts[i][1]) / r.v; segs.push({ w: d, a: pts[i], b: pts[i + 1] }); total += d }
  }
  let rest = ((t + (r.off || 0) * total) % total + total) % total;
  let last = [1, 0];
  for (const sg of segs) {
    const dx = sg.b[0] - sg.a[0], dy = sg.b[1] - sg.a[1];
    if (dx || dy) last = [dx, dy];
    if (rest <= sg.w) { const k = sg.w ? rest / sg.w : 0; return [sg.a[0] + dx * k, sg.a[1] + dy * k, ...last, dx || dy ? -1 : k] }
    rest -= sg.w;
  }
  const e = pts[pts.length - 1]; return [e[0], e[1], ...last, -1];
}
function routeLen(p) { let l = 0; for (let i = 1; i < p.length; i++)l += Math.hypot(p[i][0] - p[i - 1][0], p[i][1] - p[i - 1][1]); return l - 1e-6 }
function shipAt(t) {
  const d = SHIP_DOCK, f = (t / d.dur) % 1; let i = 0; while (i < d.times.length - 2 && f > d.times[i + 1]) i++;
  const k = (f - d.times[i]) / (d.times[i + 1] - d.times[i]), a = d.pts[i], b = d.pts[i + 1];
  return [a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k];
}
// Liste der beweglichen Dinge zum Zeitpunkt t (Sekunden)
function lifeObjects(t) {
  const o = [];
  const [sx, sy] = shipAt(t); o.push({ k: "ship", x: sx, y: sy, ax: 1, big: 1 });
  const ff = (t / SHIP_FAR.dur) % 1, a = SHIP_FAR.pts[0], b = SHIP_FAR.pts[1];
  o.push({ k: "ship", x: a[0], y: a[1] + (b[1] - a[1]) * ff, ax: 0, big: 0 });
  for (const c of CARS) { const [x, y, dx, dy, wf] = routeAt(c, t);
    if (c.park && wf >= 0) { // geparkt: Fahrer steigt aus, geht ins Einkaufszentrum und kommt zurück
      const path = [[x - .1, y], [4.62, y], [4.62, 2.44], [4.15, 2.44]];
      const go = wf < .08 ? -1 : wf < .4 ? (wf - .08) / .32 : wf < .6 ? -1 : wf < .92 ? 1 - (wf - .6) / .32 : -1;
      if (go >= 0) { const [px, py] = routeAt({ route: path, v: 1 }, go * routeLen(path)); o.push({ k: "person", x: px, y: py, c: c.c === "#f8fafc" ? "#be185d" : "#0f766e", step: Math.floor(t * 4) % 2 }) }
    } const ax = Math.abs(dx) >= Math.abs(dy) ? 1 : 0; const sg = ax ? Math.sign(dx) : Math.sign(dy); const lane = .06 * sg; o.push({ k: "car", x: ax ? x : x - lane, y: ax ? y + lane : y, ax, c: c.c, dir: sg < 0 ? -1 : 1 }) }
  for (const w of WALKERS) { const [x, y] = routeAt(w, t); o.push({ k: "person", x, y, c: w.c, step: Math.floor(t * 4 + x * 9) % 2 }) }
  for (let i = 0; i < 2; i++) { const a = t * .35 + i * Math.PI; o.push({ k: "duck", x: 5 + .1 * Math.cos(a) + .02, y: 1 + .07 * Math.sin(a) + .02, d: 6.05 }) }
  return o;
}
// Iso-Quader in Rasterkoordinaten (Breite/Länge in Kacheln, Höhe in Pixel)
function isoBox(x0, y0, x1, y1, z0, z1, c, top, side) {
  const q = (x, y, z) => { const p = P(x, y); return f(p[0]) + " " + f(p[1] - z) };
  return `<path d="M${q(x0, y1, z0)}L${q(x1, y1, z0)}L${q(x1, y1, z1)}L${q(x0, y1, z1)}Z" fill="${c}"/><path d="M${q(x1, y1, z0)}L${q(x1, y0, z0)}L${q(x1, y0, z1)}L${q(x1, y1, z1)}Z" fill="${side}"/><path d="M${q(x0, y0, z1)}L${q(x1, y0, z1)}L${q(x1, y1, z1)}L${q(x0, y1, z1)}Z" fill="${top}"/>`;
}
const SHADE = { "#16a34a": "#15803d", "#ef4444": "#b91c1c", "#2563eb": "#1e40af", "#f8fafc": "#cbd5e1", "#facc15": "#ca8a04" };
function lifeSvg(o) {
  if (o.k === "car") { // gleiche Größe wie die geparkten Autos der Parkplatz-Grafik
    const L = .088, W = .048, { x, y } = o, d = o.dir || 1;
    const R = (u0, u1, v0, v1) => { const q = o.ax ? [x + u0 * d, y + v0, x + u1 * d, y + v1] : [x + v0, y + u0 * d, x + v1, y + u1 * d]; return [Math.min(q[0], q[2]), Math.min(q[1], q[3]), Math.max(q[0], q[2]), Math.max(q[1], q[3])] };
    const sh = o.ax ? [x - L - .01, y - W + .02, x + L + .03, y + W + .03] : [x - W + .02, y - L - .01, x + W + .03, y + L + .03];
    const pt = (a, b) => { const p = P(a, b); return f(p[0]) + " " + f(p[1]) };
    const dk = SHADE[o.c] || o.c, top = { "#ef4444": "#f87171", "#2563eb": "#3b82f6", "#f8fafc": "#ffffff", "#facc15": "#fde047", "#16a34a": "#22c55e" }[o.c] || o.c;
    let s = `<path d="M${pt(sh[0], sh[1])}L${pt(sh[2], sh[1])}L${pt(sh[2], sh[3])}L${pt(sh[0], sh[3])}Z" fill="#000" opacity=".2"/>`;
    s += isoBox(...R(-L * .8, L * .8, -W * .92, W * .92), 0, .9, "#1f2937", "#1f2937", "#111827");
    s += isoBox(...R(-L, L, -W, W), .7, 2.2, o.c, top, dk);
    s += isoBox(...R(-L * .55, L * .35, -W * .82, W * .82), 2.2, 3.6, "#cfe8ff", top, "#8fb8e0");
    for (const v of [[-W * .8, -W * .35], [W * .35, W * .8]]) s += isoBox(...R(L * .9, L, ...v), 1.2, 1.9, "#fff3b0", "#fff3b0", "#fde68a");
    for (const v of [[-W * .8, -W * .4], [W * .4, W * .8]]) s += isoBox(...R(-L, -L * .9, ...v), 1.2, 1.8, "#dc2626", "#ef4444", "#b91c1c");
    return s;
  }
  if (o.k === "ship") { // Containerschiff mit bunten Containern, Brücke hinten
    const L = o.big ? .62 : .5, W = o.big ? .13 : .11, { x, y } = o; const ax = o.ax;
    const R = (u0, u1, v0, v1) => ax ? [x + u0, y + v0, x + u1, y + v1] : [x + v0, y + u0, x + v1, y + u1];
    let s = `<path d="M${(() => { const a = P(...(ax ? [x - L - .05, y + W + .06] : [x + W + .06, y - L - .05])), b = P(...(ax ? [x + L + .1, y + W + .06] : [x + W + .06, y + L + .1])); return f(a[0]) + " " + f(a[1] + 1) + "Q" + f((a[0] + b[0]) / 2) + " " + f((a[1] + b[1]) / 2 + 4) + " " + f(b[0]) + " " + f(b[1] + 1) })()}" stroke="#e0f4ff" stroke-width="1" fill="none" opacity=".7"/>`;
    s += isoBox(...R(-L, L, -W, W), -1, 3, "#1f2937", "#334155", "#111827");
    s += isoBox(...R(L, L + .08, -W * .6, W * .6), -1, 3, "#1f2937", "#334155", "#111827");
    const cols = ["#ef4444", "#2563eb", "#f59e0b", "#16a34a", "#f8fafc", "#0ea5e9", "#a855f7"];
    const n = o.big ? 5 : 4, seg = (2 * L - .2) / n;
    for (let i = 0; i < n; i++) for (let j = 0; j < 2; j++) { const u0 = -L + .2 + i * seg; s += isoBox(...R(u0, u0 + seg - .015, -W + .02 + j * W, -.005 + j * W), 3 + (i % 2) * 0, 5.5 + ((i + j) % 2) * 2.5, cols[(i * 2 + j + (o.big ? 0 : 3)) % 7], shade(cols[(i * 2 + j + (o.big ? 0 : 3)) % 7], .2), shade(cols[(i * 2 + j + (o.big ? 0 : 3)) % 7], -.25)) }
    s += isoBox(...R(-L + .02, -L + .17, -W * .8, W * .8), 3, 10, "#f8fafc", "#e2e8f0", "#cbd5e1");
    const fpt = P(...(ax ? [x - L + .1, y] : [x, y - L + .1])); s += `<rect x="${f(fpt[0] - .8)}" y="${f(fpt[1] - 14)}" width="1.6" height="4" fill="#ef4444"/>`;
    return s;
  }
  if (o.k === "person") { const p = P(o.x, o.y); const l = o.step ? .7 : -.7; return `<g transform="translate(${f(p[0])} ${f(p[1])})"><path d="M-.5 0L${-.5 + l * .5}-2M.5 0L${.5 - l * .5}-2" stroke="#334155" stroke-width=".7"/><path d="M-1.1-4.6H1.1L1-1.8H-1Z" fill="${o.c}"/><circle cy="-5.7" r="1.1" fill="#f1c7a5"/></g>` }
  if (o.k === "duck") { const p = P(o.x, o.y); return `<g transform="translate(${f(p[0])} ${f(p[1])})"><ellipse rx="1.6" ry=".9" fill="#f8fafc"/><circle cx="1" cy="-1" r=".7" fill="#16a34a"/><path d="M1.6-1l.8.2-.8.2z" fill="#f59e0b"/></g>` }
  return "";
}

// ---------- Festland an den Ecken (nur beim weiten Herauszoomen sichtbar) ----------
// Zwei Küsten parallel zum Raster (gx = const): oben links (Städtchen am Strand) und unten rechts (Felder, Windräder).
const MAIN = { tl: { base: -15.8, vb: [-460, -1400, 1400, 1300] }, br: { base: 15.8, vb: [-460, 300, 1400, 1100] } };
function coastG(side, gy) { return side === "tl" ? MAIN.tl.base + .5 * Math.sin(gy * .42 + 1) + .3 * Math.sin(gy * 1.07) + .12 * Math.sin(gy * 2.9) : MAIN.br.base + .5 * Math.sin(gy * .47 + 2) + .3 * Math.sin(gy * 1.21 + 1) + .12 * Math.sin(gy * 3.1) }
function house(gx, gy, c, roof, h = 9, w = .5) {
  const x0 = gx - w / 2, x1 = gx + w / 2, y0 = gy - w / 2, y1 = gy + w / 2;
  const q = (x, y, z) => { const p = P(x, y); return f(p[0]) + " " + f(p[1] - z) };
  let s = `<path d="M${q(x0 - .05, y1 + .08, 0)}L${q(x1 + .08, y1 + .08, 0)}L${q(x1 + .08, y0 - .05, 0)}Z" fill="#0b1220" opacity=".15"/>`;
  s += isoBox(x0, y0, x1, y1, 0, h, c, shade(c, .1), shade(c, -.18));
  // Fenster
  for (let i = 0; i < 2; i++) { const a = P(x0 + w * (.25 + .5 * i), y1); s += `<rect x="${f(a[0] - .9)}" y="${f(a[1] - h * .62)}" width="1.8" height="2" fill="#fde68a" opacity=".9"/>` }
  { const a = P(x1, y0 + w * .5); s += `<rect x="${f(a[0] - .8)}" y="${f(a[1] - h * .62)}" width="1.6" height="2" fill="#93c5fd" opacity=".8"/>` }
  const ap = [(x0 + x1) / 2, (y0 + y1) / 2], rh = h + w * 16;
  s += `<path d="M${q(x0 - .04, y1 + .04, h)}L${q(x1 + .04, y1 + .04, h)}L${q(ap[0], ap[1], rh)}Z" fill="${roof}"/><path d="M${q(x1 + .04, y1 + .04, h)}L${q(x1 + .04, y0 - .04, h)}L${q(ap[0], ap[1], rh)}Z" fill="${shade(roof, -.22)}"/>`;
  return s;
}
function church(gx, gy) {
  const q = (x, y, z) => { const p = P(x, y); return f(p[0]) + " " + f(p[1] - z) };
  let s = house(gx, gy, "#f1ece2", "#9a3412", 11, .7);
  s += isoBox(gx + .2, gy - .45, gx + .5, gy - .15, 0, 30, "#e7e1d4", "#f5f1e8", "#cfc6b4");
  s += `<path d="M${q(gx + .2, gy - .15, 30)}L${q(gx + .5, gy - .15, 30)}L${q(gx + .35, gy - .3, 42)}Z" fill="#475569"/><path d="M${q(gx + .5, gy - .15, 30)}L${q(gx + .5, gy - .45, 30)}L${q(gx + .35, gy - .3, 42)}Z" fill="#334155"/>`;
  return s;
}
function field(gx0, gy0, gx1, gy1, c, stripe) {
  const pts = [P(gx0, gy0), P(gx1, gy0), P(gx1, gy1), P(gx0, gy1)];
  let s = `<path d="M${pts.map(p => f(p[0]) + " " + f(p[1])).join("L")}Z" fill="${c}" stroke="${shade(c, -.15)}" stroke-width=".8"/>`;
  for (let k = gx0 + .2; k < gx1; k += .25) { const a = P(k, gy0 + .05), b = P(k, gy1 - .05); s += `<path d="M${f(a[0])} ${f(a[1])}L${f(b[0])} ${f(b[1])}" stroke="${stripe}" stroke-width=".9" opacity=".55"/>` }
  return s;
}
// Hafenstadt hinter dem Welthafen: Straßenraster mit Häusern, Kirche, Marktplatz, Park, Bahn, Fluss mit Brücken, Jachthafen, Felder am Rand
function hafenstadt(add, side) {
  const q = (x, y, z = 0) => { const p = P(x, y); return f(p[0]) + " " + f(p[1] - z) };
  const quad = (x0, y0, x1, y1, c, o = "") => `<path d="M${q(x0, y0)}L${q(x1, y0)}L${q(x1, y1)}L${q(x0, y1)}Z" fill="${c}" ${o}/>`;
  const line = (a, b, w, c, o = "") => `<path d="M${q(...a)}L${q(...b)}" stroke="${c}" stroke-width="${w}" ${o}/>`;
  const street = (a, b, w = 5) => line(a, b, w + 2.2, "#e3ddd0") + line(a, b, w, "#6b7483") + line(a, b, .5, "#f8fafc", 'stroke-dasharray="3 3" opacity=".7"');
  const walls = ["#fff4dc", "#fbd9b5", "#f6c3b0", "#dfe9f2", "#ffffff", "#f3e2b3", "#e9cdb0"], roofs = ["#c4472f", "#a83a26", "#b8562f", "#8f3a22", "#4a5a6b"];
  let s = "";
  // Felder und Wiesen am Rand der Stadt
  const fc = [["#e2cb70", "#bf9f3e"], ["#9ad676", "#72b254"], ["#cfae6e", "#a48142"], ["#b2de84", "#86c05f"], ["#b9a3d8", "#8f74bb"]];
  for (let gy = -9; gy < 4; gy += 2.2) for (let gx = 19; gx < 31; gx += 2.4) { const k = Math.round(gy * 7 + gx * 3 + 90); s += field(gx, gy, gx + 2.2, gy + 2, ...fc[k % 5]) }
  for (let gy = 4.6; gy < 18; gy += 2.2) for (let gx = 26; gx < 33; gx += 2.4) { const k = Math.round(gy * 9 + gx * 5); s += field(gx, gy, gx + 2.2, gy + 2, ...fc[k % 5]) }
  // Fluss
  { let a = "", b = ""; const R = []; for (let x = 15.2; x <= 36; x += .4) R.push([x, 19.4 + .35 * Math.sin(x * .9)]); const d = "M" + R.map(p => q(...p)).join("L"); s += `<path d="${d}" stroke="#f1dca4" stroke-width="29" fill="none"/><path d="${d}" stroke="#2f9fd6" stroke-width="22" fill="none"/><path d="${d}" stroke="#7fd3ee" stroke-width="12" fill="none" opacity=".45"/><path d="${d}" stroke="#fff" stroke-width=".8" stroke-dasharray="7 13" fill="none" opacity=".7"/>` }
  // Grundfläche der Stadt, Straßen
  s += quad(18.35, 4.6, 24.9, 18.2, "#d9d2bf") + quad(17.2, 11.6, 18, 15.2, "#d9cbb2");
  const gxs = [20.5, 22.7, 24.6], gys = [6.6, 9.2, 13, 15.6, 17.9];
  for (const g of gys) s += street([18, g], [24.6, g]);
  for (const g of gxs) s += street([g, 4.8], [g, 18]);
  s += street([17.2, 13], [18, 13], 7);
  // Küstenstraße noch einmal darüber, Brücke über den Fluss
  s += line([18, 18.5], [18, 20.3], 12, "#b9a888") + line([18, 18.5], [18, 20.3], 7, "#5f6877") + line([18, 3], [18, 24], 7, "#5f6877") + line([18, 3], [18, 24], .6, "#f8fafc", 'stroke-dasharray="3 3" opacity=".8"');
  // Bahnlinie mit Brücke und Zug
  s += line([25.5, -9], [25.5, 46], 5.5, "#a79a86") + line([25.5, -9], [25.5, 46], 4, "#6b5a48", 'stroke-dasharray=".8 1.6"') + line([25.44, -9], [25.44, 46], .5, "#d5dbe3") + line([25.56, -9], [25.56, 46], .5, "#d5dbe3");
  for (let i = 0; i < 5; i++) add(25.5, 9 + i * 1.02, isoBox(25.38, 8.5 + i * 1.02, 25.62, 9.46 + i * 1.02, 1.5, 8, i == 4 ? "#dc2626" : "#f1f5f9", i == 4 ? "#ef4444" : "#fff", i == 4 ? "#991b1b" : "#b6c2d1") + `<path d="M${q(25.38, 9.46 + i * 1.02, 5)}L${q(25.62, 9.46 + i * 1.02, 5)}L${q(25.62, 8.5 + i * 1.02, 5)}" stroke="#1e3a5f" stroke-width="1.6" fill="none"/>`);
  // Marktplatz mit Brunnen und Kirche, Park
  s += quad(18.5, 9.6, 20.1, 12.6, "#eadfc6") + quad(20.9, 9.6, 22.3, 12.6, "#7cc862");
  add(19.3, 9.75, church(19.2, 10.3));
  { const p = P(19.3, 11.7); add(19.3, 11.7, `<ellipse cx="${f(p[0])}" cy="${f(p[1])}" rx="9" ry="4.5" fill="#b9a888"/><ellipse cx="${f(p[0])}" cy="${f(p[1] - 1)}" rx="7.4" ry="3.6" fill="#5cc3ea"/><path d="M${f(p[0])} ${f(p[1] - 1)}v-7M${f(p[0])} ${f(p[1] - 8)}q-5 1-5 6M${f(p[0])} ${f(p[1] - 8)}q5 1 5 6" stroke="#e6f8ff" stroke-width="1" fill="none"/>`) }
  { const p = P(21.6, 11.1); s += `<ellipse cx="${f(p[0])}" cy="${f(p[1])}" rx="17" ry="8" fill="#54bfe6" stroke="#e8dcb5" stroke-width="1.4"/>` }
  for (const [x, y] of [[21.1, 9.8], [21.6, 9.75], [22.1, 9.9], [22.15, 10.6], [22.1, 11.8], [21.1, 12.4], [21.6, 12.4], [22.1, 12.35], [21.05, 11.9], [18.7, 12.4], [19.9, 12.45]]) add(x, y, tree2(...P(x, y), .85, Math.round(x * 9 + y * 5)));
  // Häuserblocks: Reihen an beiden Straßenseiten, dazwischen Gärten
  const xs = [18.35, 20.5, 22.7, 24.6], ys = [4.6, 6.6, 9.2, 13, 15.6, 17.9];
  for (let i = 0; i < 3; i++) for (let j = 0; j < 5; j++) {
    if (j == 2 && i < 2) continue;
    const x0 = xs[i] + (i ? .32 : .15), x1 = xs[i + 1] - .32, y0 = ys[j] + (j ? .32 : .1), y1 = ys[j + 1] - .32;
    s += quad(x0, y0, x1, y1, "#8fd073");
    for (let y = y0 + .3; y <= y1 - .2; y += .62) for (let x = x0 + .3; x <= x1 - .2; x += .62) {
      const k = Math.round(x * 31 + y * 17), r = rnd(k), edge = x < x0 + .5 || y < y0 + .5 || x > x1 - .75 || y > y1 - .75;
      if (!edge || r < .1) { add(x, y, tree2(...P(x, y), .6, k)); continue }
      add(x, y, house(x, y, walls[k % 7], roofs[(k * 3) % 5], 9 + r * 9, .5));
    }
  }
  // Jachthafen an der Flussmündung
  { const c = coastG(side, 17); s += quad(c - 1.9, 16.35, c + .3, 16.5, "#b98a56") + quad(c - 1.9, 17.55, c + .3, 17.7, "#b98a56");
    for (let i = 0; i < 4; i++) for (const y of [16.75, 17.95]) add(c - .4 - i * .45, y, boat(...P(c - .35 - i * .45, y), .5)) }
  // Hafenkontore und Lager entlang der Küstenstraße
  for (const [y, c, r] of [[6.2, "#b4553a", "#46606a"], [7.2, "#d9a35b", "#7a3b2a"], [8.2, "#b4553a", "#46606a"], [15.6, "#d9a35b", "#7a3b2a"], [16.4, "#b4553a", "#46606a"]]) add(17.3, y, house(17.35, y, c, r, 15, .74));
  return s;
}
function mainland(side) {
  const tl = side === "tl", [vx, vy, vw, vh] = MAIN[side].vb;
  const g0 = tl ? -60 : -10, g1 = tl ? 10 : 60, far = tl ? -60 : 60;
  const line = (off, dz = 0) => { let d = ""; for (let gy = g0; gy <= g1; gy += .25) { const p = P(coastG(side, gy) + off, gy); d += (d ? "L" : "M") + f(p[0]) + " " + f(p[1] + dz) } const a = P(far, g1), b = P(far, g0); return d + `L${f(a[0])} ${f(a[1] + dz)}L${f(b[0])} ${f(b[1] + dz)}Z` };
  const sea = tl ? 1 : -1; // Richtung zum Meer in gx
  let s = "";
  // Flachwasser, Schaum, Sand, Wiese
  s += `<path d="${line(sea * 1.1, 4)}" fill="#9be7f1" opacity=".5"/><path d="${line(sea * .55, 3)}" fill="#c4f3f2" opacity=".55"/>`;
  s += `<path d="${line(sea * .06, 2)}" fill="#fff" opacity=".85"/><path d="${line(0)}" fill="#f6dfa6"/><path d="${line(-sea * .85)}" fill="#86cf6a"/>`;
  const items = []; // [Tiefe, svg]
  const add = (gx, gy, svg) => items.push([gx + gy, svg]);
  // Straße parallel zur Küste
  const road = tl ? -18 : 18;
  { const a = P(road, g0), b = P(road, g1); s += `<path d="M${f(a[0])} ${f(a[1])}L${f(b[0])} ${f(b[1])}" stroke="#e3ddd0" stroke-width="9.5"/><path d="M${f(a[0])} ${f(a[1])}L${f(b[0])} ${f(b[1])}" stroke="#5f6877" stroke-width="7"/><path d="M${f(a[0])} ${f(a[1])}L${f(b[0])} ${f(b[1])}" stroke="#f8fafc" stroke-width=".6" stroke-dasharray="3 3" opacity=".8"/>` }
  const cols = ["#f8fafc", "#fde68a", "#fecaca", "#bfdbfe", "#d9f99d", "#fed7aa", "#e9d5ff"], roofs = ["#b91c1c", "#9a3412", "#475569", "#7c2d12", "#1e3a8a"];
  if (tl) {
    // Strandleben und Palmen
    for (let gy = -40; gy < -2; gy += 2.3) { if (Math.abs(gy + 13) < 1.4) continue; const k = Math.round(gy * 7); const cg = coastG(side, gy) - .45; if (rnd(k) < .45) add(cg, gy, umbrella(...P(cg, gy), roofs[k % 5] === "#475569" ? "#f59e0b" : ["#ef4444", "#3b82f6", "#f59e0b"][k % 3]) + sunbather(...P(cg + .12, gy + .3), cols[(k + 2) % 7], "#1e3a8a", k % 2 ? 1 : -1)); else add(cg - .2, gy, palm(...P(cg - .2, gy), .8, k % 2 ? 1 : -1)) }
    // Häuserzeile hinter der Promenade, dazu eine Kirche
    for (let gy = -42; gy < -1; gy += 1.15) { const k = Math.round(gy * 3 + 200); if (rnd(k) < .18) { add(-19.2, gy, tree2(...P(-19.2, gy), .9, k)); continue } if (Math.abs(gy + 20) < .6) { add(-19.4, gy, church(-19.4, gy)); continue } add(-19.2, gy, house(-19.2, gy, cols[k % 7], roofs[k % 5], 8 + rnd(k + 1) * 6)) }
    for (let gy = -42; gy < -1; gy += 1.3) { const k = Math.round(gy * 5 + 400); if (rnd(k) < .5) add(-20.5, gy + .4, house(-20.5, gy + .4, cols[(k + 3) % 7], roofs[(k + 1) % 5], 7 + rnd(k) * 5)) }
    // Hafenmole mit Booten
    { const gy = -13, c0 = coastG(side, gy); const a = P(c0 - .2, gy - .12), b = P(c0 + 1.4, gy - .12), cc = P(c0 + 1.4, gy + .12), d = P(c0 - .2, gy + .12);
      add(c0, gy, `<path d="M${f(a[0])} ${f(a[1])}L${f(b[0])} ${f(b[1])}L${f(cc[0])} ${f(cc[1])}L${f(d[0])} ${f(d[1])}Z" fill="#a3abb5" stroke="#5b6470" stroke-width=".6"/>` + boat(...P(c0 + 1, gy - .55), .6) + boat(...P(c0 + .45, gy - .5), .55));
      for (let i = 0; i < 3; i++) add(c0 - .4, gy + .3 + i * .3, isoBox(c0 - .5, gy + .2 + i * .3, c0 - .3, gy + .4 + i * .3, 0, 5, ["#16a34a", "#ef4444", "#0ea5e9"][i], ["#22c55e", "#f87171", "#38bdf8"][i], ["#15803d", "#b91c1c", "#0369a1"][i])) }
  } else {
    // Hafenmole mit Kai (hier legen die Containerschiffe an) und kleinen Booten
    { const gy = 10, c0 = coastG(side, gy); const a = P(c0 + .2, gy - .12), b = P(c0 - 1.4, gy - .12), cc = P(c0 - 1.4, gy + .12), d = P(c0 + .2, gy + .12);
      add(c0 - .8, gy, `<path d="M${f(a[0])} ${f(a[1])}L${f(b[0])} ${f(b[1])}L${f(cc[0])} ${f(cc[1])}L${f(d[0])} ${f(d[1])}Z" fill="#a3abb5" stroke="#5b6470" stroke-width=".6"/>` + boat(...P(c0 - 1, gy + .55), .6) + boat(...P(c0 - .4, gy + .5), .5));
      for (let i = 0; i < 3; i++) add(c0 + .45, gy - .45 + i * .3, isoBox(c0 + .35, gy - .55 + i * .3, c0 + .55, gy - .35 + i * .3, 0, 5, ["#ef4444", "#2563eb", "#f59e0b"][i], ["#f87171", "#3b82f6", "#fbbf24"][i], ["#b91c1c", "#1e40af", "#b45309"][i])) }
    for (let gy = 0; gy < 45; gy += 2.6) { if (gy > 16 && gy < 21) continue; /* Jachthafen, Fluss */ if (Math.abs(gy - 10) < 1.4) continue; if (gy > 10.6 && gy < 15.6) continue; /* Welthafen */ const k = Math.round(gy * 7 + 50); const cg = coastG(side, gy) + .4; if (rnd(k) < .5) add(cg, gy, umbrella(...P(cg, gy), ["#ef4444", "#3b82f6", "#f59e0b"][k % 3]) + sunbather(...P(cg + .1, gy + .3), cols[(k + 1) % 7], "#dc2626", k % 2 ? 1 : -1)); else add(cg + .2, gy, palm(...P(cg + .2, gy), .8, k % 2 ? 1 : -1)) }
    // Felder in Streifen, Bauernhöfe, Heuballen
    const fc = [["#d9c36a", "#b89a3c"], ["#8fcf6e", "#6aa84f"], ["#c9a86a", "#9c7a3e"], ["#a3d977", "#7cb85a"]];
    for (let gy = -2; gy < 45; gy += 2.2) for (let gx = 19; gx < 26; gx += 2.4) { if (gy < 22) continue; /* Hafenstadt */ const k = Math.round(gy * 11 + gx * 3); const [c, st] = fc[k % 4]; s += field(gx, gy, gx + 2.2, gy + 2, c, st) }
    for (let gy = 1; gy < 44; gy += 5.5) { if (gy < 22) continue; const k = Math.round(gy * 13); add(19.6, gy + 1, house(19.6, gy + 1, "#fef3c7", "#b91c1c", 8, .55) + house(20.2, gy + 1.5, "#9a3412", "#78350f", 6, .45)) ; add(21.5, gy + 3, `<ellipse cx="${f(P(21.5, gy + 3)[0])}" cy="${f(P(21.5, gy + 3)[1] - 1.2)}" rx="2" ry="1.4" fill="#e9c46a" stroke="#b08d3c" stroke-width=".4"/>`) }
    for (let i = 0; i < 160; i++) { const gx = 26.5 + rnd(i + 900) * 8, gy = -6 + rnd(i + 1300) * 52; if (Math.abs(gy - 19.4) < 1.2) continue; /* Fluss */ add(gx, gy, tree2(...P(gx, gy), .9 + rnd(i) * .4, i)) }
    for (let gy = 0; gy < 44; gy += 1.7) { if (gy < 22) continue; const k = Math.round(gy * 9); if (rnd(k + 5) < .6) add(18.8, gy, tree2(...P(18.8, gy), .7, k)) }
  }
  if (!tl) s += hafenstadt(add, side);
  // Wald und Hügel im Hinterland
  if (tl) for (let i = 0; i < 200; i++) { const gx = -21.5 - rnd(i + 500) * 10, gy = -48 + rnd(i + 700) * 50; add(gx, gy, tree2(...P(gx, gy), .9 + rnd(i) * .45, i)) }
  items.sort((a, b) => a[0] - b[0]);
  s += items.map(i => i[1]).join("");
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="${vx} ${vy} ${vw} ${vh}" width="${vw}" height="${vh}"><defs><clipPath id="c${side}"><rect x="${vx}" y="${vy}" width="${vw}" height="${vh}"/></clipPath></defs><g clip-path="url(#c${side})">${s}</g></svg>`;
}
if (typeof module !== "undefined") module.exports = { isoBox, shade, mainland, MAIN, coastG, islandBase, lifeObjects, lifeSvg, P, DECO, VW, VH, BASE, SC, GX, GY };
