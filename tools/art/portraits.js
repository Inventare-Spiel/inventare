// Gemeinsamer Generator für Investoren-Porträts (SVG, viewBox 0 0 100 100).
// Archetypen, keine echten Personen.
const P=[
 {id:"analyst",em:"bars",glow:"#7c9cff",de:"Junior-Analystin",en:"Junior Analyst",bg:["#c9d4ff","#3b4cc0"],skin:"#f1c7a5",hair:"bob",hc:"#3b2416",suit:"#1f3a8a",shirt:"#ffffff",tie:null,acc:["glasses","pearl"],rank:1},
 {id:"broker",em:"ticker",glow:"#38bdf8",de:"Börsenmakler",en:"Stockbroker",bg:["#a5e3ff","#0f4c81"],skin:"#e8b48f",hair:"side",hc:"#1f1a17",suit:"#0f172a",shirt:"#dbeafe",tie:"#2563eb",acc:["braces"],rank:1},
 {id:"quant",em:"sigma",glow:"#2dd4bf",de:"Quant",en:"Quant",bg:["#99f6e4","#0f766e"],skin:"#c68a62",hair:"short",hc:"#111",suit:"#334155",shirt:"#0f172a",tie:null,acc:["glasses","headset"],rank:2},
 {id:"crypto",em:"btc",glow:"#e879f9",de:"Krypto-Pionier",en:"Crypto Pioneer",bg:["#f0abfc","#4c1d95"],skin:"#d9a77f",hair:"hood",hc:"#18181b",suit:"#18181b",shirt:"#18181b",tie:null,acc:["visor"],rank:3},
 {id:"baron",em:"oil",glow:"#f59e0b",de:"Rohstoff-Baron",en:"Commodity Baron",bg:["#fde68a","#92400e"],skin:"#e0a77d",hair:"hat",hc:"#5b3415",suit:"#78350f",shirt:"#fef3c7",tie:"#b91c1c",acc:["mustache"],rank:4},
 {id:"titan",em:"diamond",glow:"#fb7185",de:"Hedgefonds-Titanin",en:"Hedge Fund Titan",bg:["#fecdd3","#881337"],skin:"#8d5a3b",hair:"bun",hc:"#140c08",suit:"#0b0b0f",shirt:"#f8fafc",tie:null,acc:["pearl","earring"],rank:5},
 {id:"wolf",em:"wolf",glow:"#facc15",de:"Wall-Street-Wolf",en:"Wall Street Wolf",bg:["#fef08a","#854d0e"],skin:"#f2c4a0",hair:"slick",hc:"#2a1a10",suit:"#1e293b",shirt:"#ffffff",tie:"#eab308",acc:["pinstripe","pocket","shades"],rank:6},
 {id:"chair",em:"pillar",glow:"#cbd5e1",de:"Zentralbank-Chefin",en:"Central Bank Chair",bg:["#e5e7eb","#374151"],skin:"#f3d2b8",hair:"pixie",hc:"#d1d5db",suit:"#1e3a5f",shirt:"#ffffff",tie:null,acc:["glasses","scarf"],rank:7},
 {id:"oracle",em:"eye",glow:"#fde047",de:"Das Orakel",en:"The Oracle",bg:["#fff1b8","#7c5a10"],skin:"#f0c8a8",hair:"white",hc:"#f1f5f9",suit:"#475569",shirt:"#ffffff",tie:"#b91c1c",acc:["glasses","smile"],rank:9},
 {id:"tycoon",em:"coin",glow:"#e5e7eb",de:"Tycoon",en:"Tycoon",bg:["#d1d5db","#111827"],skin:"#efc3a0",hair:"tophat",hc:"#0b0b0b",suit:"#0b0b0b",shirt:"#ffffff",tie:"bow",acc:["monocle","mustache"],rank:0,req:["Silber-Liga","Silver league"]},
 {id:"macro",em:"globe",glow:"#a5b4fc",de:"Makro-Legende",en:"Macro Legend",bg:["#c7d2fe","#1e1b4b"],skin:"#b97a56",hair:"gray",hc:"#9ca3af",suit:"#111827",shirt:"#111827",tie:null,acc:["beard","turtleneck","glasses"],rank:0,req:["Rang 10","Rank 10"]},
 {id:"monarch",em:"crown",glow:"#ffd36b",de:"Marktkönig",en:"Market Monarch",bg:["#ffd36b","#9f1239"],skin:"#e9b48c",hair:"short",hc:"#3b2416",suit:"#7f1d1d",shirt:"#fff7ed",tie:"#ffd36b",acc:["crown","cape","beard"],rank:0,req:["Liga Legendär","Legendary league"]},
];
function shade(c,f){const n=parseInt(c.slice(1),16);let r=n>>16,g=(n>>8)&255,b=n&255;const t=f<0?0:255,p=Math.abs(f);r=Math.round((t-r)*p+r);g=Math.round((t-g)*p+g);b=Math.round((t-b)*p+b);return"#"+((1<<24)|(r<<16)|(g<<8)|b).toString(16).slice(1)}
function portrait(c,uid,sq){const a=new Set(c.acc),sk=c.skin,sd=shade(sk,-.18),hc=c.hc,su=c.suit,sl=shade(su,-.3),id="p"+uid;let s="";
const gl=c.glow;
// Seltenheit: 0 Start (schlicht), 1 selten, 2 episch, 3 legendär, 4 Elite
const T=c.id==="tycoon"?1:c.rank===0?4:c.rank===1?0:c.rank<=3?1:c.rank<=6?2:c.rank<=9?3:4;
s+=`<defs><linearGradient id="${id}b" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#05070f"/><stop offset=".55" stop-color="${shade(c.bg[1],-.55)}"/><stop offset="1" stop-color="${shade(c.bg[1],-.2)}"/></linearGradient><radialGradient id="${id}l" cx=".5" cy=".42" r=".5"><stop offset="0" stop-color="${gl}" stop-opacity=".85"/><stop offset=".45" stop-color="${c.bg[1]}" stop-opacity=".45"/><stop offset="1" stop-color="${c.bg[1]}" stop-opacity="0"/></radialGradient><radialGradient id="${id}v" cx=".5" cy=".45" r=".72"><stop offset=".6" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity=".75"/></radialGradient><clipPath id="${id}c">${sq?`<rect width="100" height="100" rx="14"/>`:`<circle cx="50" cy="50" r="50"/>`}</clipPath><linearGradient id="${id}s" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="${shade(su,-.35)}"/><stop offset=".55" stop-color="${shade(su,.18)}"/><stop offset=".8" stop-color="${su}"/><stop offset="1" stop-color="${shade(su,-.4)}"/></linearGradient><linearGradient id="${id}k" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="${shade(sk,-.22)}"/><stop offset=".45" stop-color="${sk}"/><stop offset=".75" stop-color="${shade(sk,.1)}"/><stop offset="1" stop-color="${shade(sk,-.12)}"/></linearGradient></defs><g clip-path="url(#${id}c)"><rect width="100" height="100" fill="url(#${id}b)"/>${T===0?`<rect width="100" height="100" fill="#64748b" opacity=".35"/>`:""}<rect width="100" height="100" fill="url(#${id}l)" opacity="${[.35,.85,1,1,1][T]}"/>`;
// Elite: Polarlicht in Gold, Violett und Türkis
if(T===4)s+=`<g opacity=".55"><ellipse cx="22" cy="18" rx="34" ry="12" fill="#ffd36b" transform="rotate(-18 22 18)"/><ellipse cx="78" cy="22" rx="30" ry="10" fill="#a855f7" transform="rotate(16 78 22)"/><ellipse cx="50" cy="8" rx="40" ry="7" fill="#22d3ee"/></g><rect width="100" height="100" fill="url(#${id}l)" opacity=".6"/>`;
// Legendär und Elite: goldener Strahlenkranz
if(T>=3)s+=`<g opacity="${T===4?.5:.35}">${Array.from({length:24},(_,k)=>`<path transform="rotate(${k*15} 50 40)" d="M49 40L47.6 -14H52.4L51 40Z" fill="${k%2?"#ffd36b":"#fff3b0"}"/>`).join("")}</g>`;
// Emblem hinter dem Kopf
const E={bars:`<g fill="${gl}"><rect x="30" y="34" width="8" height="22"/><rect x="42" y="24" width="8" height="32"/><rect x="54" y="16" width="8" height="40"/><rect x="66" y="28" width="8" height="28"/></g>`,
ticker:`<path d="M10 52l14-6 10 6 14-16 12 8 14-18 16-6" fill="none" stroke="${gl}" stroke-width="5" stroke-linejoin="round"/>`,
sigma:`<path d="M26 12H74V24H46L62 37L46 50H76V62H26V52L44 37L26 22Z" fill="${gl}"/>`,
btc:`<circle cx="50" cy="36" r="27" fill="none" stroke="${gl}" stroke-width="4"/><path d="M43 22V50M43 22H53a7 7 0 0 1 0 14H43M43 36H55a7 7 0 0 1 0 14H43M47 17v5M53 17v5M47 50v5M53 50v5" fill="none" stroke="${gl}" stroke-width="4" stroke-linejoin="round"/>`,
oil:`<path d="M50 6C60 22 70 32 70 44a20 20 0 0 1-40 0c0-12 10-22 20-38z" fill="${gl}"/>`,
diamond:`<path d="M30 22h40l12 14-32 34-32-34z" fill="none" stroke="${gl}" stroke-width="4"/><path d="M18 36h64M38 22l-6 14 18 34 18-34-6-14" fill="none" stroke="${gl}" stroke-width="2.5"/>`,
wolf:`<path d="M22 64L28 14l14 16h16l14-16 6 50-28 14z" fill="${gl}"/>`,
pillar:`<path d="M20 22L50 8l30 14zM24 26h52v4H24zM28 32h6v26h-6zM41 32h6v26h-6zM54 32h6v26h-6zM67 32h6v26h-6zM22 60h56v5H22z" fill="${gl}"/>`,
eye:`<path d="M10 38Q50 4 90 38Q50 72 10 38z" fill="none" stroke="${gl}" stroke-width="4"/><circle cx="50" cy="38" r="11" fill="none" stroke="${gl}" stroke-width="4"/><path d="M50 0v8M24 8l5 7M76 8l-5 7M6 22l8 3M94 22l-8 3" stroke="${gl}" stroke-width="3"/>`,
coin:`<circle cx="50" cy="36" r="28" fill="none" stroke="${gl}" stroke-width="5"/><circle cx="50" cy="36" r="21" fill="none" stroke="${gl}" stroke-width="2" stroke-dasharray="2 3"/><path d="M58 28c-2-5-15-5-16 1s16 4 16 11-14 7-17 1M50 20v30" fill="none" stroke="${gl}" stroke-width="4" stroke-linecap="round"/>`,
globe:`<circle cx="50" cy="36" r="28" fill="none" stroke="${gl}" stroke-width="3"/><ellipse cx="50" cy="36" rx="12" ry="28" fill="none" stroke="${gl}" stroke-width="2.5"/><path d="M22 36h56M26 22h48M26 50h48" stroke="${gl}" stroke-width="2.5"/>`,
crown:`<path d="M18 50L24 14l14 18 12-24 12 24 14-18 6 36z" fill="${gl}"/>`};
s+=`<g opacity="${[.1,.28,.34,.38,.42][T]}">${E[c.em]||""}</g>`;
// Lichtstrahlen
if(T>0)s+=`<g opacity="${[0,.18,.26,.22,.22][T]}" fill="${gl}">${[-40,-22,-8,8,22,40].map(a=>`<path transform="rotate(${a} 50 40)" d="M48.5 40L46 -20H54L51.5 40Z"/>`).join("")}</g>`;
// Skyline
s+=`<g fill="#03050b" opacity=".92">${[[0,70,9],[8,62,7],[14,74,10],[23,58,6],[28,66,9],[36,72,8],[62,68,8],[69,56,7],[75,64,9],[83,60,6],[88,70,12]].map(([x,y,w])=>`<rect x="${x}" y="${y}" width="${w}" height="${100-y}"/>`).join("")}<path d="M71.5 56V48l2-4 2 4v8z"/><path d="M25 58v-6h2v6z"/></g><g fill="${gl}" opacity=".7">${[[2,74],[10,66],[10,72],[17,78],[30,70],[38,76],[64,72],[71,60],[78,68],[90,74],[93,80],[3,82],[20,84],[86,84]].map(([x,y])=>`<rect x="${x}" y="${y}" width="1.6" height="1.6"/>`).join("")}</g>`;
// Heiligenschein ab legendär, Funkeln ab episch
if(T>=3)s+=`<circle cx="50" cy="42" r="25" fill="none" stroke="#ffd36b" stroke-width="${T===4?2.2:1.6}" opacity=".75"/><circle cx="50" cy="42" r="28" fill="none" stroke="#fff3b0" stroke-width=".6" opacity=".5"/>`;
if(T>=2){const sp=[[14,16],[86,14],[10,40],[90,42],[24,6],[76,6],[18,28],[82,30],[8,58],[92,60],[30,18],[70,16]].slice(0,[0,0,4,8,12][T]);s+=sp.map(([x,y],k)=>{const r=k%3?1.6:2.6;return`<path d="M${x} ${y-r*2}L${x+r*.5} ${y-r*.5}L${x+r*2} ${y}L${x+r*.5} ${y+r*.5}L${x} ${y+r*2}L${x-r*.5} ${y+r*.5}L${x-r*2} ${y}L${x-r*.5} ${y-r*.5}Z" fill="${T>=3?"#fff3b0":gl}" opacity=".9"/>`}).join("")}
if(a.has("cape"))s+=`<path d="M8 100C10 70 24 62 50 62S90 70 92 100Z" fill="#b91c1c"/><path d="M14 100C18 78 30 70 50 70S82 78 86 100" fill="none" stroke="#ffd36b" stroke-width="2"/>`;
// hair behind (bob, bun, hood back)
if(c.hair==="bob")s+=`<path d="M33 46C31 26 42 22 50 22S69 26 67 46L68 64C62 62 60 58 60 52H40C40 58 38 62 32 64Z" fill="${hc}"/>`;
if(c.hair==="hood")s+=`<path d="M26 72C24 40 36 22 50 22S76 40 74 72Z" fill="${hc}"/>`;
// shoulders
s+=`<path d="M4 102C7 82 24 72 50 71S93 82 96 102Z" fill="url(#${id}s)"/><path d="M50 71c-14 0-26 4-34 12" fill="none" stroke="#fff" stroke-opacity=".12" stroke-width="1.5"/>`;
if(a.has("pinstripe"))s+=`<g stroke="#fff" stroke-opacity=".18" stroke-width=".7">${[18,26,34,66,74,82].map(x=>`<path d="M${x} ${x<50?92-x*.2:76+x*.2-14}V102"/>`).join("")}</g>`;
// neck
s+=`<path d="M44 58h12v15c-2 3-10 3-12 0z" fill="${sd}"/>`;
if(a.has("turtleneck")){s+=`<path d="M40 66h20l3 9c-8 4-18 4-26 0z" fill="${shade(su,.15)}"/>`}
else if(c.hair==="hood"){s+=`<path d="M34 74C38 66 44 64 50 64S62 66 66 74L58 80H42Z" fill="#27272a"/>`}
else{
 s+=`<path d="M41 71L50 86L59 71L56 69L50 76L44 69Z" fill="${c.shirt}"/>`;
 if(c.tie==="bow")s+=`<path d="M44 73l6 3 6-3v6l-6-3-6 3z" fill="#111"/>`;
 else if(c.tie)s+=`<path d="M48.6 75h2.8l1.6 15-3 4-3-4z" fill="${c.tie}"/><path d="M48.2 73h3.6l-.6 3h-2.4z" fill="${shade(c.tie,-.2)}"/>`;
 s+=`<path d="M41 71L50 88L36 79L38 72Z" fill="${sl}"/><path d="M59 71L50 88L64 79L62 72Z" fill="${sl}"/>`;
}
if(a.has("braces"))s+=`<path d="M38 76L42 102M62 76L58 102" stroke="#b91c1c" stroke-width="2.4"/>`;
if(a.has("pocket"))s+=`<path d="M66 84l7-1.5 1 3.5-7 1.5z" fill="#eab308"/>`;
if(a.has("pearl"))s+=`<g fill="#fff" stroke="#e5e7eb" stroke-width=".3">${[0,1,2,3,4,5,6,7,8].map(k=>{const t=k/8,x=40+t*20,y=70+Math.sin(t*Math.PI)*6;return`<circle cx="${x}" cy="${y}" r="1.5"/>`}).join("")}</g>`;
if(a.has("scarf"))s+=`<path d="M40 69C46 75 54 75 60 69L62 74C56 80 44 80 38 74Z" fill="#c2410c"/><path d="M52 76l4 12-3 1-4-12z" fill="#ea580c"/>`;
// ears + head
s+=`<ellipse cx="35.5" cy="47" rx="3" ry="4.5" fill="${sd}"/><ellipse cx="64.5" cy="47" rx="3" ry="4.5" fill="${sd}"/><path d="M35.5 42c0-11 6.5-17 14.5-17s14.5 6 14.5 17c0 10-5 20-14.5 20S35.5 52 35.5 42z" fill="url(#${id}k)"/><path d="M38 52c3 9 8 13 12 13s9-4 12-13c-2 6-7 10-12 10s-10-4-12-10z" fill="${sd}" opacity=".5"/>`;
// face
s+=`<ellipse cx="44.5" cy="46" rx="1.6" ry="1.8" fill="#1f2937"/><ellipse cx="55.5" cy="46" rx="1.6" ry="1.8" fill="#1f2937"/><path d="M41.5 41.5q3-2 6 0M52.5 41.5q3-2 6 0" stroke="${shade(hc==="#f1f5f9"||hc==="#d1d5db"||hc==="#9ca3af"?"#6b7280":hc,0)}" stroke-width="1.3" fill="none" stroke-linecap="round"/><path d="M50 47.5l-1.6 5h3" fill="none" stroke="${shade(sk,-.3)}" stroke-width="1" stroke-linecap="round"/>`;
s+=a.has("smile")?`<path d="M44.5 55.5q5.5 4.5 11 0" stroke="#7f1d1d" stroke-width="1.5" fill="none" stroke-linecap="round"/>`:`<path d="M45.5 56q4.5 2 9 0" stroke="#7f1d1d" stroke-width="1.4" fill="none" stroke-linecap="round"/>`;
if(a.has("beard"))s+=`<path d="M36.5 48c0 12 6 18 13.5 18s13.5-6 13.5-18c-2 6-4 7-6 7-2 3-12 3-15 0-2 0-4-1-6-7z" fill="${c.id==="macro"?"#9ca3af":hc}"/><path d="M45.5 56q4.5 2 9 0" stroke="#7f1d1d" stroke-width="1.4" fill="none"/>`;
if(a.has("mustache"))s+=`<path d="M42 54c3-3 6-2 8 0 2-2 5-3 8 0-2 2-5 2-8 1-3 1-6 1-8-1z" fill="${c.id==="tycoon"?"#3f3f46":hc}"/>`;
// hair front
const H={
 side:`<path d="M35 44C34 30 42 26 51 26S66 30 65 42C62 34 56 32 50 33S38 34 35 44Z" fill="${hc}"/><path d="M44 30q8-3 18 4" stroke="${shade(hc,.3)}" stroke-width="1" fill="none"/>`,
 short:`<path d="M35.5 43C34 29 42 26 50 26S66 29 64.5 43C63 36 60 32 50 32S37 36 35.5 43Z" fill="${hc}"/>`,
 slick:`<path d="M35 42C34 27 43 24 51 24S67 28 65 42C63 33 57 30 50 30S38 32 35 42Z" fill="${hc}"/><path d="M40 30q10-6 22 2M42 33q9-4 18 1" stroke="${shade(hc,.35)}" stroke-width=".9" fill="none"/>`,
 bob:`<path d="M35 44C35 30 42 26 50 26S65 30 65 44C60 36 54 33 46 34C42 38 38 41 35 44Z" fill="${hc}"/>`,
 bun:`<circle cx="50" cy="23" r="7" fill="${hc}"/><path d="M35.5 44C34 30 42 27 50 27S66 30 64.5 44C62 35 57 32 50 32S38 35 35.5 44Z" fill="${hc}"/>`,
 pixie:`<path d="M35 45C33 30 42 26 50 26S67 30 65 42C62 35 58 34 52 35C47 36 40 37 35 45Z" fill="${hc}"/>`,
 white:`<path d="M35 47C33 40 35 35 38 34C38 40 37 44 37.5 49ZM65 47C67 40 65 35 62 34C62 40 63 44 62.5 49Z" fill="${hc}"/><path d="M39 33C42 29 46 28 50 28S58 29 61 33C57 31 54 31 50 31S43 31 39 33Z" fill="${hc}" opacity=".9"/>`,
 gray:`<path d="M35.5 44C34 30 42 26 50 26S66 30 64.5 44C63 37 60 33 50 33S37 37 35.5 44Z" fill="${hc}"/>`,
 hood:`<path d="M30 60C28 38 38 26 50 26S72 38 70 60C68 46 62 36 50 36S32 46 30 60Z" fill="#27272a"/>`,
 hat:`<path d="M24 37c6-4 16-6 26-6s20 2 26 6c-2 2-6 3-10 3H34c-4 0-8-1-10-3z" fill="${hc}"/><path d="M36 33c0-8 6-13 14-13s14 5 14 13z" fill="${shade(hc,.08)}"/><path d="M36 31h28v3H36z" fill="#1c1917"/>`,
 tophat:`<path d="M30 33h40v3H30z" fill="#111"/><path d="M38 33V12h24v21z" fill="#111"/><path d="M38 28h24v3H38z" fill="#7f1d1d"/>`,
};
s+=H[c.hair]||"";
if(a.has("glasses"))s+=`<g fill="none" stroke="#111827" stroke-width="1.4"><circle cx="44.5" cy="46.5" r="4.6" fill="#fff" fill-opacity=".18"/><circle cx="55.5" cy="46.5" r="4.6" fill="#fff" fill-opacity=".18"/><path d="M49.1 46.5h1.8M39.9 46l-4-1M60.1 46l4-1"/></g>`;
if(a.has("shades"))s+=`<path d="M38 43h10.5l-1 5.5c-.5 2-2 3-4.5 3s-4-1-4.5-3zM51.5 43H62l-.5 5.5c-.5 2-2 3-4.5 3s-4-1-4.5-3z" fill="#05070f"/><path d="M48.5 44h3M39.5 44.5l3 4" stroke="${gl}" stroke-width=".8" opacity=".9"/>`;
if(a.has("monocle"))s+=`<circle cx="55.5" cy="46.5" r="4.8" fill="#fff" fill-opacity=".2" stroke="#d4a017" stroke-width="1.3"/><path d="M60 49q4 8 2 16" stroke="#d4a017" stroke-width=".8" fill="none"/>`;
if(a.has("visor"))s+=`<rect x="37" y="42" width="26" height="8" rx="4" fill="#0f172a"/><rect x="38.5" y="43.5" width="23" height="5" rx="2.5" fill="#22d3ee"/><rect x="40" y="44.2" width="8" height="1.4" rx=".7" fill="#ecfeff" opacity=".9"/>`;
if(a.has("headset"))s+=`<path d="M34 46C34 32 42 27 50 27S66 32 66 46" fill="none" stroke="#0f172a" stroke-width="2.4"/><rect x="31" y="43" width="5" height="9" rx="2" fill="#0f172a"/><path d="M33 52q2 8 10 9" stroke="#0f172a" stroke-width="1.4" fill="none"/><circle cx="43.5" cy="61" r="1.6" fill="#22d3ee"/>`;
if(a.has("earring"))s+=`<circle cx="35.5" cy="52" r="1.6" fill="#ffd36b"/><circle cx="64.5" cy="52" r="1.6" fill="#ffd36b"/>`;
if(a.has("crown"))s+=`<path d="M36 30l4-12 6 7 4-10 4 10 6-7 4 12z" fill="#ffd36b" stroke="#b45309" stroke-width="1"/><circle cx="50" cy="24" r="1.8" fill="#ef4444"/><circle cx="41" cy="26" r="1.3" fill="#3b82f6"/><circle cx="59" cy="26" r="1.3" fill="#22c55e"/>`;
s+=`<path d="M64.5 32c3 6 3 18-1 25" fill="none" stroke="${gl}" stroke-width="1.6" stroke-linecap="round" opacity=".9"/><path d="M84 88c2 4 3 8 4 12" fill="none" stroke="${gl}" stroke-width="2" opacity=".7"/><path d="M16 88c-2 4-3 8-4 12" fill="none" stroke="${gl}" stroke-width="1.4" opacity=".4"/>`;
if(T>=3)s+=`<path d="M0 96H100V100H0Z" fill="#ffd36b" opacity="${T===4?.9:.6}"/>`;
s+=`<rect width="100" height="100" fill="url(#${id}v)"/></g>`;return s}
if(typeof module!=="undefined")module.exports={P,portrait};
