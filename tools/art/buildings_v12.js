// Isometrische Finanz-Wahrzeichen (eigene Zeichnung).
// Sprite-Box 0 0 100 110, Mittelpunkt der Grundfläche bei (50, 90).
// Grundfläche u, v in [-20, 20]; Bildschirm: x = 50 + (u - v), y = 90 + (u + v)/2 - z.
const S = (u, v, z = 0) => [50 + (u - v), 90 + (u + v) / 2 - z];
const pt = a => a.map(n => +n.toFixed(2)).join(" ");
const poly = (pts, fill, extra = "") => `<path d="M${pts.map(pt).join("L")}Z" fill="${fill}" ${extra}/>`;
const shade = (hex, f) => { const n = parseInt(hex.slice(1), 16); let r = n >> 16, g = (n >> 8) & 255, b = n & 255; const m = c => Math.max(0, Math.min(255, Math.round(f >= 0 ? c + (255 - c) * f : c * (1 + f)))); return "#" + [m(r), m(g), m(b)].map(c => c.toString(16).padStart(2, "0")).join("") };
const EDGE = `stroke="#0b1220" stroke-opacity=".28" stroke-width=".5" stroke-linejoin="round"`;
// Quader: Deckel, linke Front (v = v1), rechte Front (u = u1)
function box(u0, v0, u1, v1, z0, z1, c, o = {}) {
  const top = o.top || shade(c, .25), left = o.left || c, right = o.right || shade(c, -.25);
  let s = poly([S(u0, v1, z0), S(u1, v1, z0), S(u1, v1, z1), S(u0, v1, z1)], left, EDGE);
  s += poly([S(u1, v1, z0), S(u1, v0, z0), S(u1, v0, z1), S(u1, v1, z1)], right, EDGE);
  if (!o.noTop) s += poly([S(u0, v0, z1), S(u1, v0, z1), S(u1, v1, z1), S(u0, v1, z1)], top, EDGE);
  return s;
}
// Transformationen für Dekore auf Flächen. Lokale Koordinaten: (Breite, Höhe nach oben)
const faceL = (u0, v1, z0) => { const [x, y] = S(u0, v1, z0); return `matrix(1 .5 0 -1 ${x.toFixed(2)} ${y.toFixed(2)})` }; // u nach rechts-unten
const faceR = (u1, v1, z0) => { const [x, y] = S(u1, v1, z0); return `matrix(1 -.5 0 -1 ${x.toFixed(2)} ${y.toFixed(2)})` }; // v rückwärts
const faceT = (u0, v0, z) => { const [x, y] = S(u0, v0, z); return `matrix(1 .5 -1 .5 ${x.toFixed(2)} ${y.toFixed(2)})` };
// Fensterraster auf einer Fläche (lokal w x h)
function windows(w, h, cols, rows, c, o = {}) {
  const mx = o.mx ?? 1.6, my = o.my ?? 2, gx = (w - mx * 2) / cols, gy = (h - my * 2) / rows; let s = "";
  for (let i = 0; i < cols; i++) for (let j = 0; j < rows; j++) {
    const lit = o.lit && ((i * 7 + j * 3) % 5 === 0);
    s += `<rect x="${(mx + i * gx + gx * .18).toFixed(2)}" y="${(my + j * gy + gy * .2).toFixed(2)}" width="${(gx * .64).toFixed(2)}" height="${(gy * .6).toFixed(2)}" fill="${lit ? "#ffe8a3" : c}"/>`;
  }
  return s;
}
function plinth(c = "#cfd5dd") { return box(-20, -20, 20, 20, 0, 2.5, c, { top: shade(c, .15) }) }
function shadow() { return `<ellipse cx="50" cy="91" rx="40" ry="18" fill="#0b1220" opacity=".18"/>` }
function flag(u, v, z, c = "#ef4444") { const [x, y] = S(u, v, z); return `<path d="M${x} ${y}V${y - 12}" stroke="#334155" stroke-width=".9"/><path d="M${x} ${y - 12}l7 2-7 2.4z" fill="${c}"/>` }
function gold(u0, v0, u1, v1, z) { return box(u0, v0, u1, v1, z, z + 1.2, "#e9b949", { top: "#ffe08a", right: "#b7861f" }) }
function goldTrim(u0, v0, u1, v1, z) { return box(u0 - .3, v0 - .3, u1 + .3, v1 + .3, z - 1.4, z, "#e9b949", { noTop: true, right: "#b7861f" }) }
function tree(u, v, s = 1) { const [x, y] = S(u, v, 2.5); return `<ellipse cx="${x}" cy="${y}" rx="${3 * s}" ry="${1.4 * s}" fill="#0b1220" opacity=".2"/><path d="M${x} ${y}v${-4 * s}" stroke="#7c4a1e" stroke-width="${1 * s}"/><circle cx="${x}" cy="${y - 6 * s}" r="${3.6 * s}" fill="#3fa34d"/><circle cx="${x - 1.2 * s}" cy="${y - 7.2 * s}" r="${1.8 * s}" fill="#6fcf6b"/>` }
function lamp(u, v) { const [x, y] = S(u, v, 2.5); return `<path d="M${x} ${y}v-9" stroke="#334155" stroke-width=".7"/><circle cx="${x}" cy="${y - 9.5}" r="1.2" fill="#ffe08a"/>` }
// Säulenreihe auf der linken Front (v = v1), von u0 bis u1
function columnsL(u0, u1, v1, z0, z1, n, c = "#f5f1e8") { let s = ""; for (let i = 0; i < n; i++) { const u = u0 + (u1 - u0) * (i + .5) / n; s += box(u - 1, v1 - 1, u + 1, v1 + 1, z0, z1, c, { top: c }) } return s }
function columnsR(v0, v1, u1, z0, z1, n, c = "#f5f1e8") { let s = ""; for (let i = 0; i < n; i++) { const v = v1 - (v1 - v0) * (i + .5) / n; s += box(u1 - 1, v - 1, u1 + 1, v + 1, z0, z1, c, { top: c }) } return s }
// Giebel (Satteldach) über u0..u1, v0..v1, First parallel zu u
function pediment(u0, v0, u1, v1, z, h, c, roof) {
  const vm = (v0 + v1) / 2;
  let s = poly([S(u0, v1, z), S(u1, v1, z), S(u1, vm, z + h), S(u0, vm, z + h)], roof, EDGE); // vordere Dachfläche
  s += poly([S(u1, v1, z), S(u1, v0, z), S(u1, vm, z + h)], c, EDGE); // Giebeldreieck rechts
  return s;
}
function pedimentR(u0, v0, u1, v1, z, h, c, roof) { // First parallel zu v, Giebel vorne links
  const um = (u0 + u1) / 2;
  let s = poly([S(um, v0, z + h), S(u1, v0, z), S(u1, v1, z), S(um, v1, z + h)], roof, EDGE);
  s += poly([S(u0, v1, z), S(u1, v1, z), S(um, v1, z + h)], c, EDGE);
  return s;
}

// ---- Stufe 1: kleine Anfangsversionen ----
const SMALL = {};
SMALL.hq = () => plinth("#d6dbe3") + box(-10, -10, 8, 8, 2.5, 16, "#4f86c6", { top: "#cfe3f7", right: "#2f5f9e" }) +
  `<g transform="${faceL(-10, 8, 2.5)}">${windows(18, 13.5, 3, 3, "#bfe0ff", { lit: 1 })}<rect x="7" y="0" width="4" height="4" fill="#1e3a8a"/></g><g transform="${faceR(8, 8, 2.5)}">${windows(18, 13.5, 3, 3, "#8fb8e8")}</g>` +
  (() => { const [x, y] = S(-1, -1, 16); return `<path d="M${x} ${y}v-3" stroke="#334155" stroke-width=".7"/><g transform="translate(${x} ${y - 6})"><circle r="3.2" fill="#fff" stroke="#1e3a8a" stroke-width=".6"/><path d="M0 0V-2.7A2.7 2.7 0 1 1 -2.7 0Z" fill="#2563eb"/></g>` })() + tree(14, 14, .8);
