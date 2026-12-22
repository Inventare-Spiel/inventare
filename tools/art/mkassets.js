// Exportiert Gebäude, Stadt-Deko und Insel-Grundfläche als SVG-Assets für Flutter,
// dazu die Daten der bewegten Gebäudeteile (lib/widgets/building_anim_data.dart).
const fs=require("fs");const {building,anims}=require("./buildings.js");const I=require("./island.js");
const R="/home/user/inventare/",A=R+"assets/";
const svg=(vb,b)=>`<svg xmlns="http://www.w3.org/2000/svg" viewBox="${vb}">${b}</svg>`;
const IDS=["hq","trade","bull","vault","acad","tower","port","cb","bourse","corp","parl"];
for(const id of IDS)for(const st of [1,2,3])fs.writeFileSync(A+`buildings/${id}_${st}.svg`,svg("0 0 100 110",building(id,st)));
for(const id of ["houses0","houses1","houses2","houses3","houses4","houses5","school","pond","mall","parking","sports","park"])fs.writeFileSync(A+`buildings/${id}.svg`,svg("0 0 100 110",building(id,2)));
fs.writeFileSync(A+"buildings/site.svg",svg("0 0 100 110",building("x",0)));
fs.writeFileSync(A+"buildings/locked.svg",svg("0 0 100 110",building("x","locked")));
for(const side of ["tl","br"])fs.writeFileSync(A+`island/mainland_${side}.svg`,I.mainland(side));
const {worldPort}=require("./world_port.js");
fs.writeFileSync(A+"island/welthafen.svg",worldPort(true));fs.writeFileSync(A+"island/welthafen_zu.svg",worldPort(false));
fs.writeFileSync(A+"island/base.svg",svg(`0 0 ${I.VW} ${I.VH}`,I.islandBase({ noSeaRect: 1 })));
// Animationsdaten
const n=v=>{const s=(+v).toFixed(2).replace(/\.?0+$/,"");return s.includes(".")?s:s+".0"};
const col=c=>{let h=c.replace("#","");if(h.length===3)h=h.split("").map(x=>x+x).join("");return "0xFF"+h.toUpperCase()};
let d="// Erzeugt von tools/art/mkassets.js – nicht von Hand ändern.\n// Bewegte Teile der Gebäude in Sprite-Einheiten (Box 100 x 110), gezeichnet von building_anims.dart.\n\nimport 'building_anims.dart';\n\nconst buildingAnimData = <String, List<BAnim>>{\n";
const KEYS=[...IDS.flatMap(id=>[1,2,3].map(st=>[`${id}_${st}`,id,st])),...["school"].map(id=>[id,id,2])];
for(const [key,id,st] of KEYS){const L=anims(id,st);if(!L.length)continue;d+=`  '${key}': [\n`;
 for(const a of L){const f=[];for(const k of ["x","y","w","h","r","ph","x2","y2","d","s"])if(a[k]!==undefined&&!Array.isArray(a[k]))f.push(`${k}: ${n(a[k])}`);
  if(a.c)f.push(`c: ${col(a.c)}`);if(a.m)f.push(`m: [${a.m.map(n).join(", ")}]`);if(Array.isArray(a.r))f.push(`rects: [${a.r.map(q=>"["+q.map(n).join(", ")+"]").join(", ")}]`);
  d+=`    BAnim('${a.k}', ${f.join(", ")}),\n`}
 d+="  ],\n"}
fs.writeFileSync(R+"lib/widgets/building_anim_data.dart",d+"};\n");
console.log("ok");
