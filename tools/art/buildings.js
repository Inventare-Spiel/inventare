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

// ---- Ausbaubare Wahrzeichen (v13): ruhiger, realistischer Look mit Stein, Ziegel, Kupfer und Glas ----
// Bewegte Teile (Fahnen, Uhren, Laufbänder, Kräne, Lichter …) stehen nicht im SVG, sondern in ANIM
// und werden in der App live gezeichnet (lib/widgets/building_anims.dart, Daten aus mkassets.js).
let ANIM = [];
const r2 = n => +(+n).toFixed(2);
const anim = o => { ANIM.push(o); return "" };
const M = tf => tf.match(/matrix\(([^)]*)\)/)[1].trim().split(/\s+/).map(Number);
// Fläche ohne Spiegelung (y nach unten), für Schrift: links vorne bzw. rechts
const faceLt = (u0, v1, z) => { const [x, y] = S(u0, v1, z); return `matrix(1 .5 0 1 ${x.toFixed(2)} ${y.toFixed(2)})` };
const faceRt = (u1, v1, z) => { const [x, y] = S(u1, v1, z); return `matrix(1 -.5 0 1 ${x.toFixed(2)} ${y.toFixed(2)})` };

const C = {
  stone: "#e3d8bf", stoneT: "#f1eadb", stoneR: "#bcae8c",
  marble: "#ebe8e1", marbleT: "#f8f6f1", marbleR: "#c3beb2",
  brick: "#a65438", brickT: "#c06a4f", brickR: "#7b3b27",
  slate: "#4f5b69", copper: "#5e9e8d", copperR: "#3f7668",
  granite: "#8e8a83", graniteT: "#aaa69e", graniteR: "#6a665f",
  glass: "#36607e", glassR: "#264761", pave: "#d8d3c7", lawn: "#7dbb67",
};
const stoneBox = (u0, v0, u1, v1, z0, z1, k = "stone") => box(u0, v0, u1, v1, z0, z1, C[k], { top: C[k + "T"], right: C[k + "R"] });
function cornice(u0, v0, u1, v1, z, c = C.stoneT, d = .8, h = 1.3) { return box(u0 - d, v0 - d, u1 + d, v1 + d, z, z + h, c, { top: shade(c, .25), right: shade(c, -.22) }) }
function band(u0, v0, u1, v1, z, c) { return box(u0 - .25, v0 - .25, u1 + .25, v1 + .25, z, z + .6, c, { noTop: true, right: shade(c, -.2) }) }
// Rasen / Pflaster auf der Grundplatte
function ground(u0, v0, u1, v1, c, z = 2.5) { return `<g transform="${faceT(u0, v0, z)}"><rect width="${u1 - u0}" height="${v1 - v0}" fill="${c}"/></g>` }
// Steinfenster mit hellem Rahmen und Sims; o.arch = Rundbogen, o.live = einige Fenster gehen sanft an und aus
function sw(tf, w, h, cols, rows, o = {}) {
  const mx = o.mx ?? 1.4, my = o.my ?? 1.4, gx = (w - 2 * mx) / cols, gy = (h - 2 * my) / rows;
  const gl = o.glass || "#3f5468", fr = o.frame || "#f7f3ea";
  let s = `<g transform="${tf}">`; const lights = [];
  for (let i = 0; i < cols; i++) for (let j = 0; j < rows; j++) {
    if (o.skip && o.skip(i, j)) continue;
    const ww = gx * (o.ww ?? .52), wh = gy * (o.wh ?? .64), x = mx + i * gx + (gx - ww) / 2, y = my + j * gy + (gy - wh) / 2;
    const p = (a, b, c, d, f) => o.arch ? `<path d="M${r2(a)} ${r2(b)}h${r2(c)}v${r2(d - c / 2)}q0 ${r2(c / 2)} ${r2(-c / 2)} ${r2(c / 2)}q${r2(-c / 2)} 0 ${r2(-c / 2)} ${r2(-c / 2)}z" fill="${f}"/>` : `<rect x="${r2(a)}" y="${r2(b)}" width="${r2(c)}" height="${r2(d)}" fill="${f}"/>`;
    s += p(x - .35, y - .35, ww + .7, wh + .7, fr) + p(x, y, ww, wh, gl);
    if (!o.arch) s += `<path d="M${r2(x + ww / 2)} ${r2(y)}v${r2(wh)}" stroke="${fr}" stroke-width=".25"/>`;
    s += `<rect x="${r2(x - .6)}" y="${r2(y - .85)}" width="${r2(ww + 1.2)}" height=".5" fill="${fr}"/>`;
    if (o.live && (i * 7 + j * 3 + (o.seed || 0)) % 5 === 0) lights.push([r2(x), r2(y), r2(ww), r2(o.arch ? wh - ww / 2 : wh)]);
  }
  if (lights.length) anim({ k: "lights", m: M(tf), r: lights, c: o.lit || "#ffd98a", ph: o.seed || 0 });
  return s + "</g>";
}
// Glasfassade mit Spiegelung, Geschossbändern und Pfosten
function curtain(tf, w, h, cols, rows, base, o = {}) {
  const mull = o.mull || "#d7e0ea";
  let s = `<g transform="${tf}"><rect width="${r2(w)}" height="${r2(h)}" fill="${base}"/>`;
  s += `<path d="M${r2(w * .1)} 0H${r2(w * .38)}L${r2(w * .78)} ${r2(h)}H${r2(w * .5)}Z" fill="#ffffff" opacity=".13"/><path d="M${r2(w * .5)} 0H${r2(w * .58)}L${r2(w * .98)} ${r2(h)}H${r2(w * .9)}Z" fill="#ffffff" opacity=".09"/>`;
  const lights = [];
  for (let j = 1; j < rows; j++) s += `<rect y="${r2(h * j / rows - .25)}" width="${r2(w)}" height=".5" fill="${mull}" opacity=".75"/>`;
  for (let i = 1; i < cols; i++) s += `<rect x="${r2(w * i / cols - .12)}" width=".24" height="${r2(h)}" fill="${mull}" opacity=".45"/>`;
  if (o.live) for (let i = 0; i < cols; i++) for (let j = 0; j < rows; j++) if ((i * 5 + j * 11 + (o.seed || 0)) % 9 === 0) lights.push([r2(w * i / cols + .3), r2(h * j / rows + .4), r2(w / cols - .6), r2(h / rows - .8)]);
  if (lights.length) anim({ k: "lights", m: M(tf), r: lights, c: o.lit || "#ffe2a6", ph: o.seed || 0 });
  return s + "</g>";
}
// Fensterbänder (Büro): Beton und Glas im Wechsel
function ribbon(tf, w, h, floors, glass, conc, o = {}) {
  let s = `<g transform="${tf}"><rect width="${r2(w)}" height="${r2(h)}" fill="${glass}"/><path d="M${r2(w * .15)} 0H${r2(w * .4)}L${r2(w * .75)} ${r2(h)}H${r2(w * .5)}Z" fill="#fff" opacity=".12"/>`;
  const fh = h / floors, lights = [];
  for (let j = 0; j < floors; j++) {
    s += `<rect y="${r2(j * fh)}" width="${r2(w)}" height="${r2(fh * .38)}" fill="${conc}"/>`;
    for (let i = 1; i < Math.round(w / 2.6); i++) s += `<rect x="${r2(i * 2.6 - .1)}" y="${r2(j * fh + fh * .38)}" width=".2" height="${r2(fh * .62)}" fill="${conc}" opacity=".6"/>`;
    if (o.live) for (let i = 0; i < Math.round(w / 2.6) - 1; i++) if ((i * 3 + j * 7 + (o.seed || 0)) % 7 === 0) lights.push([r2(i * 2.6 + .2), r2(j * fh + fh * .42), 2.2, r2(fh * .52)]);
  }
  if (lights.length) anim({ k: "lights", m: M(tf), r: lights, c: "#ffe2a6", ph: o.seed || 0 });
  return s + "</g>";
}
// Walmdach / Mansarde über u0..u1, v0..v1, Einzug i
function hip(u0, v0, u1, v1, z, h, i, c) {
  let s = poly([S(u0, v1, z), S(u1, v1, z), S(u1 - i, v1 - i, z + h), S(u0 + i, v1 - i, z + h)], c, EDGE);
  s += poly([S(u1, v1, z), S(u1, v0, z), S(u1 - i, v0 + i, z + h), S(u1 - i, v1 - i, z + h)], shade(c, -.2), EDGE);
  s += poly([S(u0 + i, v0 + i, z + h), S(u1 - i, v0 + i, z + h), S(u1 - i, v1 - i, z + h), S(u0 + i, v1 - i, z + h)], shade(c, .15), EDGE);
  return s;
}
// Kuppel: Tambour-Ellipse plus Halbkugel (fill = Farbe oder url(#…))
function dome(u, v, z, r, fill, o = {}) {
  const [x, y] = S(u, v, z), ry = r * (o.tall ?? .95);
  let s = `<ellipse cx="${r2(x)}" cy="${r2(y)}" rx="${r2(r)}" ry="${r2(r / 2)}" fill="${o.base || "#9aa39f"}"/>`;
  s += `<path d="M${r2(x - r)} ${r2(y)}C${r2(x - r)} ${r2(y - ry * 1.3)} ${r2(x + r)} ${r2(y - ry * 1.3)} ${r2(x + r)} ${r2(y)}Q${r2(x)} ${r2(y + r * .32)} ${r2(x - r)} ${r2(y)}Z" fill="${fill}" stroke="${o.edge || "#2f5f54"}" stroke-width=".45"/>`;
  if (o.ribs) for (const d of [-.6, -.25, .1, .45]) s += `<path d="M${r2(x + d * r)} ${r2(y + r * .1 * (1 - Math.abs(d)))}Q${r2(x + d * r * .55)} ${r2(y - ry * .85)} ${r2(x)} ${r2(y - ry * .98)}" stroke="${o.edge || "#2f5f54"}" stroke-width=".3" fill="none" opacity=".8"/>`;
  if (o.lantern) s += `<rect x="${r2(x - 1.2)}" y="${r2(y - ry * .98 - 3)}" width="2.4" height="3" fill="${o.lantern}"/><path d="M${r2(x - 1.6)} ${r2(y - ry * .98 - 3)}L${r2(x)} ${r2(y - ry * .98 - 5.4)}L${r2(x + 1.6)} ${r2(y - ry * .98 - 3)}Z" fill="${shade(o.lantern, -.25)}"/>`;
  return s;
}
// Säule mit Basis und Kapitell
function column(u, v, z0, z1, c = "#f7f4ec") {
  return box(u - 1.25, v - 1.25, u + 1.25, v + 1.25, z0, z0 + .7, c, { right: shade(c, -.2) }) + box(u - .85, v - .85, u + .85, v + .85, z0 + .7, z1 - .9, c, { top: c, right: shade(c, -.2) }) + box(u - 1.3, v - 1.3, u + 1.3, v + 1.3, z1 - .9, z1, c, { right: shade(c, -.2) });
}
const colsFront = (u0, u1, v, z0, z1, n, c) => { let s = ""; for (let i = 0; i < n; i++) s += column(u0 + (u1 - u0) * (n === 1 ? .5 : i / (n - 1)), v, z0, z1, c); return s };
// Freitreppe vor der linken Front (v = v1), n Stufen
function stairs(u0, u1, v1, z0, n, c = C.marble) { let s = ""; for (let k = 0; k < n; k++) s += box(u0, v1, u1, v1 + (n - k) * 1.1, z0 + k * .75, z0 + (k + 1) * .75, c, { top: shade(c, .2), right: shade(c, -.2) }); return s }
// Fahne: Mast im SVG, Tuch weht in der App
function flag(u, v, z, c = "#ef4444", h = 12) {
  const [x, y] = S(u, v, z);
  anim({ k: "flag", x: r2(x), y: r2(y - h), c, w: 6.6, h: 4.2, ph: r2((u * 7 + v * 3) % 6) });
  return `<path d="M${r2(x)} ${r2(y)}V${r2(y - h - .6)}" stroke="#5b6676" stroke-width=".8"/><circle cx="${r2(x)}" cy="${r2(y - h - .8)}" r=".6" fill="#e5e7eb"/>`;
}
function blink(u, v, z, c = "#ff4d4d", ph = 0) { const [x, y] = S(u, v, z); return anim({ k: "blink", x: r2(x), y: r2(y), c, ph }) }
function antenna(u, v, z, h, ph = 0) { const [x, y] = S(u, v, z); blink(u, v, z + h, "#ff4d4d", ph); return `<path d="M${r2(x)} ${r2(y)}V${r2(y - h)}" stroke="#9aa5b4" stroke-width=".8"/><path d="M${r2(x - 1.2)} ${r2(y - h * .45)}H${r2(x + 1.2)}" stroke="#9aa5b4" stroke-width=".5"/>` }
// Uhr auf einer Fläche (lokal x, y, Radius r): Zifferblatt im SVG, Zeiger in der App
function clock(tf, x, y, r) { anim({ k: "clock", m: M(tf), x, y, r }); return `<g transform="${tf}"><circle cx="${x}" cy="${y}" r="${r + .45}" fill="#c9a24a"/><circle cx="${x}" cy="${y}" r="${r}" fill="#fbf8ef"/>${[0, 90, 180, 270].map(a => `<rect x="${r2(x - .12)}" y="${r2(y + r - .9)}" width=".24" height=".7" fill="#334155" transform="rotate(${a} ${x} ${y})"/>`).join("")}</g>` }
function bench(u, v, alongU = true) { return alongU ? box(u, v, u + 4.5, v + 1.3, 2.5, 3.6, "#8a5a33", { top: "#a8703f" }) : box(u, v, u + 1.3, v + 4.5, 2.5, 3.6, "#8a5a33", { top: "#a8703f" }) }
function bollard(u, v) { return box(u - .5, v - .5, u + .5, v + .5, 2.5, 4.4, "#3b4350", { top: "#6b7380" }) }
function shrub(u, v, s = 1, c = "#4f9a46") { const [x, y] = S(u, v, 2.5); return `<ellipse cx="${r2(x)}" cy="${r2(y - 1.2 * s)}" rx="${r2(2.6 * s)}" ry="${r2(1.7 * s)}" fill="${c}"/><ellipse cx="${r2(x - .7 * s)}" cy="${r2(y - 1.9 * s)}" rx="${r2(1.3 * s)}" ry="${r2(.8 * s)}" fill="${shade(c, .3)}"/>` }
function conifer(u, v, s = 1) { const [x, y] = S(u, v, 2.5); return `<ellipse cx="${r2(x)}" cy="${r2(y)}" rx="${r2(2.6 * s)}" ry="${r2(1.2 * s)}" fill="#0b1220" opacity=".18"/><path d="M${r2(x)} ${r2(y - 12 * s)}L${r2(x + 3.2 * s)} ${r2(y - 1.5 * s)}H${r2(x - 3.2 * s)}Z" fill="#2f7d4a"/><path d="M${r2(x)} ${r2(y - 12 * s)}L${r2(x + 3.2 * s)} ${r2(y - 1.5 * s)}H${r2(x)}Z" fill="#256640"/>` }
function lampPost(u, v) { const [x, y] = S(u, v, 2.5); anim({ k: "lamp", x: r2(x), y: r2(y - 9.4) }); return `<path d="M${r2(x)} ${r2(y)}v-9" stroke="#2f3a48" stroke-width=".75"/><rect x="${r2(x - .9)}" y="${r2(y - 10.6)}" width="1.8" height="1.6" rx=".4" fill="#f5e7b8" stroke="#2f3a48" stroke-width=".3"/>` }
// Bronze-Bulle (Seitenansicht)
const BULL = `<path d="M-9-7C-9-11-6-13-2-13H5C7-13 8-12 9-11L12-12C13-14 14-15 13-17C15-15 15-13 14-11L12-9C12-7 11-6 10-5V-1H8.4V-4.4C6-4 3-4 0-4.6L-2-1H-3.6L-2.6-5C-4-5.6-5-6-6-6.6L-7-1H-8.6L-8-7Z" fill="url(#bronzeg)" stroke="#3f2a12" stroke-width=".45"/><path d="M-8-9C-10-9-11-8-12-6" stroke="#5a3d1b" stroke-width=".8" fill="none"/><path d="M11-12.6C10-14.4 10.4-15.6 11.4-16.4" stroke="#e8cf9a" stroke-width=".6" fill="none"/><path d="M-5-11.6C-1-12.6 3-12.4 6-11.4" stroke="#e3c48a" stroke-width=".5" fill="none" opacity=".7"/><circle cx="10.8" cy="-10.6" r=".45" fill="#1c1208"/>`;
const SMALL = {};
const B = {};

