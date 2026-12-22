// Ladebildschirm-Bild (web/splash/insel.webp): ganze Insel im aktuellen Look, alle Wahrzeichen auf Stufe 3,
// Meer durchsichtig, damit die Insel auf dem Verlauf des Ladebildschirms schwimmt.
// Aufruf: node splash.js  (braucht Playwright und Python mit Pillow)
const fs = require("fs"), { execFileSync } = require("child_process");
const { building, anims } = require("./buildings.js"); const I = require("./island.js");
// Bauplätze wie in lib/logic/estate.dart
const B = [["acad", 2, 0], ["trade", 1, 2], ["bull", 1, 3], ["tower", 0, 0], ["corp", 2, 2], ["hq", 0, 1], ["port", 2, 3], ["bourse", 2, 1], ["parl", 4, 0], ["vault", 1, 1], ["cb", 4, 1]];
const SC = 40 / 48, tile = (x, y) => [170 + (x - y) * 40, 88 + (x + y) * 20];
// Standbild der bewegten Teile (in der App live gezeichnet)
function still(a) {
  const g = s => a.m ? `<g transform="matrix(${a.m.join(" ")})">${s}</g>` : s;
  switch (a.k) {
    case "flag": return `<path d="M${a.x} ${a.y + .3}q${a.w / 2} -.8 ${a.w} 0v${a.h}q${-a.w / 2} -.8 ${-a.w} 0z" fill="${a.c}" stroke="#0004" stroke-width=".25"/>`;
    case "clock": return g(`<path d="M${a.x} ${a.y}v${a.r * .8}M${a.x} ${a.y}l${a.r * .4} ${-a.r * .2}" stroke="#1f2937" stroke-width=".35"/>`);
    case "chart": { let d = ""; for (let i = 0; i <= 10; i++) d += (i ? "L" : "M") + (a.x + a.w * i / 10).toFixed(2) + " " + (a.y + a.h * (.25 + .5 * i / 10 + .12 * Math.sin(i * 1.7 + a.ph))).toFixed(2); return g(`<path d="${d}" stroke="#34d399" stroke-width=".45" fill="none"/>`) }
    case "ticker": { let s = ""; for (let x = (a.x || 0) + 1; x < (a.x || 0) + a.w - 2; x += 4.2) { const up = Math.round(x) % 3; s += `<rect x="${x.toFixed(2)}" y="${(a.h / 2 - .3).toFixed(2)}" width="2.4" height=".6" fill="${up ? "#34d399" : "#f87171"}"/>` } return g(s) }
    case "lights": return g(a.r.map(q => `<rect x="${q[0]}" y="${q[1]}" width="${q[2]}" height="${q[3]}" fill="${a.c}" opacity=".8"/>`).join(""));
    case "crane": { const x = a.x + (a.x2 - a.x) * .55, y = a.y + (a.y2 - a.y) * .55; return `<rect x="${x - 1.5}" y="${y - 1.4}" width="3" height="1.6" fill="#374151"/><path d="M${x - .8} ${y}v6M${x + .8} ${y}v6" stroke="#1f2937" stroke-width=".3"/><rect x="${x - 3}" y="${y + 6}" width="6" height="2.6" fill="${a.c}"/>` }
    default: return "";
  }
}
const parts = [];
for (const [id, x, y] of B) parts.push([x + y, x, y, building(id, 3), anims(id, 3)]);
for (const [id, x, y] of I.DECO) parts.push([x + y, x, y, building(id, 2), id === "school" ? anims("school", 2) : []]);
for (const o of I.lifeObjects(21).filter(o => o.k !== "ship" || o.big)) parts.push([o.d ?? o.x + o.y + .001, null, null, I.lifeSvg(o), []]);
parts.sort((a, b) => a[0] - b[0]);
const body = parts.map(([d, x, y, s, an]) => { if (x === null) return s; const [ox, oy] = tile(x, y); return `<g transform="translate(${ox - 50 * SC} ${oy - 90 * SC}) scale(${SC})">${s}${an.map(still).join("")}</g>` }).join("");
const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${I.BASE[2] * 4}" height="1360" viewBox="${I.BASE[0]} -40 ${I.BASE[2]} 340">${I.islandBase({ clear: 1 })}${I.lighthouseIslet(342, 72)}${body}</svg>`;
fs.writeFileSync("/tmp/splash-insel.svg", svg);
const { chromium } = require("playwright");
(async () => {
  const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: I.BASE[2] * 4, height: 1360 } });
  await p.setContent(`<body style="margin:0;background:transparent">${svg}</body>`);
  await p.screenshot({ path: "/tmp/splash-insel.png", omitBackground: true }); await b.close();
  execFileSync("python3", ["-c", "from PIL import Image;im=Image.open('/tmp/splash-insel.png');im=im.crop(im.getbbox());im.thumbnail((1200,1200));from PIL import ImageChops;w,h=im.size;m=Image.new('L',(w,1),255);[m.putpixel((q,0),x*255//30) for x in range(30) for q in (x,w-1-x)];im.putalpha(ImageChops.multiply(im.getchannel('A'),m.resize((w,h))));im.save('" + __dirname + "/../../web/splash/insel.webp','WEBP',quality=84,method=5);print(im.size)"], { stdio: "inherit" });
})();
