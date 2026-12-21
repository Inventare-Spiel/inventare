// Spiel-Rahmen im Stil ornamentierter Metallrahmen (eigene Zeichnung).
// viewBox -20 -20 140 150; das Porträt füllt das Quadrat 8..92.
const F=[
 {id:"plain",de:"Schlicht",en:"Plain",req:["frei","free"]},
 {id:"bronze",de:"Bronze-Rahmen",en:"Bronze frame",req:["ab Rang 2","from rank 2"]},
 {id:"silver",de:"Silber-Orden",en:"Silver order",req:["ab Rang 5","from rank 5"]},
 {id:"bull",de:"Bullenmarkt",en:"Bull market",req:["5 Siege in Folge","5 wins in a row"]},
 {id:"gold",de:"Gold-Ehrenrahmen",en:"Gold honour frame",req:["ab Rang 8","from rank 8"]},
 {id:"winter",de:"Winter 2026",en:"Winter 2026",req:["nur im Dezember 2026","December 2026 only"],lim:1},
 {id:"bell",de:"Börsenglocke",en:"Opening bell",req:["Börse auf der Insel","Exchange on your island"]},
 {id:"veteran",de:"Krisen-Veteran",en:"Crisis veteran",req:["Sieg, obwohl der Welt-ETF fällt","Win while the world ETF falls"]},
 {id:"diamond",de:"Saphir-Orden",en:"Sapphire order",req:["Liga Diamant","Diamond league"]},
 {id:"legend",de:"Legendär",en:"Legendary",req:["Liga Legendär","Legendary league"]},
 {id:"bear",de:"Bärenmarkt",en:"Bear market",req:["Tresorbank Stufe 3","Vault bank level 3"],sh:"shield"},
 {id:"neon",de:"Neon-Trader",en:"Neon trader",req:["Handelssaal Stufe 3","Trading hall level 3"],sh:"oct"},
 {id:"scholar",de:"Gelehrter",en:"Scholar",req:["Alle Lektionen abgeschlossen","All lessons completed"]},
 {id:"deco",de:"Art-déco-Börse",en:"Art deco exchange",req:["ab Rang 7","from rank 7"]},
 {id:"halving",de:"Halving",en:"Halving",req:["Bankturm gebaut","Bank tower built"],sh:"oct"},
 {id:"emerald",de:"Smaragd-Orden",en:"Emerald order",req:["Liga Platin","Platinum league"],sh:"hex"},
 {id:"ruby",de:"Rubin-Krone",en:"Ruby crown",req:["10 Siege in einer Saison","10 wins in one season"],sh:"hex"},
 {id:"obsidian",de:"Obsidian",en:"Obsidian",req:["ab Rang 10","from rank 10"],sh:"circle"},
 {id:"champion",de:"Champion",en:"Champion",req:["Platz 1 am Saisonende","1st place at season end"],sh:"circle"},
 {id:"contrarian",de:"Gegen den Strom",en:"Against the tide",req:["Im Plus, Gegner und Welt-ETF im Minus","Up while rival and world ETF are down"],sh:"shield"},
 {id:"apex",de:"Titan-Krone",en:"Titan crown",req:["5 Matches in Folge vor Gegner und Welt-ETF","5 matches in a row ahead of rival and world ETF"]},
 {id:"throne_epic",de:"Amethyst-Thron",en:"Amethyst throne",req:["Platz 1 in der Liga Episch","1st place in the Epic league"],sh:"circle"},
 {id:"throne_legend",de:"Sonnenthron",en:"Sun throne",req:["Platz 1 in der Liga Legendär","1st place in the Legendary league"],sh:"circle"},
 {id:"season_bronze",de:"Saison Bronze",en:"Bronze season",req:["Saison in Bronze abgeschlossen","Season finished in Bronze"]},
 {id:"season_silver",de:"Saison Silber",en:"Silver season",req:["Saison in Silber abgeschlossen","Season finished in Silver"]},
 {id:"season_gold",de:"Saison Gold",en:"Gold season",req:["Saison in Gold abgeschlossen","Season finished in Gold"]},
 {id:"season_platinum",de:"Saison Platin",en:"Platinum season",req:["Saison in Platin abgeschlossen","Season finished in Platinum"]},
 {id:"season_diamond",de:"Saison Diamant",en:"Diamond season",req:["Saison in Diamant abgeschlossen","Season finished in Diamond"]},
 {id:"season_epic",de:"Saison Episch",en:"Epic season",req:["Saison in Episch abgeschlossen","Season finished in Epic"]},
 {id:"season_legendary",de:"Saison Legendär",en:"Legendary season",req:["Saison in Legendär abgeschlossen","Season finished in Legendary"]},
];
const MAT={
 bronze:["#ffd9a8","#c27a3a","#7a4113","#4a2508"],
 silver:["#ffffff","#c7cdd6","#7b8494","#3b4250"],
 gold:["#fff6c2","#f2c14e","#a86b09","#5a3500"],
 ice:["#ffffff","#bfe6ff","#5aa9e6","#1e3a8a"],
 steel:["#e5e7eb","#9ca3af","#4b5563","#111827"],
 sapph:["#f1f5ff","#b9c8e8","#6676a0","#1e2a4a"],
 blood:["#fecaca","#b91c1c","#4c0707","#140202"],
 neon:["#94a3b8","#334155","#0f172a","#020617"],
 emer:["#d1fae5","#34d399","#047857","#022c22"],
 ruby:["#ffe4e6","#fb7185","#9f1239","#3f0614"],
 obsid:["#4b5563","#1f2937","#09090b","#000000"],
 copper:["#ffedd5","#fb923c","#9a3412","#3b1206"],
 teal:["#ccfbf1","#2dd4bf","#0f766e","#042f2e"],
 wood:["#e9c48f","#9a5f2e","#5a2e12","#241004"],
 plat:["#ffffff","#e2e8f0","#94a3b8","#1e293b"],
 amethyst:["#f5e8ff","#c084fc","#6b21a8","#2e0a4a"],
 sun:["#fffbe0","#ffcf3a","#c2410c","#4a1600"],
};
// Formen: Pfad um den Mittelpunkt 50/50 mit halber Größe h
function SP(k,h,c=50){switch(k){
case"circle":return`M${c-h} ${c}a${h} ${h} 0 1 0 ${2*h} 0a${h} ${h} 0 1 0 ${-2*h} 0Z`;
case"hex":{const w=.92*h;return`M${c} ${c-h}L${c+w} ${c-h/2}V${c+h/2}L${c} ${c+h}L${c-w} ${c+h/2}V${c-h/2}Z`}
case"oct":{const q=.38*h;return`M${c-h+q} ${c-h}H${c+h-q}L${c+h} ${c-h+q}V${c+h-q}L${c+h-q} ${c+h}H${c-h+q}L${c-h} ${c+h-q}V${c-h+q}Z`}
case"shield":return`M${c-h} ${c-h}H${c+h}V${c+h*.15}C${c+h} ${c+h*.6} ${c+h*.5} ${c+h*.85} ${c} ${c+h}C${c-h*.5} ${c+h*.85} ${c-h} ${c+h*.6} ${c-h} ${c+h*.15}Z`;}
return null}
const shapeOf=id=>(F.find(f=>f.id===id)||{}).sh||"sq";
// Zuschnitt des Porträts (Porträt-Koordinaten 0..100), null = Quadrat
function clipFor(id){const k=shapeOf(id);return k==="sq"?null:SP(k,50)}
function frame(id,u,lang){const g="f"+u,de=lang!=="en";
if(id==="plain")return`<rect x="6" y="6" width="88" height="88" rx="14" fill="none" stroke="#64748b" stroke-width="3"/>`;
const m={bronze:"bronze",silver:"silver",bull:"gold",gold:"gold",winter:"ice",bell:"gold",veteran:"steel",diamond:"sapph",legend:"gold",bear:"blood",neon:"neon",deco:"gold",halving:"copper",emerald:"emer",ruby:"ruby",obsidian:"obsid",champion:"gold",contrarian:"teal",apex:"plat",throne_epic:"amethyst",throne_legend:"sun",scholar:"wood",season_bronze:"bronze",season_silver:"silver",season_gold:"gold",season_platinum:"emer",season_diamond:"sapph",season_epic:"amethyst",season_legendary:"sun"}[id],M=MAT[m];
let d=`<linearGradient id="${g}m" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="${M[0]}"/><stop offset=".3" stop-color="${M[1]}"/><stop offset=".55" stop-color="${M[2]}"/><stop offset=".75" stop-color="${M[1]}"/><stop offset="1" stop-color="${M[2]}"/></linearGradient><linearGradient id="${g}v" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${M[0]}"/><stop offset=".5" stop-color="${M[1]}"/><stop offset="1" stop-color="${M[2]}"/></linearGradient>`;
const gemC={bronze:"#ef4444",silver:"#3b82f6",bull:"#22c55e",gold:"#dc2626",winter:"#e0f2fe",bell:"#f59e0b",veteran:"#ef4444",diamond:"#60a5fa",legend:"#a855f7"}[id];
const gem=(x,y,r,c)=>`<circle cx="${x}" cy="${y}" r="${r+2.2}" fill="url(#${g}m)" stroke="${M[3]}" stroke-width=".8"/><circle cx="${x}" cy="${y}" r="${r}" fill="${c}"/><circle cx="${x}" cy="${y}" r="${r}" fill="url(#${g}gs)"/><ellipse cx="${x-r*.35}" cy="${y-r*.4}" rx="${r*.38}" ry="${r*.25}" fill="#fff" opacity=".85"/>`;
d+=`<radialGradient id="${g}gs" cx=".35" cy=".3" r=".8"><stop offset="0" stop-color="#fff" stop-opacity=".5"/><stop offset=".5" stop-color="#fff" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity=".45"/></radialGradient>`;
const dia=(x,y,w,h,c)=>`<path d="M${x} ${y-h}L${x+w} ${y}L${x} ${y+h}L${x-w} ${y}Z" fill="url(#${g}m)" stroke="${M[3]}" stroke-width=".8"/><path d="M${x} ${y-h+3}L${x+w-3} ${y}L${x} ${y+h-3}L${x-w+3} ${y}Z" fill="${c}"/><path d="M${x} ${y-h+3}L${x+w-3} ${y}L${x} ${y}Z" fill="#fff" opacity=".45"/>`;
// Grundrahmen: Fase an den Ecken, doppelte Kante, Glanzlinie
const ch=9,o=2,i=98;const outer=`M${o+ch} ${o}H${i-ch}L${i} ${o+ch}V${i-ch}L${i-ch} ${i}H${o+ch}L${o} ${i-ch}V${o+ch}Z`;
const inner=`M${8+5} 8H${92-5}L92 ${8+5}V${92-5}L${92-5} 92H${8+5}L8 ${92-5}V${8+5}Z`;
const sh=shapeOf(id);
let s=sh!=="sq"?`<path d="${SP(sh,49)} ${SP(sh,41)}" fill-rule="evenodd" fill="url(#${g}m)" stroke="${M[3]}" stroke-width="1"/><path d="${SP(sh,45.2)}" fill="none" stroke="${M[3]}" stroke-opacity=".55" stroke-width=".9"/><path d="${SP(sh,44.4)}" fill="none" stroke="${M[0]}" stroke-opacity=".35" stroke-width=".6"/><path d="${SP(sh,41)}" fill="none" stroke="${M[0]}" stroke-opacity=".75" stroke-width=".8"/>`:`<path d="${outer} ${inner}" fill-rule="evenodd" fill="url(#${g}m)" stroke="${M[3]}" stroke-width="1"/><path d="${inner}" fill="none" stroke="${M[0]}" stroke-opacity=".7" stroke-width=".8"/><path d="M${o+ch+2} ${o+2}H${i-ch-2}" stroke="#fff" stroke-opacity=".6" stroke-width="1"/>`;
// Eckverzierungen
const corner=(x,y,sx,sy)=>`<path d="M${x} ${y+sy*16}V${y+sy*4}Q${x} ${y} ${x+sx*4} ${y}H${x+sx*16}l${-sx*3} ${sy*3}H${x+sx*6}Q${x+sx*3} ${y+sy*3} ${x+sx*3} ${y+sy*6}V${y+sy*13}Z" fill="url(#${g}v)" stroke="${M[3]}" stroke-width=".7"/>`;
const corners=()=>corner(-2,-2,1,1)+corner(102,-2,-1,1)+corner(-2,102,1,-1)+corner(102,102,-1,-1);
// Seitenbögen
const sideArcs=()=>`<path d="M2 30Q-8 50 2 70" fill="none" stroke="url(#${g}v)" stroke-width="3.2"/><path d="M98 30Q108 50 98 70" fill="none" stroke="url(#${g}v)" stroke-width="3.2"/>`;
// Krone oben (Schnörkel)
const crest=(c)=>`<path d="M30 3C36-4 44-2 50-8C56-2 64-4 70 3C62 1 56 3 50 6C44 3 38 1 30 3Z" fill="url(#${g}v)" stroke="${M[3]}" stroke-width=".8"/>`+dia(50,-6,6,8,c);
// Flügel-Ornament unten
const wingsB=()=>`<path d="M50 104C42 98 32 100 24 96C30 106 40 108 50 110C60 108 70 106 76 96C68 100 58 98 50 104Z" fill="url(#${g}v)" stroke="${M[3]}" stroke-width=".8"/><path d="M50 104C44 102 38 104 32 102M50 104C56 102 62 104 68 102" stroke="${M[0]}" stroke-width=".7" fill="none"/>`;
const plate=(txt,bg,tc)=>`<path d="M22 100h56l5 6-5 6H22l-5-6z" fill="${bg}" stroke="url(#${g}m)" stroke-width="2"/><text x="50" y="108.6" text-anchor="middle" font-family="Inter Tight,Arial" font-weight="800" font-size="6.6" letter-spacing=".6" fill="${tc}">${txt}</text>`;
const bigWing=(side,n)=>{let w="";for(let k=0;k<n;k++){const l=30-k*3.4,y=22+k*8,x0=side>0?100:0;w+=`<path d="M${x0} ${y}q${side*l*.55} ${-9+k} ${side*l} ${-3+k*1.6}q${-side*l*.4} 9 ${-side*l} 6.5z" fill="url(#${g}v)" stroke="${M[3]}" stroke-width=".6"/>`}return w};
const rays=(c,op)=>{const sh0=shapeOf(id),r0=a=>sh0==="sq"?50/Math.max(Math.abs(Math.cos(a)),Math.abs(Math.sin(a))):48;const P2=(r,a)=>`${(50+Math.cos(a)*r).toFixed(1)} ${(50+Math.sin(a)*r).toFixed(1)}`;const rc=typeof window!=="undefined";if(rc)d+=`<clipPath id="${g}rc"><path clip-rule="evenodd" d="M-40-40H140V150H-40Z ${sh0==="sq"?outer:SP(sh0,48)}"/></clipPath>`;return`<g ${rc?`clip-path="url(#${g}rc)"`:""}><g class="fspin" opacity="${op}">${Array.from({length:28},(_,k)=>{const a=k/28*Math.PI*2,b=a+.06;return`<path d="M${P2(r0(a),a)}L${P2(80,a)}L${P2(80,b)}L${P2(r0(b),b)}Z" fill="${c}" opacity="${k%2?.45:1}"/>`}).join("")}</g></g>`};
let pre="",post="";
const pt=(k,r,a)=>[50+Math.cos(a)*r,50+Math.sin(a)*r];
const laurel=(r,n,c1,c2)=>{let o="";for(const sd of[-1,1])for(let k=0;k<n;k++){const a=Math.PI/2+sd*(0.35+k*(2.3/n)),[x,y]=[50+Math.cos(a)*r,50+Math.sin(a)*r],rot=a*180/Math.PI-sd*28;o+=`<ellipse cx="${x.toFixed(1)}" cy="${y.toFixed(1)}" rx="3.2" ry="7.4" transform="rotate(${rot.toFixed(0)} ${x.toFixed(1)} ${y.toFixed(1)})" fill="${k%2?c1:c2}" stroke="${M[3]}" stroke-width=".5"/>`}return o};
const deg=a=>a*Math.PI/180;
switch(id){
case"bronze":post=gem(1,50,3.4,gemC)+gem(99,50,3.4,gemC);break;
case"silver":post=corners()+gem(1,50,3.6,gemC)+gem(99,50,3.6,gemC)+crest(gemC)+wingsB();break;
case"bull":pre=`<path d="M18 6C2 4-8-8-6-20C0-8 10-4 24 -2Z" fill="url(#${g}m)" stroke="${M[3]}"/><path d="M82 6C98 4 108-8 106-20C100-8 90-4 76 -2Z" fill="url(#${g}m)" stroke="${M[3]}"/>`;post=sideArcs()+gem(1,50,3.6,gemC)+gem(99,50,3.6,gemC)+dia(50,0,6,8,gemC)+plate(de?"5× SIEG":"5× WIN","#064e3b","#a7f3d0");break;
case"gold":pre=rays("#ffd36b",.28);post=corners()+sideArcs()+gem(1,50,4,gemC)+gem(99,50,4,gemC)+crest(gemC)+wingsB()+gem(50,102,3,gemC);break;
case"winter":pre=Array.from({length:8},(_,k)=>{const x=[10,30,70,90,-6,106,-6,106][k],y=[-8,-12,-12,-8,30,30,70,70][k];return`<path d="M${x} ${y}l3 8-3 8-3-8z" fill="#e0f2fe" stroke="#5aa9e6" stroke-width=".6"/>`}).join("");post=corners()+gem(1,50,3.6,"#bfe6ff")+gem(99,50,3.6,"#bfe6ff")+`<g transform="translate(50 -4)" stroke="#fff" stroke-width="1.8" stroke-linecap="round">${[0,60,120].map(r=>`<path transform="rotate(${r})" d="M0-9V9M-3-6l3 3 3-3M-3 6l3-3 3 3"/>`).join("")}</g>`+plate("WINTER 2026","#1e3a8a","#e0f2fe");break;
case"bell":post=corners()+gem(1,50,3.6,gemC)+gem(99,50,3.6,gemC)+`<g transform="translate(50 -6)"><path d="M-10 6a10 10 0 0 1 20 0v6l4 5h-28l4-5z" fill="url(#${g}m)" stroke="${M[3]}"/><circle cy="19" r="2.6" fill="${M[3]}"/><path d="M-17 3l-5-3M17 3l5-3M-18 11h-6M18 11h6" stroke="#ffd36b" stroke-width="1.8" stroke-linecap="round"/></g>`+wingsB();break;
case"veteran":d+=`<pattern id="${g}h" width="6" height="6" patternUnits="userSpaceOnUse" patternTransform="rotate(45)"><rect width="3" height="6" fill="#ef4444"/><rect x="3" width="3" height="6" fill="#111"/></pattern>`;pre=`<g stroke="url(#${g}v)" stroke-width="3.4" stroke-linecap="round"><path d="M-8-8L16 16M108-8L84 16"/></g><path d="M-12-12l9 2-2 9zM112-12l-9 2 2 9z" fill="#e5e7eb"/>`;post=Array.from({length:8},(_,k)=>{const pts=[[5,26],[5,74],[95,26],[95,74],[26,5],[74,5],[26,95],[74,95]][k];return`<circle cx="${pts[0]}" cy="${pts[1]}" r="1.6" fill="#e5e7eb" stroke="#111" stroke-width=".4"/>`}).join("")+`<path d="M50-12l11 5v9c0 7-5 12-11 15-6-3-11-8-11-15v-9z" fill="#374151" stroke="#d1d5db"/><path d="M44-1l5 5 8-9" fill="none" stroke="#ef4444" stroke-width="2.2"/>`+`<path d="M22 100h56l5 6-5 6H22l-5-6z" fill="url(#${g}h)" stroke="#111"/><rect x="31" y="102" width="38" height="8" rx="1.5" fill="#111"/><text x="50" y="108.4" text-anchor="middle" font-family="Inter Tight,Arial" font-weight="800" font-size="6.4" fill="#f3f4f6">VETERAN</text>`;break;
case"diamond":pre=rays("#93c5fd",.25)+bigWing(1,6)+bigWing(-1,6);post=corners()+sideArcs()+gem(1,50,4,gemC)+gem(99,50,4,gemC)+dia(50,-6,8,11,"#93c5fd")+wingsB()+gem(50,102,3,gemC);break;
case"bear":
 pre=`<path d="M8 6C2-6 10-16 22-12C28-10 30-4 28 2Z" fill="url(#${g}m)" stroke="${M[3]}"/><path d="M92 6C98-6 90-16 78-12C72-10 70-4 72 2Z" fill="url(#${g}m)" stroke="${M[3]}"/><path d="M13 2C11-5 16-9 21-7" fill="none" stroke="#3a0505" stroke-width="2.2"/><path d="M87 2C89-5 84-9 79-7" fill="none" stroke="#3a0505" stroke-width="2.2"/>`;
 post=`<g stroke="#140202" stroke-width="2.4" stroke-linecap="round" opacity=".9">${[0,6,12].map(k=>`<path d="M${62+k} 2L${80+k} 22"/>`).join("")}</g><g stroke="#ef4444" stroke-width=".8" stroke-linecap="round">${[0,6,12].map(k=>`<path d="M${63+k} 2.5L${80+k} 21"/>`).join("")}</g>`+gem(1,40,3.6,"#ef4444")+gem(99,40,3.6,"#ef4444")+`<path d="M38 -6h24l-3 9H41z" fill="url(#${g}m)" stroke="${M[3]}"/><path d="M50 -3v12M45 4l5 6 5-6" stroke="#fca5a5" stroke-width="2.2" fill="none" stroke-linecap="round"/>`+`<path d="M50 99l6 8-6 8-6-8z" fill="url(#${g}m)" stroke="${M[3]}"/>`+gem(50,107,2.2,"#ef4444");break;
case"neon":{const cy="#22d3ee",mg="#e879f9";
 pre=`<path d="${SP("oct",54)}" fill="none" stroke="${cy}" stroke-opacity=".18" stroke-width="7"/><path d="${SP("oct",52)}" fill="none" stroke="${cy}" stroke-opacity=".35" stroke-width="3"/>`;
 post=`<path d="${SP("oct",49.5)}" fill="none" stroke="${cy}" stroke-width="1.6"/><path d="${SP("oct",41.5)}" fill="none" stroke="${mg}" stroke-opacity=".35" stroke-width="3.5"/><path d="${SP("oct",41.5)}" fill="none" stroke="${mg}" stroke-width="1.1"/>`+
 [[3,30],[3,70],[97,30],[97,70]].map(([x,y])=>`<rect x="${x-1.6}" y="${y-5}" width="3.2" height="10" rx="1" fill="${cy}"/>`).join("")+
 `<g transform="translate(50 3)"><rect x="-17" y="-8" width="34" height="13" rx="3" fill="#020617" stroke="${cy}" stroke-width="1.2"/><path d="M-12 2l5-6 4 3 5-5 4 2 6-6" fill="none" stroke="${mg}" stroke-width="1.6" stroke-linejoin="round"/></g>`+
 `<g transform="translate(50 99)"><rect x="-22" y="-5" width="44" height="11" rx="3" fill="#020617" stroke="${mg}" stroke-width="1.2"/><text y="3.2" text-anchor="middle" font-family="Inter Tight,Arial" font-weight="800" font-size="6.4" letter-spacing="1" fill="${cy}">NEON</text></g>`;break}
case"deco":{d+=`<linearGradient id="${g}k" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#1c1917"/><stop offset="1" stop-color="#000"/></linearGradient>`;
 pre=`<g transform="translate(50 6)"><path d="M-30 0A30 30 0 0 1 30 0Z" fill="url(#${g}k)" stroke="url(#${g}m)" stroke-width="2"/>${Array.from({length:11},(_,k)=>{const a=deg(180+k*18);return`<path d="M0 0L${(Math.cos(a)*28).toFixed(1)} ${(Math.sin(a)*28).toFixed(1)}" stroke="url(#${g}v)" stroke-width="${k%2?1:2}"/>`}).join("")}<path d="M-14 0A14 14 0 0 1 14 0" fill="none" stroke="url(#${g}m)" stroke-width="2"/><path d="M-30 0A30 30 0 0 1 30 0" fill="none" stroke="${M[0]}" stroke-width=".6"/></g>`;
 const step=(sx,sy)=>{const x=sx>0?-3:103,y=sy>0?-3:103;return`<path d="M${x} ${y}h${sx*18}v${sy*4}h${-sx*10}v${sy*4}h${-sx*4}v${sy*10}h${-sx*4}z" fill="url(#${g}v)" stroke="${M[3]}" stroke-width=".7"/>`};
 post=`<path d="${inner}" fill="none" stroke="#000" stroke-width="2.4"/><path d="${inner}" fill="none" stroke="${M[0]}" stroke-width=".6"/>`+step(1,1)+step(-1,1)+step(1,-1)+step(-1,-1)+[30,50,70].map(y=>`<path d="M-1 ${y}h5M96 ${y}h5" stroke="url(#${g}v)" stroke-width="2.4"/>`).join("")+`<g transform="translate(50 103)"><path d="M-26 -4h52l-4 8h-44z" fill="#000" stroke="url(#${g}m)" stroke-width="1.6"/><text y="2.6" text-anchor="middle" font-family="Georgia,serif" font-weight="700" font-size="6" letter-spacing="1.2" fill="${M[1]}">${de?"BÖRSE":"EXCHANGE"}</text></g>`+dia(50,-2,4,6,"#0f766e");break}
case"halving":{const or="#fb923c";
 pre=`<g stroke="${or}" stroke-width="1.2" fill="none" opacity=".9">${[[-1,20,-10,20,-10,8],[-1,80,-12,80,-12,92],[101,20,110,20,110,8],[101,80,112,80,112,92],[20,101,20,110,8,110],[80,101,80,110,92,110]].map(([a,b,c,e,f,h])=>`<path d="M${a} ${b}H${c}V${h}"/><circle cx="${c}" cy="${h}" r="2" fill="${or}"/>`).join("")}</g>`;
 post=[[1,50],[99,50],[50,99]].map(([x,y])=>`<circle cx="${x}" cy="${y}" r="3.4" fill="#1c0a02" stroke="${or}" stroke-width="1.2"/><circle cx="${x}" cy="${y}" r="1.4" fill="#fde68a"/>`).join("")+
 `<g stroke="#fde68a" stroke-width=".7" opacity=".8">${[[12,3,30,3],[70,3,88,3],[3,12,3,30],[97,12,97,30],[3,70,3,88],[97,70,97,88]].map(([a,b,c,e])=>`<path d="M${a} ${b}L${c} ${e}"/>`).join("")}</g>`+
 `<g transform="translate(50 -2)"><circle r="12" fill="url(#${g}m)" stroke="${M[3]}" stroke-width="1"/><circle r="9" fill="#f7931a" stroke="#7c2d12" stroke-width=".8"/><path d="M-3-5.5V5.5M-3-5.5H1a2.6 2.6 0 0 1 0 5.4H-3M-3-.1H1.6a2.8 2.8 0 0 1 0 5.6H-3M-1.4-7.5v2M1-7.5v2M-1.4 5.5v2M1 5.5v2" fill="none" stroke="#fff" stroke-width="1.6" stroke-linejoin="round"/><path d="M-16 0h-10M16 0h10" stroke="${or}" stroke-width="1.6"/></g>`+
 `<g transform="translate(50 108)"><rect x="-20" y="-5" width="40" height="10" rx="2" fill="#1c0a02" stroke="${or}"/><text y="2.6" text-anchor="middle" font-family="Inter Tight,Arial" font-weight="800" font-size="6" letter-spacing=".8" fill="#fed7aa">HALVING</text></g>`;break}
case"emerald":{const gc="#10b981";
 pre=`<path d="${SP("hex",56)}" fill="none" stroke="url(#${g}v)" stroke-width="1.4"/>`+[0,1,2,3,4,5].map(k=>{const a=deg(-90+k*60),[x,y]=[50+Math.cos(a)*58,50+Math.sin(a)*58];return``}).join("")+
 [[-1,1]].map(()=>[0,1,2].map(k=>`<path d="M${-6-k*4} ${36+k*2}V${64-k*2}M${106+k*4} ${36+k*2}V${64-k*2}" stroke="url(#${g}v)" stroke-width="2" stroke-linecap="round"/>`).join("")).join("");
 post=[[50,1],[95,26],[95,74],[50,99],[5,74],[5,26]].map(([x,y],k)=>k===0?"":k===3?"":gem(x,y,2.8,gc)).join("")+
 `<g transform="translate(50 -4)"><path d="M-22 6L-10-4H10L22 6L10 2H-10Z" fill="url(#${g}v)" stroke="${M[3]}" stroke-width=".8"/><path d="M-6-14h12l4 6-10 14-10-14z" fill="url(#${g}m)" stroke="${M[3]}"/><path d="M-4-12h8l3 4-7 10-7-10z" fill="${gc}"/><path d="M-4-12h8l3 4h-14z" fill="#fff" opacity=".45"/></g>`+
 `<g transform="translate(50 104)"><path d="M-14-4h28l6 4-6 4h-28l-6-4z" fill="#022c22" stroke="url(#${g}m)" stroke-width="1.4"/><path d="M-8 0h16" stroke="${gc}" stroke-width="2"/></g>`;break}
case"ruby":{const rc="#e11d48";
 pre=`<g fill="url(#${g}v)" stroke="${M[3]}" stroke-width=".7">${[-1,1].map(sd=>`<path d="M${50+sd*46} 30l${sd*14} -6 ${-sd*6} 12 ${sd*10} 4 ${-sd*18} 6z"/><path d="M${50+sd*46} 70l${sd*14} 6 ${-sd*6} -12 ${sd*10} -4 ${-sd*18} -6z"/>`).join("")}</g>`;
 post=[[95,26],[95,74],[5,74],[5,26]].map(([x,y])=>gem(x,y,3,rc)).join("")+
 `<g transform="translate(50 -6)"><path d="M-20 10L-24-8L-12 0L0-14L12 0L24-8L20 10Z" fill="url(#${g}m)" stroke="${M[3]}"/><path d="M-20 10H20" stroke="${M[0]}" stroke-width="1"/>${gem(0,-14,2.6,rc)}${gem(-24,-8,1.8,rc)}${gem(24,-8,1.8,rc)}${dia(0,3,4.5,5.5,rc)}</g>`+
 `<path d="M50 96l7 9-7 9-7-9z" fill="url(#${g}m)" stroke="${M[3]}"/>`+dia(50,105,4,5,rc);break}
case"obsidian":{const au="#f5c35b";
 d+=`<linearGradient id="${g}au" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#fff2c2"/><stop offset=".5" stop-color="${au}"/><stop offset="1" stop-color="#8a5a00"/></linearGradient>`;
 pre=rays("#f5c35b",.22);
 const veins=[[200,8,40],[250,-6,30],[320,10,35],[30,-8,40],[110,6,38],[150,-10,30]].map(([a0,da,len])=>{let p="",a=deg(a0);let r=42.5;p=`M${pt(0,r,a).map(v=>v.toFixed(1)).join(" ")}`;for(let k=1;k<=5;k++){r+=(k%2?1.3:-0.6);a+=deg(len/5);p+=`L${pt(0,r+((k*7)%3)-1,a).map(v=>v.toFixed(1)).join(" ")}`}return`<path d="${p}" fill="none" stroke="url(#${g}au)" stroke-width="${1.1+(a0%3)*0.35}"/>`}).join("");
 post=veins+`<circle cx="50" cy="50" r="49" fill="none" stroke="url(#${g}au)" stroke-width="1.8"/><circle cx="50" cy="50" r="41.2" fill="none" stroke="url(#${g}au)" stroke-width="1.4"/>`+
 [0,90,180,270].map(a=>{const[x,y]=pt(0,49,deg(a));return`<path d="M${x} ${y-5}L${x+5} ${y}L${x} ${y+5}L${x-5} ${y}Z" fill="url(#${g}au)" stroke="#3a2600" stroke-width=".6"/><circle cx="${x}" cy="${y}" r="1.6" fill="#000"/>`}).join("")+
 `<g transform="translate(50 -6)"><path d="M0-10L3-3L10-3L4.5 1.5L6.5 8.5L0 4.5L-6.5 8.5L-4.5 1.5L-10-3L-3-3Z" fill="url(#${g}au)" stroke="#3a2600" stroke-width=".7"/></g>`;break}
case"champion":{const rb="#b91c1c";
 pre=rays("#ffd36b",.4)+`<path d="M38 104A55 55 0 0 1 50 -5A55 55 0 0 1 62 104" fill="none" stroke="#a86b09" stroke-width="1.4" stroke-dasharray="0"/>`+laurel(57,9,"#e8b84a","#fff1b8");
 post=`<g transform="translate(50 -8)"><path d="M-9-8h18v6a9 9 0 0 1-18 0z" fill="url(#${g}m)" stroke="${M[3]}"/><path d="M-9-6c-6 0-6 8 0 8M9-6c6 0 6 8 0 8" fill="none" stroke="url(#${g}v)" stroke-width="1.8"/><path d="M-2 6h4v4h4v3h-12v-3h4z" fill="url(#${g}v)" stroke="${M[3]}" stroke-width=".6"/><path d="M0-6l1.2 2.6 2.8.3-2.1 1.9.6 2.8L0 0.2-2.5 1.6l.6-2.8-2.1-1.9 2.8-.3z" fill="#fff8d6"/></g>`+
 `<path d="M20 100l-8 12 7-1 3 6 6-12zM80 100l8 12-7-1-3 6-6-12z" fill="${rb}" stroke="#450a0a" stroke-width=".6"/>`+
 `<path d="M18 98h64l-4 6 4 6H18l4-6z" fill="${rb}" stroke="url(#${g}m)" stroke-width="1.8"/><text x="50" y="106.4" text-anchor="middle" font-family="Inter Tight,Arial" font-weight="900" font-size="6.6" letter-spacing="1" fill="#fff3b0">CHAMPION</text>`+
 gem(1,50,3.4,"#dc2626")+gem(99,50,3.4,"#dc2626");break}
case"contrarian":{const up="#34d399",dn="#f87171";
 pre=rays("#5eead4",.3)+bigWing(1,5)+bigWing(-1,5);
 post=`<g transform="translate(50 -7)"><path d="M-16 6L0-12L16 6L8 6L8 14H-8V6Z" fill="url(#${g}m)" stroke="${M[3]}" stroke-width=".9"/><path d="M-9 4L0-6L9 4" fill="none" stroke="${up}" stroke-width="2.4" stroke-linejoin="round"/></g>`+
 [[3,34],[3,62],[97,34],[97,62]].map(([x,y])=>gem(x,y,2.8,"#2dd4bf")).join("")+
 `<g transform="translate(50 104)"><path d="M-30-5h60l5 5-5 5h-60l-5-5z" fill="#042f2e" stroke="url(#${g}m)" stroke-width="1.6"/><path d="M-26 2l6-3 5 2 5-4" fill="none" stroke="${dn}" stroke-width="1.2"/><text x="6" y="2.4" text-anchor="middle" font-family="Inter Tight,Arial" font-weight="900" font-size="5" letter-spacing=".5" fill="#ccfbf1">${de?"GEGEN DEN STROM":"AGAINST THE TIDE"}</text></g>`;break}
case"apex":{d+=`<linearGradient id="${g}rb" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#22d3ee"/><stop offset=".33" stop-color="#a855f7"/><stop offset=".66" stop-color="#f472b6"/><stop offset="1" stop-color="#facc15"/></linearGradient>`;
 pre=rays("#e0e7ff",.55)+bigWing(1,8)+bigWing(-1,8)+`<path d="${outer}" fill="none" stroke="url(#${g}rb)" stroke-width="7" opacity=".35"/>`;
 post=corners()+sideArcs()+`<path d="${inner}" fill="none" stroke="url(#${g}rb)" stroke-width="1.6"/>`+gem(1,50,4.6,"#a855f7")+gem(99,50,4.6,"#22d3ee")+
 `<g transform="translate(50 -6)"><path d="M-26 12L-30-10L-15 0L-6-16L0-6L6-16L15 0L30-10L26 12Z" fill="url(#${g}m)" stroke="${M[3]}"/><path d="M-26 12H26" stroke="url(#${g}rb)" stroke-width="2"/>${gem(0,-6,3,"#f472b6")}${gem(-15,1,2.2,"#22d3ee")}${gem(15,1,2.2,"#facc15")}${dia(0,6,4.5,5.5,"#a855f7")}${gem(-30,-10,1.8,"#a855f7")}${gem(30,-10,1.8,"#22d3ee")}</g>`+
 `<path d="M18 98h64l-4 6 4 6H18l4-6z" fill="#0f172a" stroke="url(#${g}rb)" stroke-width="2"/><text x="50" y="106.6" text-anchor="middle" font-family="Inter Tight,Arial" font-weight="900" font-size="7" letter-spacing="2" fill="url(#${g}rb)">TITAN</text>`;break}
case"throne_epic":{const pl="#3b0764";
 pre=rays("#d8b4fe",.5)+bigWing(1,7)+bigWing(-1,7)+laurel(57,8,"#a855f7","#e9d5ff");
 post=`<g transform="translate(50 -7)"><path d="M-20 10L-23-8L-11 1L0-14L11 1L23-8L20 10Z" fill="url(#${g}m)" stroke="${M[3]}" stroke-width=".9"/><path d="M-20 10H20V14H-20Z" fill="url(#${g}m)" stroke="${M[3]}"/></g>`+gem(50,-17,3.2,"#a855f7")+gem(1,50,4,"#a855f7")+gem(99,50,4,"#a855f7")+
 `<path d="M18 98h64l-4 6 4 6H18l4-6z" fill="${pl}" stroke="url(#${g}m)" stroke-width="2"/><text x="50" y="106.6" text-anchor="middle" font-family="Inter Tight,Arial" font-weight="900" font-size="6.6" letter-spacing=".6" fill="#f5e8ff">#1 ${de?"EPISCH":"EPIC"}</text>`;break}
case"throne_legend":{const rb="#7f1d1d";d+=`<radialGradient id="${g}sun" cx=".5" cy=".5" r=".5"><stop offset="0" stop-color="#fff7c2"/><stop offset=".6" stop-color="#ffcf3a"/><stop offset="1" stop-color="#ff7a1a" stop-opacity="0"/></radialGradient>`;
 pre=`<circle cx="50" cy="50" r="74" fill="url(#${g}sun)" opacity=".45"/>`+rays("#ffd36b",.7)+bigWing(1,9)+bigWing(-1,9)+laurel(58,10,"#f2c14e","#fff1b8");
 post=corners()+`<g transform="translate(50 -8)"><path d="M-28 12L-32-12L-16-1L-7-18L0-8L7-18L16-1L32-12L28 12Z" fill="url(#${g}m)" stroke="${M[3]}" stroke-width="1"/><path d="M-28 12H28V17H-28Z" fill="url(#${g}m)" stroke="${M[3]}"/></g>`+gem(50,-24,3.6,"#dc2626")+gem(33,-8,2.6,"#f59e0b")+gem(67,-8,2.6,"#f59e0b")+gem(1,50,4.8,"#dc2626")+gem(99,50,4.8,"#dc2626")+
 `<path d="M14 100l-8 12 7-1 3 6 6-12zM86 100l8 12-7-1-3 6-6-12z" fill="${rb}" stroke="#450a0a" stroke-width=".6"/>`+
 `<path d="M16 98h68l-4 6 4 6H16l4-6z" fill="${rb}" stroke="url(#${g}m)" stroke-width="2.2"/><text x="50" y="106.6" text-anchor="middle" font-family="Inter Tight,Arial" font-weight="900" font-size="6.4" letter-spacing=".5" fill="#fff6c2">#1 ${de?"LEGENDÄR":"LEGENDARY"}</text>`;break}
case"scholar":{const br="#e9c46a",ink="#1e3a8a",bk=["#7f1d1d","#14532d","#1e3a8a","#6b21a8","#92400e"];
 d+=`<linearGradient id="${g}br" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#fff3c4"/><stop offset=".45" stop-color="${br}"/><stop offset="1" stop-color="#8a5a12"/></linearGradient><linearGradient id="${g}pg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fffbeb"/><stop offset="1" stop-color="#e7d7b0"/></linearGradient>`;
 // Buchrücken links und rechts wie ein kleines Regal
 const spine=(x,y,w,h,c,k)=>`<rect x="${x}" y="${y}" width="${w}" height="${h}" rx=".8" fill="${c}" stroke="#1a0b02" stroke-width=".5"/><path d="M${x} ${y+2.2}h${w}M${x} ${y+h-2.2}h${w}" stroke="url(#${g}br)" stroke-width=".9"/>${k%2?`<rect x="${x+w/2-.6}" y="${y+h/2-3}" width="1.2" height="6" fill="url(#${g}br)"/>`:""}`;
 const shelf=(sd)=>{let o="",x=sd>0?101:-1;const ws=[5.2,4.2,5.8,4.6],hs=[34,28,37,26];for(let k=0;k<4;k++){const w=ws[k];x+=sd>0?0:-w;o+=spine(x,76-hs[k],w,hs[k],bk[(k+(sd>0?2:0))%5],k);x+=sd>0?w+.4:-.4}return o+`<rect x="${sd>0?100:-20.4}" y="76" width="20.4" height="2.6" rx=".6" fill="url(#${g}v)" stroke="${M[3]}" stroke-width=".5"/>`};
 pre=shelf(1)+shelf(-1);
 // Ecken in Messing
 const bc=(x,y,sx,sy)=>`<path d="M${x} ${y+sy*14}V${y+sy*3}Q${x} ${y} ${x+sx*3} ${y}H${x+sx*14}l${-sx*3} ${sy*3}H${x+sx*6}Q${x+sx*3} ${y+sy*3} ${x+sx*3} ${y+sy*6}V${y+sy*11}Z" fill="url(#${g}br)" stroke="#5a3a06" stroke-width=".6"/>`;
 post=`<path d="${inner}" fill="none" stroke="url(#${g}br)" stroke-width="1.2"/>`+bc(-2,-2,1,1)+bc(102,-2,-1,1)+bc(-2,102,1,-1)+bc(102,102,-1,-1)+
 [[1,30],[99,30]].map(([x,y])=>`<circle cx="${x}" cy="${y}" r="2.6" fill="url(#${g}br)" stroke="#5a3a06" stroke-width=".5"/><circle cx="${x}" cy="${y}" r="1.2" fill="${ink}"/>`).join("")+
 // offenes Buch mit Doktorhut oben
 `<g transform="translate(50 1)"><path d="M0 4C-6-1-16-2-24 0V9C-16 7-6 8 0 12C6 8 16 7 24 9V0C16-2 6-1 0 4Z" fill="#5a2e12" stroke="#241004" stroke-width=".7"/><path d="M0 3C-6-2-15-3-22-1V7C-15 5-6 6 0 10Z" fill="url(#${g}pg)" stroke="#8a6a3a" stroke-width=".4"/><path d="M0 3C6-2 15-3 22-1V7C15 5 6 6 0 10Z" fill="url(#${g}pg)" stroke="#8a6a3a" stroke-width=".4"/><path d="M0 3V10" stroke="#8a6a3a" stroke-width=".6"/>${[0,1,2].map(k=>`<path d="M-18 ${1.2+k*2}C-12 ${0+k*2}-6 ${.6+k*2}-3 ${3+k*2}M18 ${1.2+k*2}C12 ${0+k*2} 6 ${.6+k*2} 3 ${3+k*2}" fill="none" stroke="#a8977a" stroke-width=".45"/>`).join("")}</g>`+
 `<g transform="translate(50 -10)"><path d="M-7 3v4c0 2 3 3 7 3s7-1 7-3V3z" fill="#111827" stroke="#000" stroke-width=".5"/><path d="M0-6L15 0L0 6L-15 0Z" fill="#1f2937" stroke="#000" stroke-width=".6"/><path d="M0-6L15 0L0 1L-15 0Z" fill="#374151"/><circle r="1.3" fill="url(#${g}br)"/><path d="M0 0L11 3V10" fill="none" stroke="url(#${g}br)" stroke-width=".9"/><path d="M11 9.5l-1.6 5h3.2z" fill="url(#${g}br)"/></g>`+
 // Bücherstapel unten mit Titel
 `<g transform="translate(50 99)"><rect x="-22" y="7" width="44" height="6" rx="1.2" fill="${bk[1]}" stroke="#1a0b02" stroke-width=".6"/><path d="M-22 9h44M-22 11h44" stroke="url(#${g}br)" stroke-width=".5" opacity=".8"/><rect x="-26" y="-5" width="52" height="12" rx="1.6" fill="${bk[0]}" stroke="#1a0b02" stroke-width=".7"/><rect x="-24" y="-3.4" width="48" height="8.8" rx="1" fill="none" stroke="url(#${g}br)" stroke-width=".7"/><text y="3.3" text-anchor="middle" font-family="Georgia,Times New Roman,serif" font-weight="700" font-size="6.4" letter-spacing=".8" fill="#fde68a">${de?"GELEHRTER":"SCHOLAR"}</text></g>`+
 // Schreibfeder rechts unten
 `<g transform="translate(96 84) rotate(35)"><path d="M0-22C5-16 5-4 1 6L0 9L-1 6C-4-4-4-16 0-22Z" fill="#f8fafc" stroke="#94a3b8" stroke-width=".5"/><path d="M0-20V9" stroke="#94a3b8" stroke-width=".5"/>${[-14,-9,-4,1].map(y=>`<path d="M0 ${y}l3 -2.5M0 ${y}l-3 -2.5" stroke="#cbd5e1" stroke-width=".4"/>`).join("")}<path d="M-.8 9h1.6L0 14z" fill="url(#${g}br)"/></g>`;
 break}
case"season_bronze":case"season_silver":case"season_gold":case"season_platinum":case"season_diamond":case"season_epic":case"season_legendary":{
 const lv=["bronze","silver","gold","platinum","diamond","epic","legendary"].indexOf(id.slice(7));
 const gc={"bronze": "#ef4444", "silver": "#3b82f6", "gold": "#dc2626", "platinum": "#10b981", "diamond": "#60a5fa", "epic": "#c084fc", "legendary": "#f43f5e"}[id.slice(7)];
 const lab={"bronze": ["BRONZE", "BRONZE"], "silver": ["SILBER", "SILVER"], "gold": ["GOLD", "GOLD"], "platinum": ["PLATIN", "PLATINUM"], "diamond": ["DIAMANT", "DIAMOND"], "epic": ["EPISCH", "EPIC"], "legendary": ["LEGENDÄR", "LEGENDARY"]}[id.slice(7)][de?0:1];
 pre=(lv>=2?rays(M[1],.18+lv*.04):"")+laurel(57,6+lv,M[1],M[0])+(lv>=4?bigWing(1,3+lv-4)+bigWing(-1,3+lv-4):"");
 const star=(x,y,r)=>{let p="";for(let k=0;k<10;k++){const a=-Math.PI/2+k*Math.PI/5,rr=k%2?r*.45:r;p+=(k?"L":"M")+(x+Math.cos(a)*rr).toFixed(1)+" "+(y+Math.sin(a)*rr).toFixed(1)}return`<path d="${p}Z" fill="url(#${g}m)" stroke="${M[3]}" stroke-width=".8"/>`};
 post=(lv>=1?corners():"")+gem(1,50,3.4,gc)+gem(99,50,3.4,gc)+star(50,-4,9)+(lv>=3?star(36,-1,4.5)+star(64,-1,4.5):"")+gem(50,-4,2.2,gc)+plate(lab,M[3],M[0]);break}
case"legend":pre=rays("#ffd36b",.5)+bigWing(1,7)+bigWing(-1,7);post=corners()+sideArcs()+gem(1,50,4.4,"#dc2626")+gem(99,50,4.4,"#dc2626")+`<path d="M30 4l5-16 8 9 7-14 7 14 8-9 5 16z" fill="url(#${g}m)" stroke="${M[3]}"/>`+gem(50,-10,2.6,"#a855f7")+gem(38,-1,1.8,"#3b82f6")+gem(62,-1,1.8,"#22c55e")+plate(de?"LEGENDÄR":"LEGENDARY","#4c1d95","#fff3b0");break;}
return`<defs>${d}</defs>${pre}${s}${post}`}
if(typeof module!=="undefined")module.exports={F,frame,clipFor,SP};