// Akademie: Backstein-Universität mit Uhrturm und Kupferhaube
B.acad = lv => {
  let s = plinth("#d6d1c4") + ground(-20, -20, 20, 20, C.lawn) + ground(-3, 8, 3, 20, C.pave);
  if (lv === 1) {
    s += box(-12, -8, 8, 6, 2.5, 11, C.brick, { top: C.brickT, right: C.brickR }) + band(-12, -8, 8, 6, 7, "#efe6d2");
    s += sw(faceL(-12, 6, 2.5), 20, 8.5, 4, 1, { arch: 1, skip: i => i === 2, live: 1 }) + `<g transform="${faceL(-12, 6, 2.5)}"><rect x="10.6" y="0" width="3" height="5" fill="#5a3a22"/><rect x="10.2" y="5" width="3.8" height=".6" fill="#efe6d2"/></g>`;
    s += sw(faceR(8, 6, 2.5), 14, 8.5, 3, 1, { arch: 1 });
    s += pediment(-12.6, -8.6, 8.6, 6.6, 11, 5.5, shade(C.brick, -.1), C.slate);
    s += box(-3.5, -2.5, -.5, .5, 13.5, 17, "#efe6d2", { right: "#cbbf9f" }) + hip(-4, -3, 0, 1, 17, 3, 2, C.copper);
    return s + tree(14, 14, .85) + shrub(-14, 12, .8) + shrub(12, -14, .7);
  }
  const h = 17;
  s += tree(16, -16, .8) + conifer(-18, -17, .8);
  s += box(-17, -12, 14, 6, 2.5, h, C.brick, { top: C.brickT, right: C.brickR });
  s += band(-17, -12, 14, 6, 3.4, "#efe6d2") + band(-17, -12, 14, 6, 9.6, "#efe6d2");
  s += sw(faceL(-17, 6, 3.4), 31, 13, 7, 2, { arch: 1, live: 1, skip: (i, j) => i === 3 && j === 0, seed: 1 });
  s += sw(faceR(14, 6, 3.4), 18, 13, 4, 2, { arch: 1 });
  s += pediment(-17.6, -12.6, 14.6, 6.6, h, 7, shade(C.brick, -.1), C.slate);
  // Dachgauben
  for (const u of [-12, -4, 6]) s += box(u, -1.5, u + 2.6, 1.5, h + 1.5, h + 4, "#efe6d2", { top: C.slate }) ;
  // Portal mit Säulen
  s += stairs(-5, 3, 6, 2.5, 2, "#e9e2d2") + colsFront(-4, 2, 8, 4, 12.5, 3, "#f5efe2") + box(-5, 5.5, 3, 9.4, 12.5, 14, "#efe6d2", { top: "#f8f2e4", right: "#cbbf9f" }) + pedimentR(-5, 5.5, 3, 9.4, 14, 3.2, "#efe6d2", C.slate);
  // Uhrturm
  const th = lv >= 3 ? 38 : 32;
  s += box(-4, -6, 2, 0, h, th, C.brick, { top: C.brickT, right: C.brickR }) + cornice(-4, -6, 2, 0, th, "#efe6d2", .5, 1);
  s += clock(faceL(-4, 0, th - 9), 3, 4, 2.2) + clock(faceR(2, 0, th - 9), 3, 4, 2.2);
  s += box(-3.6, -5.6, 1.6, -.4, th + 1, th + 4.5, "#efe6d2", { right: "#cbbf9f" }) + `<g transform="${faceL(-3.6, -.4, th + 1)}"><path d="M1.2 0v2.6q0 1 .8 1q.8 0 .8-1V0zM3.4 0v2.6q0 1 .8 1q.8 0 .8-1V0z" fill="#3f3a33"/></g>`;
  s += dome(-1, -3, th + 4.5, 3.4, "url(#copg)", { base: "#cbbf9f", lantern: lv >= 3 ? "#d4ae4d" : C.copper, tall: 1.2 });
  if (lv >= 3) {
    // Seitenflügel und Efeu
    s += box(8, -19, 18, -8, 2.5, 13, C.brick, { top: C.brickT, right: C.brickR }) + sw(faceR(18, -8, 2.5), 11, 10.5, 2, 2, { arch: 1, live: 1, seed: 3 }) + pedimentR(7.4, -19.6, 18.6, -7.4, 13, 5, shade(C.brick, -.1), C.slate);
    for (const [u, z] of [[-15, 6], [-13, 4], [10, 7], [12, 4]]) { const [x, y] = S(u, 6, z); s += `<ellipse cx="${r2(x)}" cy="${r2(y)}" rx="2.4" ry="3.4" fill="#3f8a3c" opacity=".9"/><ellipse cx="${r2(x + .6)}" cy="${r2(y - 1)}" rx="1.2" ry="1.6" fill="#5fae54"/>` }
    s += flag(-14, -10, h + 5.5, "#1e3a8a", 10) + lampPost(-6, 16) + lampPost(5, 16);
  }
  s += tree(-16, 15, .95) + tree(15, 14, .9) + shrub(-10, 12) + shrub(9, 12) + bench(6, 17);
  return s;
};

