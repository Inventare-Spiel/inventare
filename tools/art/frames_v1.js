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
];
const MAT={
 bronze:["#ffd9a8","#c27a3a","#7a4113","#4a2508"],
 silver:["#ffffff","#c7cdd6","#7b8494","#3b4250"],
 gold:["#fff6c2","#f2c14e","#a86b09","#5a3500"],
 ice:["#ffffff","#bfe6ff","#5aa9e6","#1e3a8a"],
 steel:["#e5e7eb","#9ca3af","#4b5563","#111827"],
 sapph:["#f1f5ff","#b9c8e8","#6676a0","#1e2a4a"],
};
function frame(id,u,lang){const g="f"+u,de=lang!=="en";
if(id==="plain")return`<rect x="6" y="6" width="88" height="88" rx="14" fill="none" stroke="#64748b" stroke-width="3"/>`;
const m={bronze:"bronze",silver:"silver",bull:"gold",gold:"gold",winter:"ice",bell:"gold",veteran:"steel",diamond:"sapph",legend:"gold"}[id],M=MAT[m];
let d=`<linearGradient id="${g}m" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="${M[0]}"/><stop offset=".3" stop-color="${M[1]}"/><stop offset=".55" stop-color="${M[2]}"/><stop offset=".75" stop-color="${M[1]}"/><stop offset="1" stop-color="${M[2]}"/></linearGradient><linearGradient id="${g}v" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${M[0]}"/><stop offset=".5" stop-color="${M[1]}"/><stop offset="1" stop-color="${M[2]}"/></linearGradient>`;
const gemC={bronze:"#ef4444",silver:"#3b82f6",bull:"#22c55e",gold:"#dc2626",winter:"#e0f2fe",bell:"#f59e0b",veteran:"#ef4444",diamond:"#60a5fa",legend:"#a855f7"}[id];
const gem=(x,y,r,c)=>`<circle cx="${x}" cy="${y}" r="${r+2.2}" fill="url(#${g}m)" stroke="${M[3]}" stroke-width=".8"/><circle cx="${x}" cy="${y}" r="${r}" fill="${c}"/><circle cx="${x}" cy="${y}" r="${r}" fill="url(#${g}gs)"/><ellipse cx="${x-r*.35}" cy="${y-r*.4}" rx="${r*.38}" ry="${r*.25}" fill="#fff" opacity=".85"/>`;
d+=`<radialGradient id="${g}gs" cx=".35" cy=".3" r=".8"><stop offset="0" stop-color="#fff" stop-opacity=".5"/><stop offset=".5" stop-color="#fff" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity=".45"/></radialGradient>`;
const dia=(x,y,w,h,c)=>`<path d="M${x} ${y-h}L${x+w} ${y}L${x} ${y+h}L${x-w} ${y}Z" fill="url(#${g}m)" stroke="${M[3]}" stroke-width=".8"/><path d="M${x} ${y-h+3}L${x+w-3} ${y}L${x} ${y+h-3}L${x-w+3} ${y}Z" fill="${c}"/><path d="M${x} ${y-h+3}L${x+w-3} ${y}L${x} ${y}Z" fill="#fff" opacity=".45"/>`;
// Grundrahmen: Fase an den Ecken, doppelte Kante, Glanzlinie
const ch=9,o=2,i=98;const outer=`M${o+ch} ${o}H${i-ch}L${i} ${o+ch}V${i-ch}L${i-ch} ${i}H${o+ch}L${o} ${i-ch}V${o+ch}Z`;
const inner=`M${8+5} 8H${92-5}L92 ${8+5}V${92-5}L${92-5} 92H${8+5}L8 ${92-5}V${8+5}Z`;
let s=`<path d="${outer} ${inner}" fill-rule="evenodd" fill="url(#${g}m)" stroke="${M[3]}" stroke-width="1"/><path d="${inner}" fill="none" stroke="${M[0]}" stroke-opacity=".7" stroke-width=".8"/><path d="M${o+ch+2} ${o+2}H${i-ch-2}" stroke="#fff" stroke-opacity=".6" stroke-width="1"/>`;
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
const rays=(c,op)=>`<g class="fspin" opacity="${op}">${Array.from({length:28},(_,k)=>{const a=k/28*Math.PI*2,b=a+.06;return`<path d="M50 50L${50+Math.cos(a)*78} ${50+Math.sin(a)*78}L${50+Math.cos(b)*78} ${50+Math.sin(b)*78}Z" fill="${c}" opacity="${k%2?.45:1}"/>`}).join("")}</g>`;
let pre="",post="";
switch(id){
case"bronze":post=gem(1,50,3.4,gemC)+gem(99,50,3.4,gemC);break;
case"silver":post=corners()+gem(1,50,3.6,gemC)+gem(99,50,3.6,gemC)+crest(gemC)+wingsB();break;
case"bull":pre=`<path d="M18 6C2 4-8-8-6-20C0-8 10-4 24 -2Z" fill="url(#${g}m)" stroke="${M[3]}"/><path d="M82 6C98 4 108-8 106-20C100-8 90-4 76 -2Z" fill="url(#${g}m)" stroke="${M[3]}"/>`;post=sideArcs()+gem(1,50,3.6,gemC)+gem(99,50,3.6,gemC)+dia(50,0,6,8,gemC)+plate(de?"5× SIEG":"5× WIN","#064e3b","#a7f3d0");break;
case"gold":pre=rays("#ffd36b",.28);post=corners()+sideArcs()+gem(1,50,4,gemC)+gem(99,50,4,gemC)+crest(gemC)+wingsB()+gem(50,102,3,gemC);break;
case"winter":pre=Array.from({length:8},(_,k)=>{const x=[10,30,70,90,-6,106,-6,106][k],y=[-8,-12,-12,-8,30,30,70,70][k];return`<path d="M${x} ${y}l3 8-3 8-3-8z" fill="#e0f2fe" stroke="#5aa9e6" stroke-width=".6"/>`}).join("");post=corners()+gem(1,50,3.6,"#bfe6ff")+gem(99,50,3.6,"#bfe6ff")+`<g transform="translate(50 -4)" stroke="#fff" stroke-width="1.8" stroke-linecap="round">${[0,60,120].map(r=>`<path transform="rotate(${r})" d="M0-9V9M-3-6l3 3 3-3M-3 6l3-3 3 3"/>`).join("")}</g>`+plate("WINTER 2026","#1e3a8a","#e0f2fe");break;
case"bell":post=corners()+gem(1,50,3.6,gemC)+gem(99,50,3.6,gemC)+`<g transform="translate(50 -6)"><path d="M-10 6a10 10 0 0 1 20 0v6l4 5h-28l4-5z" fill="url(#${g}m)" stroke="${M[3]}"/><circle cy="19" r="2.6" fill="${M[3]}"/><path d="M-17 3l-5-3M17 3l5-3M-18 11h-6M18 11h6" stroke="#ffd36b" stroke-width="1.8" stroke-linecap="round"/></g>`+wingsB();break;
case"veteran":d+=`<pattern id="${g}h" width="6" height="6" patternUnits="userSpaceOnUse" patternTransform="rotate(45)"><rect width="3" height="6" fill="#ef4444"/><rect x="3" width="3" height="6" fill="#111"/></pattern>`;pre=`<g stroke="url(#${g}v)" stroke-width="3.4" stroke-linecap="round"><path d="M-8-8L16 16M108-8L84 16"/></g><path d="M-12-12l9 2-2 9zM112-12l-9 2 2 9z" fill="#e5e7eb"/>`;post=Array.from({length:8},(_,k)=>{const pts=[[5,26],[5,74],[95,26],[95,74],[26,5],[74,5],[26,95],[74,95]][k];return`<circle cx="${pts[0]}" cy="${pts[1]}" r="1.6" fill="#e5e7eb" stroke="#111" stroke-width=".4"/>`}).join("")+`<path d="M50-12l11 5v9c0 7-5 12-11 15-6-3-11-8-11-15v-9z" fill="#374151" stroke="#d1d5db"/><path d="M44-1l5 5 8-9" fill="none" stroke="#ef4444" stroke-width="2.2"/>`+`<path d="M22 100h56l5 6-5 6H22l-5-6z" fill="url(#${g}h)" stroke="#111"/><rect x="31" y="102" width="38" height="8" rx="1.5" fill="#111"/><text x="50" y="108.4" text-anchor="middle" font-family="Inter Tight,Arial" font-weight="800" font-size="6.4" fill="#f3f4f6">VETERAN</text>`;break;
case"diamond":pre=rays("#93c5fd",.25)+bigWing(1,6)+bigWing(-1,6);post=corners()+sideArcs()+gem(1,50,4,gemC)+gem(99,50,4,gemC)+dia(50,-6,8,11,"#93c5fd")+wingsB()+gem(50,102,3,gemC);break;
case"legend":pre=rays("#ffd36b",.5)+bigWing(1,7)+bigWing(-1,7);post=corners()+sideArcs()+gem(1,50,4.4,"#dc2626")+gem(99,50,4.4,"#dc2626")+`<path d="M30 4l5-16 8 9 7-14 7 14 8-9 5 16z" fill="url(#${g}m)" stroke="${M[3]}"/>`+gem(50,-10,2.6,"#a855f7")+gem(38,-1,1.8,"#3b82f6")+gem(62,-1,1.8,"#22c55e")+plate(de?"LEGENDÄR":"LEGENDARY","#4c1d95","#fff3b0");break;}
return`<defs>${d}</defs>${pre}${s}${post}`}
if(typeof module!=="undefined")module.exports={F,frame};