SMALL.trade = () => plinth("#d1d5db") + box(-12, -10, 10, 8, 2.5, 10, "#334155", { top: "#64748b", right: "#1e293b" }) +
  `<g transform="${faceL(-12, 8, 6.5)}"><rect width="22" height="3" fill="#020617"/><path d="M2 2.4l1.2-1.8 1.2 1.8z" fill="#22c55e"/><path d="M9 .6l1.2 1.8 1.2-1.8z" fill="#ef4444"/><path d="M16 2.4l1.2-1.8 1.2 1.8z" fill="#22c55e"/></g>` +
  box(-6, -2, 4, -1, 10, 20, "#0f172a") + `<g transform="${faceL(-6, -1, 10)}"><rect x=".5" y=".5" width="9" height="9" fill="#020617"/><path d="M1.5 3L4 5L6 4L8.5 8" stroke="#22c55e" stroke-width=".7" fill="none"/></g>` + tree(14, 14, .7);
SMALL.bull = () => {
  let s = plinth("#e7e2d6") + box(-4, -4, 4, 4, 2.5, 6, "#9aa3ae", { top: "#d1d5db", right: "#6b7280" });
  const [x, y] = S(0, 0, 6);
  s += `<g transform="translate(${x} ${y + .6}) scale(.75)"><path d="M-9-7C-9-11-6-13-2-13H5C7-13 8-12 9-11L12-12C13-14 14-15 13-17C15-15 15-13 14-11L12-9C12-7 11-6 10-5V-1H8.4V-4.4C6-4 3-4 0-4.6L-2-1H-3.6L-2.6-5C-4-5.6-5-6-6-6.6L-7-1H-8.6L-8-7Z" fill="url(#bullg)" stroke="#7a5200" stroke-width=".5"/></g>`;
  return s + tree(14, 12, .8) + lamp(-12, 12);
};
SMALL.vault = () => plinth("#d8d2c4") + box(-10, -10, 8, 8, 2.5, 14, "#cbbf9f", { top: "#e8dfc7", right: "#a39674" }) +
  `<g transform="${faceL(-10, 8, 2.5)}"><rect x="6.5" y="0" width="5" height="7" fill="#5b4f33"/><circle cx="9" cy="9.6" r="2" fill="#f2c14e" stroke="#7a5200" stroke-width=".4"/><path d="M9.8 8.8A1.1 1.1 0 1 0 9.8 10.4M7.8 9.4H9.4M7.8 9.9H9.4" stroke="#7a4a00" stroke-width=".35" fill="none"/></g><g transform="${faceR(8, 8, 2.5)}">${windows(18, 10, 3, 1, "#5b4f33", { my: 3 })}</g>` +
  box(-10.5, -10.5, 8.5, 8.5, 14, 15, "#b5a780", { top: "#d9cca5" }) + tree(14, 14, .7);
SMALL.acad = () => plinth("#e2ded4") + box(-10, -8, 10, 8, 2.5, 10, "#efe6d2", { top: "#f8f2e4", right: "#c9bb9a" }) +
  `<g transform="${faceL(-10, 8, 2.5)}">${windows(20, 7.5, 4, 1, "#7c6a48")}</g>` + pediment(-11, -9, 11, 9, 10, 6, "#e7dcc3", "#9a3412") +
  (() => { const [x, y] = S(0, 0, 16); return `<g transform="translate(${x} ${y - 1})"><path d="M-4 0L0-2L4 0L0 2Z" fill="#111827"/><path d="M3.2 0v2.6" stroke="#f2c14e" stroke-width=".5"/></g>` })() + tree(14, 14, .7);
SMALL.tower = () => { const h = 30; let s = plinth("#cbd5e1") + box(-8, -8, 6, 6, 2.5, h, "#25507f", { top: "#7fb2e5", right: "#183a5e" }); s += `<g transform="${faceL(-8, 6, 2.5)}">${windows(14, h - 2.5, 3, 6, "#9cc8f2", { lit: 1 })}</g><g transform="${faceR(6, 6, 2.5)}">${windows(14, h - 2.5, 3, 6, "#5d8fc4")}</g>`; const [x, y] = S(-1, -1, h); return s + `<path d="M${x} ${y}V${y - 6}" stroke="#94a3b8" stroke-width=".8"/>` + tree(13, 14, .8) };
SMALL.port = () => {
  let s = `<path d="M${pt(S(-20, 2, 0))}L${pt(S(20, 2, 0))}L${pt(S(20, 22, 0))}L${pt(S(-20, 22, 0))}Z" fill="#2a8fd0"/>`;
  s += box(-20, -20, 20, 2, 0, 2.5, "#b7c0c9", { top: "#d6dde4" });
  s += box(-4, 2, 2, 16, 0, 2, "#a0703f", { top: "#b8834c", right: "#6b4423" });
  s += box(6, 6, 14, 10, -1, 2, "#f8fafc", { right: "#cbd5e1" }) + box(8, 7, 11, 9, 2, 5, "#ef4444");
  const cc = ["#ef4444", "#2563eb", "#f59e0b"]; for (let i = 0; i < 3; i++) s += box(-16 + i * 4.5, -14, -12.5 + i * 4.5, -9, 2.5, 5.5, cc[i]);
  s += box(8, -10, 9.2, -8.8, 2.5, 18, "#f59e0b") + box(4, -10, 16, -8.8, 18, 19.2, "#f59e0b", { top: "#fbbf24" });
  return s;
};
SMALL.cb = () => plinth("#e5e7eb") + box(-10, -8, 10, 6, 2.5, 13, "#e2e8f0", { top: "#f8fafc", right: "#b6c2d1" }) + columnsL(-9, 9, 7, 2.5, 12, 3, "#ffffff") +
  box(-11, -9, 11, 8, 12, 14, "#f8fafc", { right: "#cbd5e1" }) + pediment(-11, -9, 11, 8, 14, 5, "#e2e8f0", "#3b5b8c") + flag(0, -1, 19, "#2563eb");
SMALL.bourse = () => plinth("#e7e5e4") + box(-10, -8, 10, 8, 2.5, 12, "#f3efe6", { top: "#fbf8f1", right: "#cfc6b2" }) +
  `<g transform="${faceR(10, 8, 3.5)}"><rect x="2" y="0" width="12" height="7" fill="#052e16" stroke="#e9b949" stroke-width=".5"/><path d="M3 2L6 4L8 3L13 6" stroke="#22c55e" stroke-width=".7" fill="none"/></g><g transform="${faceL(-10, 8, 2.5)}"><rect x="8" y="0" width="4" height="6" fill="#7a6a48"/></g>` +
  (() => { const [x, y] = S(0, 0, 12); return `<g transform="translate(${x} ${y}) scale(.7)"><path d="M-4-1.5C-4-6-2-7.5 0-7.5S4-6 4-1.5L5 0H-5Z" fill="url(#bullg)" stroke="#7a5200" stroke-width=".5"/></g>` })();
SMALL.corp = () => plinth("#d6dbe3") + box(-12, -8, 8, 6, 2.5, 9, "#94a3b8", { top: "#cbd5e1", right: "#64748b" }) +
  `<g transform="${faceL(-12, 6, 2.5)}"><rect x="3" y="0" width="9" height="5" fill="#475569"/><path d="M3 1.2H12M3 2.4H12M3 3.6H12" stroke="#64748b" stroke-width=".4"/></g>` +
  box(-8, -4, 4, -3, 9, 14, "#f8fafc") + `<g transform="${faceL(-8, -3, 9)}"><rect x=".5" y=".5" width="11" height="4" rx=".6" fill="#0f766e"/><path d="M2 3.4L4.4 1.6L6 2.8L9.6 1.2" stroke="#fde68a" stroke-width=".7" fill="none"/></g>` +
  box(10, 8, 16, 12, 2.5, 6, "#f8fafc", { right: "#cbd5e1" }) + tree(-16, 14, .7);