// Handelssaal: moderner Börsensaal aus dunklem Glas mit Laufband und Video-Ecke
B.trade = lv => {
  let s = plinth("#cfd3d8") + ground(-20, -20, 20, 20, "#c9cdd3");
  if (lv === 1) {
    s += box(-13, -10, 10, 8, 2.5, 4, C.granite, { top: C.graniteT, right: C.graniteR });
    s += box(-13, -10, 10, 8, 4, 11, C.glass, { top: "#5a7891", right: C.glassR });
    s += curtain(faceL(-13, 8, 4), 23, 7, 8, 2, C.glass, { live: 1 }) + curtain(faceR(10, 8, 4), 18, 7, 6, 2, C.glassR);
    s += box(-13.3, -10.3, 10.3, 8.3, 8.4, 10.4, "#0b1018", { top: "#2b3442" }) + anim({ k: "ticker", m: M(faceL(-13.3, 8.3, 8.5)), w: 23.6, h: 1.8 }) + anim({ k: "ticker", m: M(faceR(10.3, 8.3, 8.5)), w: 18.6, h: 1.8, ph: 7 });
    return s + tree(14, 14, .8) + bollard(-6, 12) + bollard(-2, 12) + bollard(2, 12);
  }
  const h = lv >= 3 ? 24 : 21;
  s += box(-18, -15, 12, 11, 2.5, 6.5, C.granite, { top: C.graniteT, right: C.graniteR });
  s += `<g transform="${faceL(-18, 11, 2.5)}"><rect x="1" y="0" width="28" height="3.6" fill="#24384a"/><rect x="11" y="0" width="5" height="3.6" fill="#141c26"/></g>`;
  s += box(-18, -15, 12, 11, 6.5, h, C.glass, { top: "#6b8597", right: C.glassR });
  s += curtain(faceL(-18, 11, 6.5), 30, h - 6.5, 10, 4, C.glass, { live: 1, seed: 2 }) + curtain(faceR(12, 11, 6.5), 26, h - 6.5, 8, 4, C.glassR, { seed: 5 });
  s += box(-18.4, -15.4, 12.4, 11.4, 12, 14.4, "#0b1018", { top: "#1f2732" });
  s += anim({ k: "ticker", m: M(faceL(-18.4, 11.4, 12.2)), w: 30.8, h: 2 }) + anim({ k: "ticker", m: M(faceR(12.4, 11.4, 12.2)), w: 26.8, h: 2, ph: 9 });
  s += cornice(-18, -15, 12, 11, h, "#9aa6b2", .5, .8);
  // Technik auf dem Dach
  s += box(-14, -11, -8, -6, h + .8, h + 3.4, "#9aa3ad", { top: "#c2c9d1" }) + box(-4, -12, 2, -8, h + .8, h + 2.6, "#9aa3ad", { top: "#c2c9d1" });
  // Video-Ecke mit Kurs-Bildschirmen
  const vh = lv >= 3 ? 34 : 30;
  s += box(6, 5, 16, 15, 2.5, vh, "#1a2330", { top: "#3a4655", right: "#111821" });
  s += `<g transform="${faceL(6, 15, 7)}"><rect x=".6" y="0" width="8.8" height="${vh - 9}" fill="#05080d"/></g><g transform="${faceR(16, 15, 7)}"><rect x=".6" y="0" width="8.8" height="${vh - 9}" fill="#05080d"/></g>`;
  s += anim({ k: "chart", m: M(faceL(6, 15, 7)), x: 1.2, y: .6, w: 7.6, h: vh - 10.2, ph: 0 }) + anim({ k: "chart", m: M(faceR(16, 15, 7)), x: 1.2, y: .6, w: 7.6, h: vh - 10.2, ph: 3 });
  s += box(6, 5, 16, 15, 2.5, 5, "#2a3542", { noTop: true });
  if (lv >= 3) {
    s += box(-14, -11, 4, 3, h + .8, h + 7, C.glass, { top: "#6b8597", right: C.glassR }) + curtain(faceL(-14, 3, h + .8), 18, 6.2, 6, 2, C.glass, { live: 1, seed: 4 });
    const [x, y] = S(-2, -6, h + 7); s += `<g transform="translate(${r2(x)} ${r2(y)})"><path d="M0 0v-3" stroke="#94a3b8" stroke-width=".8"/><path d="M-4.6-3A4.6 2.6 0 0 0 4.6-3Z" fill="#e5e7eb" stroke="#64748b" stroke-width=".45" transform="rotate(-20 0 -3)"/></g>` + antenna(-12, -9, h + 7, 8, 1);
  }
  s += bollard(-14, 14) + bollard(-10, 14) + bollard(-6, 14) + tree(-17, 16, .8) + lampPost(2, 17);
  return s;
};

