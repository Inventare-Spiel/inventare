// Wellen und Glitzer für den Ladebildschirm (web/splash/meer.svg): nahtlose Kachel, durchsichtig.
// Aufruf: node sea.js
const fs = require("fs");
const W = 390, H = 420, f = n => n.toFixed(1);
let seed = 11; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
const placed = []; let s = "";
// Zufällige Stelle mit Abstand zu den anderen, ganz innerhalb der Kachel
function spot(w, gap) {
  for (let i = 0; i < 400; i++) {
    const x = 4 + rnd() * (W - w - 8), y = 8 + rnd() * (H - 16);
    if (placed.every(([a, b, c]) => x > a + c + gap || x + w + gap < a || Math.abs(y - b) > gap)) { placed.push([x, y, w]); return [x, y] }
  }
}
for (let i = 0; i < 30; i++) {
  const k = .7 + rnd() * .7, p = spot(28 * k, 16); if (!p) continue;
  s += `<path d="M${f(p[0])} ${f(p[1])}q${f(5 * k)} ${f(-3 * k)} ${f(10 * k)} 0t${f(10 * k)} 0t${f(8 * k)} ${f(-k)}" stroke="#fff" stroke-width="${f(1.5 * k)}" stroke-linecap="round" fill="none" opacity="${f(.25 + rnd() * .25)}"/>`;
}
for (let i = 0; i < 13; i++) {
  const r = 1.5 + rnd() * 2.5, p = spot(2 * r, 10); if (!p) continue;
  const x = p[0] + r, y = p[1], c = `Q${f(x)} ${f(y)} `;
  s += `<path d="M${f(x)} ${f(y - r * 1.6)}${c}${f(x + r)} ${f(y)}${c}${f(x)} ${f(y + r * 1.6)}${c}${f(x - r)} ${f(y)}${c}${f(x)} ${f(y - r * 1.6)}z" fill="#fff" opacity="${f(.4 + rnd() * .4)}"/>`;
}
fs.writeFileSync(__dirname + "/../../web/splash/meer.svg", `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}">${s}</svg>\n`);