SMALL.parl = () => plinth("#e5e7eb") + box(-12, -8, 10, 8, 2.5, 12, "#eae4d6", { top: "#f5f1e8", right: "#c7bda6" }) +
  `<g transform="${faceL(-12, 8, 2.5)}">${windows(22, 9.5, 5, 1, "#8a7a58")}<rect x="9" y="0" width="4" height="5" fill="#5b4f33"/></g>` +
  box(-4, -4, 2, 2, 12, 24, "#e2dccd", { top: "#f5f1e8", right: "#bfb59c" }) + `<g transform="${faceL(-4, 2, 12)}"><circle cx="3" cy="8" r="2.2" fill="#fff" stroke="#334155" stroke-width=".4"/><path d="M3 8V6.4M3 8H4.2" stroke="#334155" stroke-width=".35"/></g>` +
  pedimentR(-4.5, -4.5, 2.5, 2.5, 24, 4, "#cbbf9f", "#9a3412") + flag(-11, -7, 12, "#111827");

const B = {};
// Fondshaus: gläserner Büroturm mit Fonds-Logo (Tortendiagramm)
B.hq = lv => {
  const h = 26 + lv * 8; let s = plinth("#d6dbe3");
  s += box(-16, -16, 4, 4, 2.5, h, "#4f86c6", { top: "#cfe3f7", right: "#2f5f9e" });
  s += `<g transform="${faceL(-16, 4, 2.5)}">${windows(20, h - 2.5, 4, Math.round((h - 2.5) / 5), "#bfe0ff", { lit: 1 })}</g>`;
  s += `<g transform="${faceR(4, 4, 2.5)}">${windows(20, h - 2.5, 4, Math.round((h - 2.5) / 5), "#8fb8e8")}</g>`;
  s += box(4, -6, 16, 14, 2.5, 14, "#e8edf3", { right: "#b8c2cf" });
  s += `<g transform="${faceL(4, 14, 2.5)}">${windows(12, 11.5, 3, 2, "#5b8fd0")}</g>`;
  s += `<g transform="${faceR(16, 14, 2.5)}">${windows(20, 11.5, 4, 2, "#4a78b4")}</g>`;
  // Logo: Tortendiagramm auf dem Dach
  const [x, y] = S(-6, -6, h); s += `<path d="M${x} ${y}v-5" stroke="#334155" stroke-width=".8"/><g transform="translate(${x} ${y - 10})"><circle r="5.2" fill="#fff" stroke="#1e3a8a" stroke-width=".8"/><path d="M0 0V-4.4A4.4 4.4 0 1 1 -4.4 0Z" fill="#2563eb"/><path d="M0 0H-4.4A4.4 4.4 0 0 1 0 -4.4Z" fill="#f2c14e"/></g>`;
  if (lv >= 3) { const h2 = h - 8; s += box(6, -18, 16, -8, 2.5, h2, "#4f86c6", { top: "#cfe3f7", right: "#2f5f9e" }) + `<g transform="${faceL(6, -8, 2.5)}">${windows(10, h2 - 2.5, 2, Math.round((h2 - 2.5) / 5), "#bfe0ff", { lit: 1 })}</g><g transform="${faceR(16, -8, 2.5)}">${windows(10, h2 - 2.5, 2, Math.round((h2 - 2.5) / 5), "#8fb8e8")}</g>` + box(4, -14, 6, -10, h2 - 10, h2 - 7, "#a5c8ee") + goldTrim(-16, -16, 4, 4, h) + goldTrim(6, -18, 16, -8, h2) }
  return s + tree(14, 18, .8) + tree(-18, 17, .7);
};
// Handelssaal: Halle mit Kurs-Laufband und Kerzen-Chart-Leinwand
B.trade = lv => {
  let s = plinth("#d1d5db");
  s += box(-18, -14, 16, 14, 2.5, 18, "#334155", { top: "#64748b", right: "#1e293b" });
  // Laufband vorne
  s += `<g transform="${faceL(-18, 14, 12)}"><rect x="0" y="0" width="34" height="4" fill="#020617"/>${[2, 9, 16, 23, 30].map((x, i) => i % 2 ? `<path d="M${x} 3.2l1.6-2.4 1.6 2.4z" fill="#22c55e"/><rect x="${x + 3.6}" y="1.6" width="2.6" height=".9" fill="#86efac"/>` : `<path d="M${x} .8l1.6 2.4 1.6-2.4z" fill="#ef4444"/><rect x="${x + 3.6}" y="1.6" width="2.6" height=".9" fill="#fca5a5"/>`).join("")}</g>`;
  s += `<g transform="${faceL(-18, 14, 2.5)}">${windows(34, 9, 7, 1, "#93c5fd", { lit: 1 })}</g>`;
  s += `<g transform="${faceR(16, 14, 2.5)}"><rect x="10" y="0" width="8" height="8" fill="#0f172a"/>${windows(28, 14, 6, 2, "#60a5fa")}</g>`;
  // Leinwand mit Kerzen
  const cand = (n) => { let c = ""; const hs = [5, 8, 6, 10, 9, 13, 11, 15]; for (let i = 0; i < n; i++) { const up = i % 3 !== 1; const x = 2 + i * 2.6; c += `<path d="M${x + .7} ${hs[i] - 3}V${hs[i] + 3}" stroke="${up ? "#22c55e" : "#ef4444"}" stroke-width=".4"/><rect x="${x}" y="${hs[i] - 1.6}" width="1.4" height="3.2" fill="${up ? "#22c55e" : "#ef4444"}"/>` } return c };
  s += box(-12, -4, 8, -2, 18, 20, "#475569");
  s += box(-12, -3.5, 8, -2.5, 20, 40, "#0f172a", { top: "#334155" });
  s += `<g transform="${faceL(-12, -2.5, 20)}"><rect x=".6" y=".6" width="18.8" height="18.8" fill="#020617"/>${cand(7)}<path d="M2 6L7 9L12 8L19 16" stroke="#38bdf8" stroke-width=".6" fill="none"/></g>`;
  if (lv >= 2) s += box(10, 6, 12, 12, 18, 30, "#0f172a") + `<g transform="${faceL(10, 12, 18)}"><rect x=".3" y=".5" width="1.4" height="11" fill="#22c55e"/></g><g transform="${faceR(12, 12, 18)}"><rect x="1" y="1" width="4" height="10" fill="#052e16"/><path d="M1.6 3l1.4-1.6 1.4 1.6z" fill="#22c55e"/><rect x="2.6" y="4" width=".8" height="5" fill="#22c55e"/></g>`;
  if (lv >= 3) { s += goldTrim(-18, -14, 16, 14, 18); const [x, y] = S(10, -10, 18); s += `<g transform="translate(${x} ${y})"><path d="M0 0v-4" stroke="#94a3b8" stroke-width=".8"/><path d="M-5-4A5 3 0 0 0 5-4Z" fill="#e5e7eb" stroke="#64748b" stroke-width=".5" transform="rotate(-20 0 -4)"/></g>` }
  return s;
};
// Bullen-Platz: Platz mit goldenem Bullen auf Sockel
B.bull = lv => {
  let s = plinth("#e7e2d6");
  s += `<g transform="${faceT(-20, -20, 2.5)}"><circle cx="20" cy="20" r="15" fill="#d6cfbd"/><circle cx="20" cy="20" r="11" fill="none" stroke="#c4bba5" stroke-width="1"/>${[0, 45, 90, 135].map(a => `<path d="M20 5V35" transform="rotate(${a} 20 20)" stroke="#c4bba5" stroke-width=".5"/>`).join("")}</g>`;
  s += box(-7, -7, 7, 7, 2.5, 9, "#9aa3ae", { top: "#d1d5db", right: "#6b7280" });
  if (lv >= 3) s += box(-5, -5, 5, 5, 9, 11, "#e9b949", { top: "#ffe08a", right: "#b7861f" });
  const sc = 1.25 + lv * .12, [x, y] = S(0, 0, lv >= 3 ? 11 : 9);
  s += `<g transform="translate(${x} ${y + 1}) scale(${sc})"><ellipse cx="0" cy="0" rx="9" ry="2.2" fill="#0b1220" opacity=".25"/>
<path d="M-9-7C-9-11-6-13-2-13H5C7-13 8-12 9-11L12-12C13-14 14-15 13-17C15-15 15-13 14-11L12-9C12-7 11-6 10-5V-1H8.4V-4.4C6-4 3-4 0-4.6L-2-1H-3.6L-2.6-5C-4-5.6-5-6-6-6.6L-7-1H-8.6L-8-7Z" fill="url(#bullg)" stroke="#7a5200" stroke-width=".5"/>
<path d="M-8-9C-10-9-11-8-12-6" stroke="#a87a10" stroke-width=".8" fill="none"/><path d="M11-12.6C10-14.4 10.4-15.6 11.4-16.4" stroke="#fff3c4" stroke-width=".7" fill="none"/><circle cx="10.8" cy="-10.6" r=".5" fill="#3a2600"/></g>`;
  s += lamp(-16, 12) + lamp(12, -16) + tree(16, 12, .8) + tree(-16, -12, .7);
  if (lv >= 2) s += tree(14, -14, .7);
  if (lv >= 3) s += flag(-14, -14, 2.5, "#22c55e");
  return s;
};
// Tresorbank: massiver Bankblock mit riesiger runder Tresortür
B.vault = lv => {
  let s = plinth("#d8d2c4");
  const h = 22 + lv * 3;
  s += box(-16, -16, 14, 14, 2.5, h, "#cbbf9f", { top: "#e8dfc7", right: "#a39674" });
  s += box(-17, -17, 15, 15, h, h + 2, "#b5a780", { top: "#d9cca5" });
  // Tresortür auf der linken Front
  s += `<g transform="${faceL(-16, 14, 2.5)}"><rect x="5" y="0" width="20" height="${h - 5}" fill="#8a7d5c"/><circle cx="15" cy="${(h - 5) / 2 + 1}" r="8.6" fill="#6b7280"/><circle cx="15" cy="${(h - 5) / 2 + 1}" r="7.6" fill="url(#vaultg)" stroke="#f2c14e" stroke-width="1"/>${[0, 60, 120].map(a => `<path d="M10.4 ${(h - 5) / 2 + 1}H19.6" transform="rotate(${a} 15 ${(h - 5) / 2 + 1})" stroke="#e5e7eb" stroke-width="1.1" stroke-linecap="round"/>`).join("")}<circle cx="15" cy="${(h - 5) / 2 + 1}" r="1.6" fill="#f2c14e"/>${[0, 1, 2, 3, 4, 5, 6, 7].map(k => { const a = k * Math.PI / 4; return `<circle cx="${(15 + Math.cos(a) * 6.4).toFixed(2)}" cy="${((h - 5) / 2 + 1 + Math.sin(a) * 6.4).toFixed(2)}" r=".5" fill="#d1d5db"/>` }).join("")}</g>`;
  s += `<g transform="${faceR(14, 14, 2.5)}">${windows(30, h - 4, 5, 2, "#5b4f33", { my: 4 })}</g>`;
  // Goldbarren auf dem Dach
  if (lv >= 2) { s += gold(-6, -6, 0, -3, h + 2) + gold(1, -6, 7, -3, h + 2) + gold(-3, -6, 3, -3, h + 3.2) }
  if (lv >= 3) s += gold(-6, 0, 0, 3, h + 2) + gold(1, 0, 7, 3, h + 2) + flag(10, -12, h + 2, "#f2c14e") + columnsR(-14, 12, 14, 2.5, h - .2, 5, "#f5efe0") + goldTrim(-17, -17, 15, 15, h + 2);
  return s;
};
// Akademie: Gebäude mit Kuppel, Säulen und Doktorhut
B.acad = lv => {
  let s = plinth("#e2ded4");
  s += box(-16, -12, 16, 12, 2.5, 18, "#efe6d2", { top: "#f8f2e4", right: "#c9bb9a" });
  s += `<g transform="${faceL(-16, 12, 2.5)}">${windows(32, 13, 6, 2, "#7c6a48")}</g>`;
  s += columnsR(-8, 8, 16, 2.5, 16, 4, "#fffaf0");
  s += pedimentR(14, -10, 18, 10, 16, 0, "#fffaf0", "#fffaf0");
  if (lv >= 3) s += box(-16, -12, -9, -5, 18, 32, "#efe6d2", { top: "#f8f2e4", right: "#c9bb9a" }) + `<g transform="${faceL(-16, -5, 24)}"><circle cx="3.5" cy="4" r="2.4" fill="#fff" stroke="#7c6a48" stroke-width=".4"/><path d="M3.5 4V2.4M3.5 4H4.8" stroke="#334155" stroke-width=".35"/></g>` + pedimentR(-16.5, -12.5, -8.5, -4.5, 32, 4, "#e7dcc3", "#9a3412");
  // Kuppel
  const [x, y] = S(0, 0, 18);
  s += `<ellipse cx="${x}" cy="${y}" rx="11" ry="5.5" fill="#b9a67f"/><path d="M${x - 10} ${y - 1}A10 10 0 0 1 ${x + 10} ${y - 1}Z" fill="url(#domeg)" stroke="#2f6f5e" stroke-width=".5"/><path d="M${x} ${y - 11}v-3" stroke="#334155" stroke-width=".7"/>`;
  // Doktorhut auf der Kuppel
  s += `<g transform="translate(${x} ${y - 15})"><path d="M-6 0L0-3L6 0L0 3Z" fill="#111827"/><path d="M-3.4 1.4v2.4c2 1.4 4.8 1.4 6.8 0V1.4" fill="#1f2937"/><path d="M5 0v4" stroke="#f2c14e" stroke-width=".6"/><circle cx="5" cy="4.4" r=".7" fill="#f2c14e"/></g>`;
  if (lv >= 2) s += tree(-18, 16, .8) + tree(18, -16, .7);
  if (lv >= 3) { const [a, b] = S(-14, -10, 18); s += `<g transform="translate(${a} ${b - 4})"><rect x="-3" y="-2" width="6" height="4" rx=".5" fill="#2563eb"/><path d="M0-2v4" stroke="#fff" stroke-width=".5"/></g>` }
  return s;
};
// Bankturm: schlanker Wolkenkratzer mit Radar-Schüssel (Scouting)
B.tower = lv => {
  const h = 46 + lv * 10; let s = plinth("#cbd5e1");
  if (lv >= 3) s += box(-17, -17, 13, 13, 2.5, 10, "#1e3a5f", { top: "#3b6ea5" }) + `<g transform="${faceL(-17, 13, 2.5)}">${windows(30, 7.5, 7, 1, "#9cc8f2", { lit: 1 })}</g><g transform="${faceR(13, 13, 2.5)}">${windows(30, 7.5, 7, 1, "#5d8fc4")}</g>`;
  s += box(-11, -11, 9, 9, lv >= 3 ? 10 : 2.5, lv >= 3 ? 14 : 8, "#1e3a5f");
  s += box(-9, -9, 7, 7, 8, h, "#25507f", { top: "#7fb2e5", right: "#183a5e" });
  s += `<g transform="${faceL(-9, 7, 8)}">${windows(16, h - 8, 4, Math.round((h - 8) / 4), "#9cc8f2", { lit: 1 })}</g>`;
  s += `<g transform="${faceR(7, 7, 8)}">${windows(16, h - 8, 4, Math.round((h - 8) / 4), "#5d8fc4")}</g>`;
  s += box(-6, -6, 4, 4, h, h + 6, "#1e3a5f", { top: "#7fb2e5" });
  const [x, y] = S(-1, -1, h + 6);
  s += `<path d="M${x} ${y}V${y - 12}" stroke="#94a3b8" stroke-width=".9"/><circle cx="${x}" cy="${y - 12}" r="1" fill="#ef4444"/>`;
  // Radar-Schüssel
  s += `<g transform="translate(${x + 5} ${y - 3}) rotate(-25)"><path d="M0 0v-3" stroke="#94a3b8" stroke-width=".8"/><path d="M-5-3A5 3 0 0 0 5-3Z" fill="#e5e7eb" stroke="#64748b" stroke-width=".5"/><path d="M0-3l0-4" stroke="#64748b" stroke-width=".5"/><circle cy="-7" r=".7" fill="#22d3ee"/></g>`;
  if (lv >= 3) s += goldTrim(-9, -9, 7, 7, h);
  return s + tree(14, 16, .8);
};
// Welthafen: Kai mit zwei Containerkränen, Lagerhalle, Containern und Frachter
B.port = lv => {
  let s = `<path d="M${pt(S(-20, 2, 0))}L${pt(S(20, 2, 0))}L${pt(S(20, 22, 0))}L${pt(S(-20, 22, 0))}Z" fill="#2a8fd0"/><path d="M${pt(S(-20, 2, 0))}L${pt(S(20, 2, 0))}" stroke="#e0f4ff" stroke-width=".8" opacity=".7"/>`;
  s += box(-20, -20, 20, 2, 0, 3.5, "#9ca3af", { top: "#cbd5e1", right: "#6b7280" });
  s += `<g transform="${faceT(-20, -20, 3.5)}"><path d="M0 20H40" stroke="#f59e0b" stroke-width=".8" stroke-dasharray="2 2"/></g>`;
  // Poller
  for (const u of [-16, -6, 4, 14]) { const [x, y] = S(u, 2, 3.5); s += `<rect x="${x - .7}" y="${y - 2}" width="1.4" height="2" fill="#1f2937"/>` }
  // Lagerhalle
  s += box(-19, -19, -9, -11, 3.5, 12, "#b45309", { top: "#d97706", right: "#92400e" });
  s += `<g transform="${faceL(-19, -11, 3.5)}"><rect x="2" y="0" width="6" height="6" fill="#451a03"/></g>`;
  // Frachter am Kai
  s += box(-16, 6, 12, 14, -1.5, 3, "#1f2937", { top: "#374151", right: "#111827" });
  s += `<path d="M${pt(S(12, 6, 3))}L${pt(S(17, 10, 2))}L${pt(S(12, 14, 3))}Z" fill="#111827"/>`;
  s += box(-15, 7, -10, 13, 3, 10, "#f8fafc", { right: "#cbd5e1" }) + box(-14, 8, -11, 12, 10, 12, "#ef4444");
  const cc = ["#ef4444", "#2563eb", "#f59e0b", "#10b981", "#8b5cf6", "#0ea5e9"];
  for (let i = 0; i < 5; i++) s += box(-9 + i * 4, 7, -5.4 + i * 4, 13, 3, 6, cc[i % 6]);
  if (lv >= 2) for (let i = 0; i < 4; i++) s += box(-9 + i * 4, 7, -5.4 + i * 4, 13, 6, 9, cc[(i + 3) % 6]);
  // Container-Stapel auf dem Kai
  const stack = (u, v, n, k) => { let o = ""; for (let j = 0; j < n; j++) o += box(u, v, u + 7, v + 4, 3.5 + j * 3, 6.5 + j * 3, cc[(k + j) % 6]); return o };
  s += stack(-6, -18, 1 + lv, 0) + stack(-6, -13, lv, 2) + stack(2, -18, Math.max(1, lv - 1), 4);
  // Kräne
  const crane = (u0) => { const leg = (u, v) => box(u - .6, v - .6, u + .6, v + .6, 3.5, 27, "#dc2626", { top: "#ef4444" }); let o = leg(u0, -12) + leg(u0 + 6, -12) + leg(u0, -3) + leg(u0 + 6, -3); o += box(u0 - 1, -13, u0 + 7, -2, 27, 29, "#b91c1c", { top: "#ef4444" }); o += box(u0 + 2, -8, u0 + 4, 16, 29, 30.4, "#dc2626", { top: "#f87171" }); const [hx, hy] = S(u0 + 3, 9, 29); o += `<path d="M${hx} ${hy}v10" stroke="#111827" stroke-width=".5"/><rect x="${hx - 1.6}" y="${hy + 10}" width="3.2" height="1.4" fill="#111827"/>`; return o };
  s += crane(10);
  if (lv >= 3) s += crane(-2).replace(/#dc2626/g, "#2563eb").replace(/#b91c1c/g, "#1d4ed8").replace(/#ef4444|#f87171/g, "#60a5fa");
  if (lv >= 3) s += flag(-18, -18, 12, "#2563eb");
  return s;
};
// Zentralbank: Tempel mit Säulen, Giebel mit Euro-Münze und Fahne
B.cb = lv => {
  let s = plinth("#e5e7eb");
  s += box(-18, -16, 18, 16, 2.5, 5, "#f1f5f9", { top: "#ffffff", right: "#cbd5e1" });
  s += box(-14, -12, 14, 6, 5, 22, "#e2e8f0", { top: "#f8fafc", right: "#b6c2d1" });
  s += columnsL(-14, 14, 13, 5, 21, 6, "#ffffff");
  s += box(-16, -14, 16, 15, 21, 24, "#f8fafc", { right: "#cbd5e1" });
  if (lv >= 3) s += goldTrim(-16, -14, 16, 15, 24);
  s += pediment(-16, -14, 16, 15, 24, 9, "#e2e8f0", "#3b5b8c");
  // Euro-Münze im Giebel (rechte Giebelfläche)
  const [gx, gy] = S(16, 0.5, 27);
  s += `<g transform="${faceR(16, 0.5, 27).replace(/matrix\(1 -.5 0 -1/, "matrix(1 -.5 0 -1")}"></g><g transform="translate(${gx} ${gy}) scale(.9)"><ellipse rx="3.6" ry="3.4" fill="#f2c14e" stroke="#a86b09" stroke-width=".5"/><path d="M1.6-1.8A2.2 2.2 0 1 0 1.6 1.8M-2.4-.5H1M-2.4.6H1" stroke="#7a4a00" stroke-width=".55" fill="none"/></g>`;
  if (lv >= 3) { const [x, y] = S(0, 0, 30); s += `<path d="M${x - 7} ${y}A7 7 0 0 1 ${x + 7} ${y}Z" fill="url(#bullg)" stroke="#7a5200" stroke-width=".5"/>` }
  s += flag(0, 0, lv >= 3 ? 37 : 33, "#2563eb");
  if (lv >= 2) s += box(-18, 16, 18, 19, 0, 1.5, "#f1f5f9") + box(-18, 19, 18, 21, 0, .8, "#e5e7eb");
  return s;
};
// Börse: Prachtbau mit Säulen, Kurstafel und großer Börsenglocke
B.bourse = lv => {
  let s = plinth("#e7e5e4");
  s += box(-18, -16, 18, 14, 2.5, 26, "#f3efe6", { top: "#fbf8f1", right: "#cfc6b2" });
  s += columnsL(-16, 16, 15, 2.5, 22, 7, "#ffffff");
  s += box(-18, -16, 18, 16, 22, 26, "#fbf8f1", { right: "#d8cfbb" });
  if (lv >= 3) s += goldTrim(-18, -16, 18, 16, 26);
  if (lv >= 3) s += box(-18, 16, 18, 19, 0, 1.6, "#f3efe6") + box(-18, 19, 18, 21, 0, .8, "#e7e5e4");
  s += pediment(-18, -16, 18, 16, 26, lv >= 3 ? 10 : 8, "#efe7d6", lv >= 3 ? "#e9b949" : "#c9a24a");
  // Kurstafel rechts
  s += `<g transform="${faceR(18, 14, 6)}"><rect x="3" y="0" width="24" height="12" fill="#052e16" stroke="#e9b949" stroke-width=".6"/><path d="M5 3L10 6L14 4.5L19 9L25 10" stroke="#22c55e" stroke-width="1" fill="none"/><path d="M23 10.8l2.4-.6-.4 2.4" fill="#22c55e"/></g>`;
  // Glocke auf dem First
  const [x, y] = S(0, 0, lv >= 3 ? 36 : 34);
  const sc = 1 + lv * .15;
  s += `<g transform="translate(${x} ${y}) scale(${sc})"><path d="M-6 0V-8M6 0V-8M-7-8H7" stroke="#7a5200" stroke-width="1"/><path d="M-4-1.5C-4-6-2-7.5 0-7.5S4-6 4-1.5L5 0H-5Z" fill="url(#bullg)" stroke="#7a5200" stroke-width=".5"/><circle cy=".8" r=".9" fill="#7a5200"/></g>`;
  if (lv >= 2) s += flag(-16, -14, 26, "#16a34a") + flag(16, 14, 26, "#16a34a");
  return s;
};
// Konzernzentrale: Firmensitz mit großem Logo-Schild und Geldtransporter (mehr Startkapital)
B.corp = lv => {
  const h = 22 + lv * 6; let s = plinth("#d6dbe3");
  s += box(-16, -14, 8, 10, 2.5, h, "#0f766e", { top: "#5eead4", right: "#115e59" });
  s += `<g transform="${faceL(-16, 10, 2.5)}">${windows(24, h - 2.5, 5, Math.round((h - 2.5) / 5), "#99f6e4", { lit: 1 })}</g>`;
  s += `<g transform="${faceR(8, 10, 2.5)}">${windows(24, h - 2.5, 5, Math.round((h - 2.5) / 5), "#5eead4")}</g>`;
  // Glas-Eingang
  s += box(-6, 10, 4, 15, 2.5, 9, "#a5f3fc", { top: "#e0f2fe", right: "#67e8f9" });
  // Logo-Schild auf dem Dach
  s += box(-12, -6, 4, -4, h, h + 10, "#f8fafc", { top: "#ffffff", right: "#cbd5e1" });
  s += `<g transform="${faceL(-12, -4, h)}"><rect x="1" y="1" width="14" height="8" rx="1" fill="#0f766e"/><path d="M4 3L7.5 7L10 4.6L13 7.4" stroke="#fde68a" stroke-width="1.2" fill="none" stroke-linecap="round"/><path d="M11.2 7.6l2 .2-.2-2" stroke="#fde68a" stroke-width="1" fill="none"/></g>`;
  // Geldtransporter
  s += box(10, 6, 18, 11, 2.5, 7, "#334155", { top: "#64748b", right: "#1e293b" });
  s += box(10, 11, 13, 14, 2.5, 6, "#475569");
  s += `<g transform="${faceR(18, 11, 2.5)}"><circle cx="2.5" cy="3" r="1.6" fill="#f2c14e"/><path d="M2 2.3h1.2M2 3.6h1.2" stroke="#7a4a00" stroke-width=".4"/></g>`;
  for (const [u, v] of [[11, 14], [16.5, 11]]) { const [x, y] = S(u, v, 2.5); s += `<circle cx="${x}" cy="${y}" r="1" fill="#111827"/>` }
  if (lv >= 2) s += tree(-18, 17, .8) + tree(16, -16, .7);
  if (lv >= 3) s += goldTrim(-16, -14, 8, 10, h) + `<g transform="${faceT(-6, -14, h)}"><circle cx="7" cy="7" r="5" fill="#334155" stroke="#fde68a" stroke-width=".6"/><path d="M5 4.6V9.4M9 4.6V9.4M5 7H9" stroke="#fde68a" stroke-width=".8"/></g>`;
  return s;
};
// Parlament: breiter Bau mit gläserner Kuppel, Freitreppe und Fahnen
B.parl = lv => {
  let s = plinth("#e5e7eb");
  s += box(-18, -16, 18, 16, 2.5, 5, "#f1f5f9", { top: "#ffffff", right: "#cbd5e1" });
  s += box(-17, -14, 17, 12, 5, 20, "#eae4d6", { top: "#f5f1e8", right: "#c7bda6" });
  s += `<g transform="${faceL(-17, 12, 5)}">${windows(34, 15, 8, 2, "#8a7a58")}</g>`;
  s += `<g transform="${faceR(17, 12, 5)}">${windows(26, 15, 6, 2, "#7a6a48")}</g>`;
  // Portikus vorne
  s += box(-7, 12, 7, 17, 5, 6, "#f5f1e8") + columnsL(-6, 6, 16, 6, 18, 4, "#ffffff") + box(-8, 11, 8, 18, 18, 20, "#f8fafc", { right: "#d6cfbd" });
  s += pediment(-8, 11, 8, 18, 20, 5, "#efe7d6", "#d6cfbd");
  // Glaskuppel
  const [x, y] = S(0, -2, 20);
  s += box(-6, -8, 6, 4, 20, 23, "#e2dccd");
  s += lv >= 3 ? `<path d="M${x - 11} ${y - 3}A11 11 0 0 1 ${x + 11} ${y - 3}Z" fill="#bae6fd" fill-opacity=".85" stroke="#64748b" stroke-width=".6"/>` : `<path d="M${x - 9} ${y - 3}A9 9 0 0 1 ${x + 9} ${y - 3}Z" fill="url(#domeg)" stroke="#2f6f5e" stroke-width=".6"/>`;
  if (lv >= 3) s += [-6, -2, 2, 6].map(d => `<path d="M${x + d * 1.5} ${y - 3}Q${x + d * .6} ${y - 12} ${x} ${y - 14}" stroke="#64748b" stroke-width=".4" fill="none"/>`).join("") + `<path d="M${x - 9} ${y - 8}H${x + 9}" stroke="#64748b" stroke-width=".4"/>`;
  s += flag(-16, -14, 20, "#111827") + flag(16, -14, 20, "#2563eb");
  if (lv >= 2) s += flag(-16, 12, 20, "#16a34a");
  if (lv >= 3) s += goldTrim(-17, -14, 17, 12, 20);
  return s;
};
// Park (Deko, nicht ausbaubar): Brunnen, Bäume, Bänke
B.park = () => {
  let s = box(-20, -20, 20, 20, 0, 2, "#6fbf5f", { top: "#86d273" });
  s += `<g transform="${faceT(-20, -20, 2)}"><path d="M20 0V40M0 20H40" stroke="#e8dcc0" stroke-width="4"/><circle cx="20" cy="20" r="8" fill="#e8dcc0"/><circle cx="20" cy="20" r="5.5" fill="#38bdf8"/></g>`;
  const [x, y] = S(0, 0, 2); s += `<path d="M${x} ${y}v-5" stroke="#e0f2fe" stroke-width="1.4"/><path d="M${x - 3} ${y - 3}Q${x} ${y - 9} ${x + 3} ${y - 3}" stroke="#bae6fd" stroke-width=".8" fill="none"/>`;
  s += tree(-12, -12, 1) + tree(12, -12, .9) + tree(-12, 12, .9) + tree(13, 13, 1.1) + tree(-15, 2, .7);
  for (const [u, v] of [[6, -14], [-14, 6]]) s += box(u, v, u + 5, v + 1.5, 2, 3.5, "#92400e", { top: "#b45309" });
  return s;
};
// Baustelle (Stufe 0) und gesperrter Platz
function site() {
  let s = box(-20, -20, 20, 20, 0, 1.5, "#c2a36b", { top: "#d9bd86" });
  s += `<g transform="${faceT(-20, -20, 1.5)}"><rect x="3" y="3" width="34" height="34" fill="none" stroke="#f59e0b" stroke-width="1" stroke-dasharray="3 2"/></g>`;
  // Gerüst
  for (const [u, v] of [[-8, -8], [8, -8], [-8, 8], [8, 8]]) s += box(u - .5, v - .5, u + .5, v + .5, 1.5, 16, "#f59e0b", { top: "#fbbf24" });
  s += box(-8.5, -8.5, 8.5, 8.5, 9, 9.6, "#d97706", { noTop: false }) + box(-8.5, -8.5, 8.5, 8.5, 16, 16.6, "#d97706");
  // Schild
  const [x, y] = S(14, 14, 1.5); s += `<path d="M${x} ${y}v-8" stroke="#475569" stroke-width=".8"/><rect x="${x - 5}" y="${y - 13}" width="10" height="6" rx="1" fill="#fbbf24" stroke="#92400e" stroke-width=".5"/><path d="M${x - 2.6} ${y - 8.4}l2.6-3 2.6 3" stroke="#92400e" stroke-width=".9" fill="none"/>`;
  return s;
}
function lockedPlot() {
  let s = box(-20, -20, 20, 20, 0, 1.5, "#8fbf7a", { top: "#a7d38f" });
  s += `<g transform="${faceT(-20, -20, 1.5)}"><rect x="4" y="4" width="32" height="32" rx="3" fill="none" stroke="#6b8f5a" stroke-width="1" stroke-dasharray="2 2"/></g>`;
  const [x, y] = S(0, 0, 1.5);
  s += `<g transform="translate(${x} ${y - 9})"><path d="M-3.4-2V-4.4A3.4 3.4 0 0 1 3.4-4.4V-2" stroke="#475569" stroke-width="1.4" fill="none"/><rect x="-5" y="-2" width="10" height="8" rx="1.6" fill="#64748b"/><circle cy="1.4" r="1.2" fill="#e2e8f0"/></g>`;
  return s;
}

// ---- Stadt-Deko (nicht ausbaubar): Häuser, Schule, Teich, Einkaufszentrum, Parkplatz, Sportplatz ----
const DECOR = {};
function grass(c = "#7cc46c") { return box(-20, -20, 20, 20, 0, 1.5, c, { top: shade(c, .12) }) }
function house(u0, v0, u1, v1, h, wall, roof, alongU = true) {
  let s = box(u0, v0, u1, v1, 1.5, h, wall, { noTop: true });
  s += alongU ? pediment(u0 - .6, v0 - .6, u1 + .6, v1 + .6, h, 5, shade(wall, -.12), roof) : pedimentR(u0 - .6, v0 - .6, u1 + .6, v1 + .6, h, 5, shade(wall, -.12), roof);
  const w = u1 - u0, hh = h - 1.5;
  s += `<g transform="${faceL(u0, v1, 1.5)}"><rect x="${w * .18}" y="0" width="2.2" height="${Math.min(4.2, hh * .6)}" fill="#7c4a1e"/><rect x="${w * .55}" y="${hh * .45}" width="${w * .25}" height="${hh * .3}" fill="#cfe8ff" stroke="#fff" stroke-width=".4"/></g>`;
  s += `<g transform="${faceR(u1, v1, 1.5)}"><rect x="${(v1 - v0) * .35}" y="${hh * .45}" width="${(v1 - v0) * .3}" height="${hh * .3}" fill="#a9cdee"/></g>`;
  return s;
}
function car(u, v, alongU, c, z = 1.5) { // geparktes Auto
  const L = 4.2, W = 2.3; const [a0, b0, a1, b1] = alongU ? [u - L, v - W, u + L, v + W] : [u - W, v - L, u + W, v + L];
  let s = box(a0, b0, a1, b1, z, z + 2, c, { top: shade(c, .2) });
  const [c0, d0, c1, d1] = alongU ? [u - 2, v - W + .4, u + 1.8, v + W - .4] : [u - W + .4, v - 2, u + W - .4, v + 1.8];
  return s + box(c0, d0, c1, d1, z + 2, z + 3.6, "#cfe8ff", { top: shade(c, .3), right: "#8fb8e0" });
}
function fence(u0, u1, v, n = 8) { let s = ""; for (let i = 0; i <= n; i++) { const [x, y] = S(u0 + (u1 - u0) * i / n, v, 1.5); s += `<path d="M${x} ${y}v-2.4" stroke="#f8fafc" stroke-width=".6"/>` } const [x0, y0] = S(u0, v, 3.2), [x1, y1] = S(u1, v, 3.2); return s + `<path d="M${x0} ${y0}L${x1} ${y1}" stroke="#f8fafc" stroke-width=".5"/>` }
const HOUSE_COL = [["#f4e3c1", "#b45309"], ["#e0ecf8", "#334155"], ["#fde2e4", "#9f1239"], ["#e8f5e0", "#7c2d12"], ["#fff4cc", "#1e3a8a"], ["#ece4f7", "#4c1d95"]];
DECOR.houses = (k = 0) => {
  const A = HOUSE_COL[k % 6], Bc = HOUSE_COL[(k + 2) % 6], C = HOUSE_COL[(k + 4) % 6];
  let s = grass();
  if (k % 3 === 0) { // zwei Einfamilienhäuser mit Garten
    s += house(-16, -16, -2, -6, 11, ...A, true) + house(4, -16, 14, -2, 10, ...Bc, false);
    s += tree(-12, 6, .9) + tree(14, 8, 1) + fence(-18, 0, 14) + `<g transform="${faceT(-6, 2, 1.5)}"><rect width="10" height="8" rx="1" fill="#5fb0e8"/></g>`;
  } else if (k % 3 === 1) { // Reihenhäuser
    for (let i = 0; i < 3; i++) { const c = [A, Bc, C][i]; s += house(-18 + i * 11, -14, -8 + i * 11, -2, 12 + (i % 2) * 2, ...c, false) }
    s += tree(-12, 10, .8) + tree(2, 11, .9) + tree(14, 9, .8) + lamp(16, 0);
  } else { // kleines Mehrfamilienhaus
    s += box(-14, -14, 8, 2, 1.5, 24, A[0], { top: shade(A[0], -.2) });
    s += `<g transform="${faceL(-14, 2, 1.5)}">${windows(22, 22.5, 4, 4, "#a9cdee", { lit: 1 })}<rect x="9" y="0" width="4" height="4.5" fill="#7c4a1e"/></g><g transform="${faceR(8, 2, 1.5)}">${windows(16, 22.5, 3, 4, "#8fb8e0")}</g>`;
    s += box(-15, -15, 9, 3, 24, 25, A[1]) + tree(14, 12, 1) + tree(-14, 14, .8) + car(12, -12, false, "#ef4444");
  }
  return s;
};
DECOR.school = () => {
  let s = grass("#9fbf8a");
  s += `<g transform="${faceT(-20, -20, 1.5)}"><rect x="22" y="22" width="16" height="16" fill="#c9a77a"/><circle cx="30" cy="30" r="3.5" fill="none" stroke="#fff" stroke-width=".6"/><path d="M30 22V38" stroke="#fff" stroke-width=".5"/></g>`;
  s += box(-18, -18, 8, -6, 1.5, 16, "#c2410c", { top: "#7c2d12", right: "#9a3412" });
  s += `<g transform="${faceL(-18, -6, 1.5)}">${windows(26, 14.5, 6, 2, "#fef3c7")}<rect x="11" y="0" width="4" height="5" fill="#451a03"/></g>`;
  s += box(-18, -6, -8, 8, 1.5, 12, "#c2410c", { top: "#7c2d12", right: "#9a3412" });
  s += `<g transform="${faceL(-18, 8, 1.5)}">${windows(10, 10.5, 2, 2, "#fef3c7")}</g><g transform="${faceR(-8, 8, 1.5)}">${windows(14, 10.5, 3, 2, "#fde68a")}</g>`;
  s += box(-8, -14, -2, -8, 16, 22, "#ea580c", { top: "#7c2d12" });
  const [x, y] = S(-5, -8, 19); s += `<circle cx="${x - 1.5}" cy="${y + 1}" r="2" fill="#fff" stroke="#451a03" stroke-width=".4"/><path d="M${x - 1.5} ${y + 1}v-1.4M${x - 1.5} ${y + 1}h1" stroke="#111" stroke-width=".35"/>`;
  s += flag(-17, -17, 16, "#2563eb");
  s += box(10, 10, 16, 18, 1.5, 4.6, "#facc15", { top: "#fde047", right: "#ca8a04" }) + `<g transform="${faceL(10, 18, 2.6)}"><rect x=".6" y=".4" width="4.8" height="1.4" fill="#1e293b"/></g>`;
  return s + tree(16, -14, .9);
};
DECOR.pond = () => {
  let s = grass();
  s += `<g transform="${faceT(-20, -20, 1.5)}"><path d="M8 14C6 6 16 3 24 5C33 6 37 13 35 21C34 30 26 35 17 33C9 31 10 22 8 14Z" fill="#d9c79a"/><path d="M10 15C9 8 17 6 24 7.5C31 9 34 14 33 21C32 28 25 32 18 31C11 29 11 22 10 15Z" fill="#3fa9e0"/><path d="M14 13C16 11 20 10 23 11" stroke="#bfe9ff" stroke-width=".8" fill="none"/><ellipse cx="26" cy="24" rx="3" ry="2" fill="#4caf50"/><ellipse cx="17" cy="21" rx="2.2" ry="1.4" fill="#4caf50"/></g>`;
  for (const [u, v] of [[-10, 8], [-8, 11], [10, -9]]) { const [x, y] = S(u, v, 1.5); s += `<path d="M${x} ${y}v-4M${x + 1} ${y}v-3M${x - 1} ${y}v-3.4" stroke="#3f7f3a" stroke-width=".5"/>` }
  s += box(12, 8, 18, 9.5, 1.5, 3.4, "#92400e", { top: "#b45309" }) + tree(-15, -14, 1.1) + tree(14, -15, .9) + tree(15, 15, .8);
  return s;
};
DECOR.mall = () => {
  let s = box(-20, -20, 20, 20, 0, 1.5, "#a8b0ba", { top: "#c3c9d1" });
  s += box(-18, -18, 16, 10, 1.5, 15, "#e5e7eb", { top: "#cbd5e1", right: "#9ca3af" });
  s += `<g transform="${faceL(-18, 10, 1.5)}"><rect x="2" y="1" width="30" height="5" fill="#93c5fd" stroke="#fff" stroke-width=".4"/><rect x="0" y="9" width="34" height="3.4" fill="#0f766e"/><text x="17" y="11.7" font-family="Arial" font-size="3" font-weight="700" fill="#fff" text-anchor="middle" transform="scale(1 -1) translate(0 -23.4)">MALL</text></g>`;
  s += `<g transform="${faceR(16, 10, 1.5)}">${windows(28, 13.5, 5, 1, "#bfdbfe", { my: 6 })}</g>`;
  s += box(-6, 10, 4, 15, 1.5, 11, "#7dd3fc", { top: "#e0f2fe", right: "#38bdf8" }) + `<g transform="${faceL(-6, 15, 1.5)}"><rect x="3" y="0" width="4" height="6" fill="#0c4a6e"/></g>`;
  for (const [u, v] of [[-12, -12], [0, -12], [8, -4]]) s += box(u, v, u + 4, v + 4, 15, 17.5, "#9ca3af", { top: "#d1d5db" });
  s += box(10, 13, 15, 17, 1.5, 3, "#64748b", { top: "#94a3b8" });
  return s;
};
DECOR.parking = () => {
  let s = box(-20, -20, 20, 20, 0, 1.2, "#475569", { top: "#5b6677" });
  s += `<g transform="${faceT(-20, -20, 1.2)}"><g stroke="#e2e8f0" stroke-width=".6">${[0, 1, 2, 3, 4].map(i => `<path d="M${4 + i * 8} 3V14M${4 + i * 8} 26V37"/>`).join("")}</g><path d="M2 20H38" stroke="#facc15" stroke-width=".5" stroke-dasharray="2 2"/></g>`;
  s += car(-12, -11, false, "#2563eb", 1.2) + car(4, -11, false, "#f8fafc", 1.2) + car(-4, 11, false, "#16a34a", 1.2) + car(12, 11, false, "#f59e0b", 1.2);
  return s + lamp(-19, 0) + lamp(19, 0);
};
DECOR.sports = () => {
  let s = box(-20, -20, 20, 20, 0, 1.5, "#2f9e4f", { top: "#3fae5c" });
  s += `<g transform="${faceT(-20, -20, 1.5)}"><rect x="4" y="5" width="32" height="30" fill="none" stroke="#fff" stroke-width=".7"/><path d="M4 20H36" stroke="#fff" stroke-width=".6"/><circle cx="20" cy="20" r="4" fill="none" stroke="#fff" stroke-width=".6"/><rect x="14" y="5" width="12" height="5" fill="none" stroke="#fff" stroke-width=".5"/><rect x="14" y="30" width="12" height="5" fill="none" stroke="#fff" stroke-width=".5"/>${[0, 1, 2, 3, 4, 5].map(i => `<rect x="${4 + i * 5.33}" y="5" width="2.66" height="30" fill="#fff" opacity=".06"/>`).join("")}</g>`;
  for (const v of [-15, 15]) { const [x0, y0] = S(-4, v, 1.5), [x1, y1] = S(4, v, 1.5); s += `<path d="M${x0} ${y0}v-3.5L${x1} ${y1 - 3.5}V${y1}" stroke="#fff" stroke-width=".7" fill="none"/>` }
  s += box(-20, -20, -15, 20, 1.5, 3.5, "#94a3b8") + box(-20, -20, -17.5, 20, 3.5, 5.5, "#cbd5e1") + box(-19.6, -18, -17.6, 18, 5.5, 6, "#2563eb");
  return s;
};
const DEFS = `<defs><linearGradient id="bullg" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#fff3b0"/><stop offset=".45" stop-color="#f2c14e"/><stop offset="1" stop-color="#a86b09"/></linearGradient><radialGradient id="vaultg" cx=".35" cy=".3" r=".9"><stop offset="0" stop-color="#e5e7eb"/><stop offset=".6" stop-color="#9ca3af"/><stop offset="1" stop-color="#4b5563"/></radialGradient><linearGradient id="domeg" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#6fc7a8"/><stop offset=".5" stop-color="#4fa88a"/><stop offset="1" stop-color="#2f6f5e"/></linearGradient></defs>`;
// Öffentlich: Sprite eines Gebäudes. state: "locked" | 0..3
function building(id, state) {
  const dm = /^(houses|school|pond|mall|parking|sports)(\d*)$/.exec(id);
  if (dm) return DEFS + (["pond", "sports", "parking"].includes(dm[1]) ? "" : shadow()) + DECOR[dm[1]](+dm[2] || 0);
  if (state === "locked") return DEFS + shadow() + lockedPlot();
  if (!state) return DEFS + shadow() + site();
  if (state === 1 && SMALL[id]) return DEFS + shadow() + SMALL[id]();
  return DEFS + shadow() + B[id](state);
}
if (typeof module !== "undefined") module.exports = { building, S };