// Bullen-Platz: gepflasterter Platz mit Bronze-Bullen auf Granitsockel
B.bull = lv => {
  let s = plinth("#cfc8b8") + ground(-20, -20, 20, 20, "#d9d2c2");
  s += `<g transform="${faceT(-20, -20, 2.5)}"><circle cx="20" cy="20" r="${lv === 1 ? 10 : 16}" fill="#cbc3b0"/>${[4, 8, 12].filter(r => lv > 1 || r < 10).map(r => `<circle cx="20" cy="20" r="${r}" fill="none" stroke="#bcb39e" stroke-width=".5"/>`).join("")}${[0, 30, 60, 90, 120, 150].map(a => `<path d="M20 ${lv === 1 ? 10 : 4}V${lv === 1 ? 30 : 36}" transform="rotate(${a} 20 20)" stroke="#bcb39e" stroke-width=".35"/>`).join("")}</g>`;
  if (lv >= 3) {
    // Brunnen hinten links
    const [x, y] = S(-11, -11, 2.5);
    s += box(-15, -15, -7, -7, 2.5, 4, "#b9b2a2", { top: "#d4ccbb" }) + `<g transform="${faceT(-14, -14, 4)}"><rect width="6" height="6" fill="#5bb3d9"/></g>`;
    s += anim({ k: "fountain", x: r2(x), y: r2(y - 1.5), r: 3 });
  }
  if (lv >= 2) s += tree(-16, -14, .8) + lampPost(12, -16) + bench(14, -12, false);
  const pw = lv === 1 ? 4 : 7;
  s += box(-pw, -pw * .6, pw, pw * .6, 2.5, lv === 1 ? 4.5 : 6, C.granite, { top: C.graniteT, right: C.graniteR });
  if (lv >= 2) s += `<g transform="${faceL(-pw, pw * .6, 3)}"><rect x="${pw - 2.4}" y=".4" width="4.8" height="2" fill="#b08d57"/></g>`;
  const sc = lv === 1 ? .85 : 1.3 + lv * .1, [x, y] = S(0, 0, lv === 1 ? 4.5 : 6);
  s += `<g transform="translate(${r2(x)} ${r2(y + .6)}) scale(${r2(sc)})"><ellipse rx="9" ry="2" fill="#0b1220" opacity=".22"/>${BULL}</g>`;
  if (lv === 1) return s + lampPost(-12, 12) + tree(14, 12, .8) + bench(8, -16);
  for (const a of [0, 1, 2, 3, 4, 5, 6, 7]) { const t = a / 8 * Math.PI * 2; if (Math.abs(Math.sin(t)) < .2 && Math.cos(t) > 0) continue; s += bollard(13 * Math.cos(t), 13 * Math.sin(t)) }
  s += lampPost(-16, 12) + tree(16, 13, .9) + bench(-13, 15);
  if (lv >= 3) s += flag(-17, 4, 2.5, "#1e3a8a", 15) + flag(4, -17, 2.5, "#16a34a", 15) + shrub(16, -2) + shrub(-2, 17);
  return s;
};

// Konzernzentrale: Firmensitz mit Fensterbändern, Logo und Firmenfahnen
B.corp = lv => {
  let s = plinth("#d3d7dc") + ground(-20, -20, 20, 20, C.lawn) + ground(-20, 8, 20, 13, C.pave) + ground(-6, 8, 0, 20, C.pave);
  const logo = (tf, w) => `<g transform="${tf}"><rect x=".4" y=".4" width="${w - .8}" height="5.2" rx=".8" fill="#0f766e"/><circle cx="2.8" cy="3" r="1.4" fill="none" stroke="#fde68a" stroke-width=".7"/><rect x="5" y="2.4" width="${w - 7}" height="1.2" fill="#e6fffa"/></g>`;
  if (lv === 1) {
    s += box(-13, -9, 7, 5, 2.5, 11, "#e5e7eb", { top: "#f3f4f6", right: "#b8bec7" });
    s += ribbon(faceL(-13, 5, 2.5), 20, 8.5, 2, "#3d6b7a", "#e5e7eb", { live: 1 }) + ribbon(faceR(7, 5, 2.5), 14, 8.5, 2, "#2f5662", "#c9ced6");
    s += box(-9, -2, 1, -1, 11, 17, "#f8fafc", { right: "#cbd5e1" }) + logo(faceL(-9, -1, 11), 10);
    return s + flag(10, 10, 2.5, "#0f766e", 13) + tree(-16, 15, .8) + shrub(12, -12);
  }
  const fl = lv >= 3 ? 6 : 5, h = 2.5 + fl * 3.6;
  s += box(-18, -15, 10, 5, 2.5, h, "#e5e7eb", { top: "#f1f3f5", right: "#b8bec7" });
  s += ribbon(faceL(-18, 5, 2.5), 28, h - 2.5, fl, "#3d6b7a", "#e8eaed", { live: 1, seed: 1 }) + ribbon(faceR(10, 5, 2.5), 20, h - 2.5, fl, "#2f5662", "#c6ccd4", { seed: 4 });
  // Eingang mit Vordach
  s += box(-9, 5, -1, 8.5, 2.5, 6.2, "#a5d8e6", { top: "#d6f0f7", right: "#7fbfd1" }) + box(-10, 5, 0, 10, 6.2, 6.8, "#f8fafc", { right: "#cbd5e1" });
  if (lv >= 3) {
    s += box(-18, -19, -6, -9, h, h + 16, "#3d6b7a", { top: "#8fb3bf", right: "#2f5662" });
    s += curtain(faceL(-18, -9, h), 12, 16, 4, 4, "#3d6b7a", { live: 1, seed: 6 }) + curtain(faceR(-6, -9, h), 10, 16, 3, 4, "#2f5662");
    s += `<g transform="${faceT(-18, -19, h + 16)}"><circle cx="6" cy="5" r="3.6" fill="#3b4350" stroke="#f8fafc" stroke-width=".4"/><path d="M4.8 3.6V6.4M7.2 3.6V6.4M4.8 5H7.2" stroke="#f8fafc" stroke-width=".6"/></g>` + blink(-18, -9, h + 16, "#ff4d4d", 2) + blink(-6, -19, h + 16, "#ff4d4d", 2.6);
  }
  s += box(-14, -9, 4, -7, h, h + 7, "#f8fafc", { top: "#ffffff", right: "#cbd5e1" }) + logo(faceL(-14, -7, h + .6), 18);
  s += box(2, -13, 7, -9, h, h + 2.6, "#9aa3ad", { top: "#c2c9d1" });
  // Fahnen am Eingang
  s += flag(4, 15, 2.5, "#0f766e", 13) + flag(8, 15, 2.5, "#f8fafc", 13) + flag(12, 15, 2.5, "#0f766e", 13);
  s += tree(-16, 16, .9) + tree(16, -14, .8) + shrub(14, 3) + shrub(-14, 16, .7);
  // Firmenwagen
  s += car(-15, 10.5, true, "#111827");
  return s;
};

// Fondshaus: Art-déco-Hochhaus aus hellem Stein mit Stufen und Krone
B.hq = lv => {
  let s = plinth("#d6d8dc") + ground(-20, -20, 20, 20, "#d3d0c8") + ground(12, -20, 20, 20, C.lawn);
  const deco = (tf, w, h, cols, seed) => { let o = `<g transform="${tf}">`; const gx = w / cols, lights = []; for (let i = 0; i < cols; i++) { o += `<rect x="${r2(i * gx + gx * .3)}" y="1" width="${r2(gx * .4)}" height="${r2(h - 2)}" fill="#3e4e60"/>`; for (let z = 1 + 2.6; z < h - 1; z += 2.6) o += `<rect x="${r2(i * gx + gx * .3)}" y="${r2(z - .3)}" width="${r2(gx * .4)}" height=".6" fill="#cfc4ac"/>`; if ((i * 3 + seed) % 4 === 0) lights.push([r2(i * gx + gx * .3), r2(1 + ((i * 5 + seed) % 4) * 2.6), r2(gx * .4), 2]) } if (lights.length) anim({ k: "lights", m: M(tf), r: lights, c: "#ffe0a0", ph: seed }); return o + "</g>" };
  const tier = (u0, v0, u1, v1, z0, z1, cols, seed) => box(u0, v0, u1, v1, z0, z1, "#e7dcc4", { top: "#f3ecdc", right: "#c2b392" }) + deco(faceL(u0, v1, z0), u1 - u0, z1 - z0, cols, seed) + deco(faceR(u1, v1, z0), v1 - v0, z1 - z0, Math.max(2, cols - 1), seed + 2) + band(u0, v0, u1, v1, z1 - .6, "#cdbf9f");
  const emblem = (z) => { const [x, y] = S(-5, -5, z); return `<path d="M${r2(x)} ${r2(y)}v-3" stroke="#6b5b3a" stroke-width=".8"/><g transform="translate(${r2(x)} ${r2(y - 6.6)})"><circle r="3.8" fill="#f8f5ec" stroke="#b08d3a" stroke-width=".7"/><path d="M0 0V-3.1A3.1 3.1 0 1 1 -3.1 0Z" fill="#2f5f9e"/><path d="M0 0H-3.1A3.1 3.1 0 0 1 0 -3.1Z" fill="#d4ae4d"/></g>` };
  if (lv === 1) {
    s += tier(-11, -11, 7, 7, 2.5, 18, 5, 1) + cornice(-11, -11, 7, 7, 18, "#efe6d0", .6, 1);
    s += `<g transform="${faceL(-11, 7, 2.5)}"><rect x="7" y="0" width="4" height="4.6" fill="#3a2e1f"/><path d="M7 4.6h4l-2 1.6z" fill="#d4ae4d"/></g>`;
    return s + emblem(19.3) + tree(15, 14, .8) + shrub(16, -6);
  }
  const t1 = lv >= 3 ? 24 : 21, t2 = lv >= 3 ? 42 : 34, t3 = lv >= 3 ? 54 : 42;
  s += tier(-16, -16, 8, 8, 2.5, t1, 8, 1) + tier(-13, -13, 5, 5, t1, t2, 6, 2) + tier(-10, -10, 2, 2, t2, t3, 4, 3);
  s += `<g transform="${faceL(-16, 8, 2.5)}"><rect x="9" y="0" width="6" height="6" fill="#2a2219"/><path d="M9 6h6l-3 3z" fill="#d4ae4d"/></g>`;
  // Krone
  s += box(-8, -8, 0, 0, t3, t3 + 3, "#e7dcc4", { top: "#f3ecdc", right: "#c2b392" }) + box(-6, -6, -2, -2, t3 + 3, t3 + 5, "#d4ae4d", { top: "#f0d27a", right: "#a8862f" });
  if (lv >= 3) s += antenna(-4, -4, t3 + 5, 12, .5);
  else s += emblem(t3 + 5);
  s += tree(16, 15, .9) + tree(16, -4, .8) + conifer(16, -15, .8) + lampPost(10, 16) + bench(-12, 15);
  return s;
};

// Welthafen: Containerterminal mit Containerbrücke, Lagerhalle und Frachter
B.port = lv => {
  let s = `<path d="M${pt(S(-20, 2, 0))}L${pt(S(20, 2, 0))}L${pt(S(20, 22, 0))}L${pt(S(-20, 22, 0))}Z" fill="#2a8fc4"/><path d="M${pt(S(-20, 2, 0))}L${pt(S(20, 2, 0))}" stroke="#e0f4ff" stroke-width=".8" opacity=".7"/>`;
  s += box(-20, -20, 20, 2, 0, 3.5, "#8f969e", { top: "#b8bec5", right: "#646b73" });
  s += `<g transform="${faceT(-20, -20, 3.5)}"><path d="M0 20.5H40" stroke="#f2c14e" stroke-width=".7" stroke-dasharray="2 2"/><path d="M0 8H40" stroke="#e5e7eb" stroke-width=".4" opacity=".7"/></g>`;
  for (const u of [-16, -6, 4, 14]) { const [x, y] = S(u, 2, 3.5); s += `<rect x="${r2(x - .7)}" y="${r2(y - 2)}" width="1.4" height="2" fill="#1f2937"/>` }
  // Lagerhalle mit Sheddach
  s += box(-19, -19, -9, -11, 3.5, 11, "#a3a9b0", { top: "#c9ced4", right: "#7b828a" }) + `<g transform="${faceL(-19, -11, 3.5)}"><rect x="1.5" y="0" width="3" height="4.6" fill="#4b5563"/><rect x="5.5" y="0" width="3" height="4.6" fill="#4b5563"/>${[0, 1, 2, 3].map(i => `<rect x="${1 + i * 2.2}" y="5.6" width="1.6" height=".8" fill="#dbe3ea"/>`).join("")}</g>`;
  const cc = ["#2b6cb0", "#a63d2f", "#6b7280", "#2f7d57", "#c27c2c", "#d9dde2", "#1f4e79"];
  // Frachter am Kai
  if (lv >= 1) {
    s += box(-17, 6, 12, 14, -1.5, 3, "#26313f", { top: "#3b4757", right: "#161d27" }) + box(-17, 6, 12, 14, -1.5, .2, "#9b2c2c", { noTop: true, right: "#6f1f1f" });
    s += `<path d="M${pt(S(12, 6, 3))}L${pt(S(17, 10, 2.4))}L${pt(S(12, 14, 3))}Z" fill="#161d27"/>`;
    s += box(-16, 7, -11, 13, 3, 11, "#f1f3f5", { right: "#c9ced4" }) + `<g transform="${faceL(-16, 13, 7)}"><rect x=".6" y="1" width="3.8" height="1.2" fill="#2f4a63"/></g>` + box(-14.6, 8.4, -12.6, 10.4, 11, 14, "#a63d2f", { top: "#1f2937" });
    const [fx, fy] = S(-13.6, 9.4, 14); s += anim({ k: "smoke", x: r2(fx), y: r2(fy) });
    const rows = lv === 1 ? 3 : 5;
    for (let i = 0; i < rows; i++) for (let j = 0; j < (lv >= 3 ? 3 : lv); j++) s += box(-9.6 + i * 4, 7, -6 + i * 4, 13, 3 + j * 2.8, 5.8 + j * 2.8, cc[(i * 2 + j) % 7]);
  }
  const stack = (u, v, n, k) => { let o = ""; for (let j = 0; j < n; j++) o += box(u, v, u + 7, v + 3.6, 3.5 + j * 2.8, 6.3 + j * 2.8, cc[(k + j) % 7]); return o };
  s += stack(-6, -18, lv, 0) + stack(-6, -13.5, Math.max(1, lv - 1), 2) + stack(2, -18, lv, 4) + (lv >= 2 ? stack(2, -13.5, lv - 1, 5) : "");
  // Containerbrücke (rot-weiß), Laufkatze bewegt sich in der App
  const crane = (u0, col, ph) => {
    const top = lv === 1 ? 22 : 27, leg = (u, v) => box(u - .55, v - .55, u + .55, v + .55, 3.5, top, col, { top: shade(col, .25) });
    let o = leg(u0, -12) + leg(u0, -3);
    o += `<path d="M${pt(S(u0, -12, 6))}L${pt(S(u0, -3, top - 3))}M${pt(S(u0, -3, 6))}L${pt(S(u0, -12, top - 3))}" stroke="${col}" stroke-width=".55"/>`;
    o += leg(u0 + 6, -12) + leg(u0 + 6, -3);
    o += box(u0 - .8, -13, u0 + 6.8, -2, top, top + 2, "#f1f3f5", { top: "#ffffff", right: "#c9ced4" });
    o += box(u0 + 2, -9, u0 + 4, 17, top + 2, top + 3.2, col, { top: shade(col, .3) }) + box(u0 + 1.4, -11, u0 + 4.6, -7, top + 3.2, top + 5.4, "#f1f3f5", { right: "#c9ced4" });
    const a = S(u0 + 3, -6, top + 2), b = S(u0 + 3, 13, top + 2);
    anim({ k: "crane", x: r2(a[0]), y: r2(a[1]), x2: r2(b[0]), y2: r2(b[1]), d: top - 4, ph, c: cc[(ph * 3) % 7] });
    return o;
  };
  s += crane(10, "#c0392b", 0);
  if (lv >= 3) s += crane(-2, "#2b5ea7", 5);
  if (lv >= 2) s += flag(-18, -18, 11, "#1e3a8a", 10) + lampPost(18, -18);
  return s;
};

// Börse: klassizistischer Tempel mit sechs Säulen, Giebelrelief, Fahnenbanner und Kurstafel
B.bourse = lv => {
  let s = plinth("#d9d6cf") + ground(-20, -20, 20, 20, "#dcd8cf");
  if (lv === 1) {
    s += stoneBox(-12, -9, 10, 6, 2.5, 13, "marble") + colsFront(-10, 8, 7.6, 2.5, 11.5, 4) + box(-12.5, -9.5, 10.5, 9.2, 11.5, 13.5, C.marbleT, { right: C.marbleR }) + pedimentR(-12.5, -9.5, 10.5, 9.2, 13.5, 4, C.marble, "#8b97a3");
    s += `<g transform="${faceR(10, 6, 3.5)}"><rect x="1.5" y="0" width="11" height="7" fill="#0b1f14" stroke="#c9a24a" stroke-width=".45"/></g>` + anim({ k: "chart", m: M(faceR(10, 6, 3.5)), x: 2.2, y: .7, w: 9.6, h: 5.6, ph: 1 });
    return s + tree(15, 14, .8) + lampPost(-15, 13);
  }
  const top = lv >= 3 ? 27 : 25;
  s += box(-18, -17, 17, 11, 2.5, 6, C.granite, { top: C.graniteT, right: C.graniteR });
  s += stairs(-15, 14, 11, 2.5, 4, "#e4e1da");
  s += stoneBox(-17, -16, 16, 8, 6, top, "marble");
  s += sw(faceR(16, 8, 6), 24, top - 9, 5, 2, { live: 1, seed: 2 });
  // Großes Banner zwischen den Säulen
  s += `<g transform="${faceL(-17, 8, 7)}"><rect x="12" y="1" width="9" height="${top - 10}" fill="#1f4e79"/><rect x="12" y="${top - 13}" width="9" height="4" fill="#f1f3f5"/>${[0, 1, 2, 3].map(i => `<rect x="12" y="${1 + i * 3.4}" width="9" height="1.4" fill="#b03a2e"/>`).join("")}</g>`;
  s += `<g transform="${faceL(-17, 8, 7)}"><rect x="3" y="0" width="4" height="7" fill="#2d241a"/><rect x="26" y="0" width="4" height="7" fill="#2d241a"/></g>`;
  s += colsFront(-15, 14, 10, 6, top - 3.4, 6);
  s += box(-17.5, -16.5, 16.5, 12, top - 3.4, top, C.marbleT, { right: C.marbleR }) + band(-17.5, -16.5, 16.5, 12, top - 1.6, "#d8d3c8");
  s += pedimentR(-17.5, -16.5, 16.5, 12, top, lv >= 3 ? 9 : 8, C.marble, "#7f8b96");
  // Relief im Giebel
  { const [x, y] = S(-.5, 12, top); s += `<g transform="translate(${r2(x)} ${r2(y)})" fill="#c9c3b5">${[-9, -6, -3, 0, 3, 6, 9].map((d, i) => `<rect x="${d - .6 + d * .5}" y="${r2(-1.6 - (i === 3 ? 3.4 : 2.6 - Math.abs(d) * .2) + d * .25)}" width="1.2" height="${i === 3 ? 3.6 : 2.4}" rx=".5"/>`).join("")}</g>` }
  // Kurstafel an der Seite (Linie läuft in der App)
  s += `<g transform="${faceR(16.05, 8, top - 8.5)}"><rect x="2" y="0" width="20" height="5" fill="#0b1f14" stroke="#c9a24a" stroke-width=".45"/></g>` + anim({ k: "ticker", m: M(faceR(16.05, 8, top - 8)), w: 20, h: 4, x: 2, ph: 4 });
  // Glocke über dem Giebel
  { const [x, y] = S(-.5, -2, top + (lv >= 3 ? 9 : 8)); s += `<g transform="translate(${r2(x)} ${r2(y)}) scale(${lv >= 3 ? 1.1 : .95})"><path d="M-3.4 0V-6M3.4 0V-6M-4-6H4" stroke="#6b5426" stroke-width=".8"/><path d="M-2.6-1.2C-2.6-4.4-1.4-5.4 0-5.4S2.6-4.4 2.6-1.2L3.3 0H-3.3Z" fill="url(#bullg)" stroke="#6b5426" stroke-width=".4"/></g>`; anim({ k: "bell", x: r2(x), y: r2(y - 5.4), s: lv >= 3 ? 1.1 : .95 }) }
  s += flag(-16, -15, top, "#1f4e79", 9) + flag(15, -15, top, "#1f4e79", 9);
  if (lv >= 3) s += flag(-16, 7, top, "#b03a2e", 9) + lampPost(-18, 16) + lampPost(17, 16) + tree(18, -17, .8);
  return s;
};

// Parlament: Sandsteinbau mit Ecktürmen, Säulenportal und (Stufe 3) gläserner Kuppel
B.parl = lv => {
  let s = plinth("#d6d3c9") + ground(-20, -20, 20, 20, C.lawn) + ground(-6, 12, 6, 20, C.pave);
  if (lv === 1) {
    s += stoneBox(-12, -8, 10, 8, 2.5, 12) + sw(faceL(-12, 8, 2.5), 22, 9.5, 5, 1, { arch: 1, skip: i => i === 2, live: 1 }) + sw(faceR(10, 8, 2.5), 16, 9.5, 3, 1, { arch: 1 });
    s += `<g transform="${faceL(-12, 8, 2.5)}"><rect x="9.6" y="0" width="2.8" height="5.4" fill="#4a3826"/></g>` + hip(-12.4, -8.4, 10.4, 8.4, 12, 3.5, 3, "#8c5a44");
    s += stoneBox(-4, -3, 1, 2, 15, 24) + clock(faceL(-4, 2, 18), 2.5, 2.8, 1.8) + hip(-4.4, -3.4, 1.4, 2.4, 24, 3.5, 2.9, C.copper);
    return s + flag(-11, 6, 12, "#111827", 9) + tree(15, 14, .8) + shrub(-15, 13);
  }
  s += stoneBox(-17, -14, 15, 10, 2.5, 6, "stoneR") + stoneBox(-16, -13, 14, 9, 6, 19);
  s += sw(faceL(-16, 9, 6), 30, 13, 8, 2, { arch: 1, live: 1, seed: 1, skip: (i, j) => i >= 3 && i <= 4 }) + sw(faceR(14, 9, 6), 22, 13, 6, 2, { arch: 1 });
  s += `<g transform="${faceL(-17, 10, 2.5)}">${[0, 1, 2, 3].map(i => `<rect y="${r2(.6 + i * .9)}" width="32" height=".18" fill="#a8997a"/>`).join("")}</g>`;
  s += cornice(-16, -13, 14, 9, 19, C.stoneT, .5, 1.1);
  // Ecktürme
  const tw = (u, v) => stoneBox(u - 3, v - 3, u + 3, v + 3, 2.5, 24) + sw(faceL(u - 3, v + 3, 6), 6, 15, 1, 2, { arch: 1 }) + cornice(u - 3, v - 3, u + 3, v + 3, 24, C.stoneT, .4, .9) + hip(u - 3.2, v - 3.2, u + 3.2, v + 3.2, 24.9, 2.4, 2.6, "#7f8b8a");
  s += tw(-15, -12) + tw(13, -12);
  // Kuppel
  if (lv >= 3) { s += box(-6, -7, 4, 3, 20.1, 23, C.stone, { top: C.stoneT, right: C.stoneR }) + dome(-1, -2, 23, 8.5, "url(#glassdome)", { base: "#c9bd9e", ribs: 1, edge: "#5b6b78", tall: .9 }) + flag(-1, -2, 32.5, "#111827", 5) }
  else s += box(-5, -6, 3, 2, 20.1, 25, C.stone, { top: C.stoneT, right: C.stoneR }) + hip(-5.4, -6.4, 3.4, 2.4, 25, 3, 3, "#7f8b8a");
  s += tw(-15, 7) + tw(13, 7);
  // Säulenportal
  s += stairs(-7, 5, 9, 2.5, 3, "#e8e0cc") + colsFront(-6, 4, 11.5, 4.7, 16, 6, "#f3ecdc") + box(-7.5, 8.5, 5.5, 13, 16, 18, C.stoneT, { right: C.stoneR }) + pedimentR(-7.5, 8.5, 5.5, 13, 18, 5, C.stone, "#7f8b8a");
  s += `<g transform="${faceL(-16, 9, 6)}"><rect x="11.6" y="0" width="2.4" height="6" fill="#3f3122"/><rect x="15" y="0" width="2.4" height="6" fill="#3f3122"/></g>`;
  s += flag(-15, 7, 27.3, "#111827", 8) + flag(13, 7, 27.3, "#1f4e79", 8);
  if (lv >= 3) s += flag(-15, -12, 27.3, "#b8892f", 8) + flag(13, -12, 27.3, "#b03a2e", 8) + lampPost(-9, 17) + lampPost(7, 17);
  s += shrub(-14, 14) + shrub(12, 14) + tree(-18, 17, .8) + tree(17, -17, .8);
  return s;
};

// Tresorbank: Granitbau mit Bossenwerk, vergitterten Fenstern und runder Tresortür
B.vault = lv => {
  let s = plinth("#cfccc6") + ground(-20, -20, 20, 20, "#d2cec6");
  const door = (tf, cx, cy, r) => { anim({ k: "wheel", m: M(tf), x: cx, y: cy, r: r * .62 }); return `<g transform="${tf}"><circle cx="${cx}" cy="${cy}" r="${r + 1}" fill="#3e3a34"/><circle cx="${cx}" cy="${cy}" r="${r}" fill="url(#vaultg)" stroke="#c9a24a" stroke-width=".8"/><circle cx="${cx}" cy="${cy}" r="${r2(r * .72)}" fill="none" stroke="#7b818a" stroke-width=".35"/>${[0, 45, 90, 135, 180, 225, 270, 315].map(a => `<circle cx="${r2(cx + Math.cos(a * Math.PI / 180) * (r - .9))}" cy="${r2(cy + Math.sin(a * Math.PI / 180) * (r - .9))}" r=".35" fill="#5d636b"/>`).join("")}</g>` };
  const rust = (tf, w, h) => `<g transform="${tf}">${Array.from({ length: Math.floor(h / 2) }, (_, i) => `<rect y="${r2(i * 2 + 1.9)}" width="${w}" height=".22" fill="#5f5b54" opacity=".55"/>`).join("")}</g>`;
  const bars = (tf, w, h, n) => { let o = `<g transform="${tf}">`; const gx = (w - 2) / n; for (let i = 0; i < n; i++) { const x = 1 + i * gx + gx * .25; o += `<rect x="${r2(x)}" y="${r2(h * .35)}" width="${r2(gx * .5)}" height="${r2(h * .4)}" fill="#2f3640"/>${[1, 2, 3].map(k => `<rect x="${r2(x + gx * .5 * k / 4 - .1)}" y="${r2(h * .35)}" width=".2" height="${r2(h * .4)}" fill="#9aa1ab"/>`).join("")}` } return o + "</g>" };
  if (lv === 1) {
    s += box(-11, -9, 8, 7, 2.5, 13, C.granite, { top: C.graniteT, right: C.graniteR }) + rust(faceL(-11, 7, 2.5), 19, 10.5) + rust(faceR(8, 7, 2.5), 16, 10.5) + bars(faceR(8, 7, 2.5), 16, 10.5, 3);
    s += door(faceL(-11, 7, 2.5), 9.5, 5.2, 3.6) + cornice(-11, -9, 8, 7, 13, "#b5b0a7", .6, 1.1);
    return s + tree(14, 14, .8) + bollard(-6, 11) + bollard(4, 11);
  }
  const h = lv >= 3 ? 25 : 22;
  s += box(-17, -15, 14, 12, 2.5, h, C.granite, { top: C.graniteT, right: C.graniteR });
  s += rust(faceL(-17, 12, 2.5), 31, h - 2.5) + rust(faceR(14, 12, 2.5), 27, h - 2.5);
  s += bars(faceR(14, 12, 2.5), 27, 10, 5) + sw(faceR(14, 12, 12), 27, h - 13, 5, 1, { glass: "#2f3a46", frame: "#c8c3b8", live: 1, seed: 3 });
  s += sw(faceL(-17, 12, 12), 31, h - 13, 6, 1, { glass: "#2f3a46", frame: "#c8c3b8", skip: i => i === 2 || i === 3 });
  s += `<g transform="${faceL(-17, 12, 2.5)}"><rect x="8" y="0" width="15" height="${h - 5.5}" fill="#6d685f"/></g>`;
  s += door(faceL(-17, 12, 2.5), 15.5, (h - 5) / 2 + .4, 6);
  s += cornice(-17, -15, 14, 12, h, "#b5b0a7", .9, 1.6) + `<g transform="${faceLt(-17, 12.9, h + 1.4)}"><rect x="9" y="-.1" width="13" height="3.2" fill="#2f3640"/><text x="15.5" y="2.4" font-size="2.6" font-family="Georgia, serif" font-weight="700" text-anchor="middle" fill="#e2c275" letter-spacing=".5">BANK</text></g>`;
  s += stairs(-11, 2, 12, 2.5, 2, "#b9b4ab");
  if (lv >= 3) {
    s += box(-12, -10, 9, 7, h + 1.6, h + 7, C.granite, { top: C.graniteT, right: C.graniteR }) + sw(faceL(-12, 7, h + 1.6), 21, 5.4, 5, 1, { glass: "#2f3a46", frame: "#c8c3b8", live: 1, seed: 1 }) + clock(faceR(9, 7, h + 1.6), 8.5, 2.8, 2) + cornice(-12, -10, 9, 7, h + 7, "#b5b0a7", .4, .8);
    s += flag(-11, -9, h + 7.8, "#b8892f", 9);
    // Geldtransporter
    s += box(4, 15, 14, 19, 2.5, 7.4, "#5b636e", { top: "#8a929c", right: "#3b424b" }) + box(14, 15.4, 17, 18.6, 2.5, 6, "#5b636e", { top: "#8a929c", right: "#3b424b" }) + `<g transform="${faceR(17, 18.6, 3.6)}"><rect x=".4" y=".2" width="2.4" height="1.8" fill="#bcd6ea"/></g>`;
  }
  s += lampPost(-15, 16) + bollard(-6, 16) + bollard(-1, 16) + tree(17, -15, .8);
  return s;
};

// Zentralbank: lange Marmor-Kolonnade, Kupfer-Walmdach, (Stufe 3) Rotunde mit Kuppel, Euro-Medaillon
B.cb = lv => {
  let s = plinth("#d9d6cf") + ground(-20, -20, 20, 20, C.lawn) + ground(-20, 13, 20, 20, C.pave);
  const coin = (u, v, z, k = 1) => { const [x, y] = S(u, v, z); return `<g transform="translate(${r2(x)} ${r2(y)}) scale(${k})"><ellipse rx="3.3" ry="3.1" fill="#d4ae4d" stroke="#8a6a1f" stroke-width=".45"/><path d="M1.4-1.6A2 2 0 1 0 1.4 1.6M-2.2-.45H.9M-2.2.55H.9" stroke="#6b4f12" stroke-width=".5" fill="none"/></g>` };
  if (lv === 1) {
    s += stairs(-9, 7, 6, 2.5, 2) + stoneBox(-11, -9, 9, 6, 2.5, 13, "marble") + colsFront(-8, 6, 7.6, 4, 11.5, 4) + box(-11.5, -9.5, 9.5, 9, 11.5, 13.5, C.marbleT, { right: C.marbleR });
    s += hip(-11.5, -9.5, 9.5, 9, 13.5, 4, 3.4, C.copper) + coin(-1, 9.1, 12.6, .55);
    return s + flag(-10, -8, 17, "#1f4e79", 9) + tree(15, 14, .8) + shrub(-15, 15, .8);
  }
  s += stairs(-16, 15, 9, 2.5, 4);
  s += stoneBox(-18, -16, 17, 9, 2.5, 18, "marble");
  s += sw(faceR(17, 9, 4), 25, 12, 5, 1, { arch: 1, live: 1, seed: 4 });
  s += colsFront(-16.5, 15.5, 11, 5.5, 16.5, 8);
  s += box(-18.5, -16.5, 17.5, 12.5, 16.5, 19.5, C.marbleT, { right: C.marbleR }) + band(-18.5, -16.5, 17.5, 12.5, 18.4, "#d3cdc0");
  s += coin(-.5, 12.6, 18.1, .75);
  s += hip(-18.5, -16.5, 17.5, 12.5, 19.5, 5, 4.5, C.copper);
  if (lv >= 3) { s += box(-6, -8, 4, 2, 24.5, 28, C.marble, { top: C.marbleT, right: C.marbleR }) + colsFront(-5, 3, 2.6, 24.5, 28, 4) + dome(-1, -3, 28, 7, "url(#copg)", { base: C.marbleR, lantern: "#d4ae4d", tall: 1.05 }) }
  s += flag(-1, -3, lv >= 3 ? 39.5 : 24.5, "#1f4e79", 9);
  if (lv >= 2) s += flag(-17, -15, 2.5, "#1f4e79", 15) + flag(16, -15, 2.5, "#f2c14e", 15);
  s += lampPost(-18, 15) + lampPost(17, 15) + shrub(-12, -18) + tree(18, -18, .8);
  return s;
};

// Bankturm: Hochhaus aus Spiegelglas mit Krone und Antenne, (Stufe 3) Zwillingstürme
B.tower = lv => {
  let s = plinth("#cfd3d8") + ground(-20, -20, 20, 20, "#c9cdd3") + ground(10, 10, 20, 20, C.lawn);
  const tower = (u0, v0, u1, v1, z0, z1, seed) => {
    let o = box(u0, v0, u1, v1, z0, z1, "#4a7393", { top: "#8fb0c8", right: "#33566f" });
    const fl = Math.round((z1 - z0) / 3.2);
    o += curtain(faceL(u0, v1, z0), u1 - u0, z1 - z0, Math.round((u1 - u0) / 2.6), fl, "#4a7393", { live: 1, seed }) + curtain(faceR(u1, v1, z0), v1 - v0, z1 - z0, Math.round((v1 - v0) / 2.6), fl, "#33566f", { seed: seed + 3 });
    for (const [a, b] of [[u0, v1], [u1, v1]]) { const p = S(a, b, z0), q = S(a, b, z1); o += `<path d="M${pt(p)}L${pt(q)}" stroke="#c7d3de" stroke-width=".5"/>` }
    return o + box(u0 + .8, v0 + .8, u1 - .8, v1 - .8, z1, z1 + 3, "#33566f", { top: "#6b8eaa", right: "#26435a" });
  };
  if (lv === 1) {
    s += box(-10, -10, 6, 6, 2.5, 6, C.granite, { top: C.graniteT, right: C.graniteR }) + tower(-8, -8, 4, 4, 6, 32, 1);
    return s + tree(15, 15, .8) + shrub(13, -10) + lampPost(-14, 12);
  }
  s += box(-16, -16, 12, 12, 2.5, 8, C.granite, { top: C.graniteT, right: C.graniteR });
  s += `<g transform="${faceL(-16, 12, 2.5)}">${[0, 1, 2, 3, 4, 5].map(i => `<rect x="${2 + i * 4.4}" y=".2" width="3.2" height="4.6" fill="#2d4356"/>`).join("")}</g><g transform="${faceR(12, 12, 2.5)}">${[0, 1, 2, 3, 4, 5].map(i => `<rect x="${2 + i * 4.4}" y=".2" width="3.2" height="4.6" fill="#24374a"/>`).join("")}</g>`;
  if (lv >= 3) {
    s += tower(-15, -4, -5, 7, 8, 62, 2) + antenna(-10, 1.5, 65, 7, 0);
    s += tower(-4, -15, 7, -5, 8, 56, 5) + antenna(1.5, -10, 59, 6, 1.2);
  } else {
    s += tower(-10, -10, 6, 6, 8, 58, 2) + box(-7, -7, 3, 3, 61, 64, "#26435a", { top: "#6b8eaa" }) + antenna(-2, -2, 64, 8, 0);
    s += `<g transform="${faceL(-10, 6, 52)}"><rect x="5" y="1" width="6" height="3.4" rx=".5" fill="#f8fafc"/><path d="M6.4 1.8h3.2v1.8h-3.2z" fill="#1f4e79"/></g>`;
  }
  s += tree(16, 16, .95) + tree(13, 17, .7) + lampPost(-14, 15) + bench(-10, 15);
  return s;
};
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
const DEFS = `<defs><linearGradient id="bullg" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#fff3b0"/><stop offset=".45" stop-color="#f2c14e"/><stop offset="1" stop-color="#a86b09"/></linearGradient><radialGradient id="vaultg" cx=".35" cy=".3" r=".9"><stop offset="0" stop-color="#e5e7eb"/><stop offset=".6" stop-color="#9ca3af"/><stop offset="1" stop-color="#4b5563"/></radialGradient><linearGradient id="domeg" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#6fc7a8"/><stop offset=".5" stop-color="#4fa88a"/><stop offset="1" stop-color="#2f6f5e"/></linearGradient><linearGradient id="bronzeg" x1="0" y1="0" x2=".6" y2="1"><stop offset="0" stop-color="#d9b77a"/><stop offset=".45" stop-color="#9a7240"/><stop offset="1" stop-color="#4e3519"/></linearGradient><linearGradient id="copg" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#8fd0bd"/><stop offset=".5" stop-color="#5e9e8d"/><stop offset="1" stop-color="#365f55"/></linearGradient><linearGradient id="glassdome" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#e6f4fb"/><stop offset=".55" stop-color="#a9cde0"/><stop offset="1" stop-color="#6d93ab"/></linearGradient></defs>`;
// Öffentlich: Sprite eines Gebäudes. state: "locked" | 0..3
function building(id, state) {
  ANIM = [];
  const dm = /^(houses|school|pond|mall|parking|sports)(\d*)$/.exec(id);
  if (dm) return DEFS + (["pond", "sports", "parking"].includes(dm[1]) ? "" : shadow()) + DECOR[dm[1]](+dm[2] || 0);
  if (state === "locked") return DEFS + shadow() + lockedPlot();
  if (!state) return DEFS + shadow() + site();
  if (state === 1 && SMALL[id]) return DEFS + shadow() + SMALL[id]();
  return DEFS + shadow() + B[id](state);
}
if (typeof module !== "undefined") module.exports = { building, S, anims: (id, st) => { building(id, st); return ANIM } };
