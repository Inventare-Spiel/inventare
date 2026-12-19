// Rang-Abzeichen für die Titel-Leiter (eigene Zeichnung), viewBox 0 0 40 40.
const TT=[
 {id:"newcomer",de:"Einsteiger",en:"Newcomer",m:"silver",c:["#7b8494","#3f4652"],e:"#a9b1bd",tc:"#ffffff"},
 {id:"saver",de:"Sparer",en:"Saver",m:"silver",c:["#6b7f99","#334155"],e:"#9fb0c6",tc:"#ffffff"},
 {id:"investor",de:"Anleger",en:"Investor",m:"champ",c:["#a8733f","#5c3a1a"],e:"#e0b07a",tc:"#fff7ec"},
 {id:"strategist",de:"Stratege",en:"Strategist",m:"champ",c:["#bf6a33","#6b2f10"],e:"#f0a46a",tc:"#fff4ea"},
 {id:"pro",de:"Portfolio-Profi",en:"Portfolio Pro",m:"steel",c:["#e2e7ee","#8f99a8"],e:"#ffffff",tc:"#1f2937"},
 {id:"expert",de:"Marktkenner",en:"Market Expert",m:"silver",c:["#3576d8","#163a7a"],e:"#9cc4ff",tc:"#ffffff"},
 {id:"manager",de:"Fondsmanager",en:"Fund Manager",m:"gold",c:["#2346a8","#0b1a4a"],e:"#e9bd52",tc:"#ffffff"},
 {id:"ace",de:"Börsen-Ass",en:"Market Ace",m:"gold",c:["#7a3ae0","#36106f"],e:"#e9bd52",tc:"#ffffff"},
 {id:"titan",de:"Wall-Street-Titan",en:"Wall Street Titan",m:"sapph",c:["#f4c95a","#a86b09"],e:"#fff6c2",tc:"#2a1a00"},
 {id:"oracle",de:"Orakel der Märkte",en:"Oracle of the Markets",m:"legend",c:["#e2a628","#9f1239"],e:"#fff3b0",tc:"#ffffff"},
];
const IM={champ:["#fffaf0","#f3e3c3","#b89a6a","#4a3a20"],steel:["#e5e7eb","#6b7280","#1f2937","#0b0f17"],bronze:["#ffe0bd","#c98545","#7a4113","#3d1f08"],silver:["#ffffff","#cfd5de","#7b8494","#2f3540"],gold:["#fff6c2","#f2c14e","#a86b09","#4a2c00"],sapph:["#e6efff","#8fb3ff","#2f5bd3","#0f1f55"],legend:["#fff6c2","#ffc94d","#c2410c","#4a1400"]};
function insignia(i,u){const t=TT[i],M=IM[t.m],g="ti"+u;
let d=`<defs><linearGradient id="${g}m" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${M[0]}"/><stop offset=".45" stop-color="${M[1]}"/><stop offset="1" stop-color="${M[2]}"/></linearGradient><linearGradient id="${g}e" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#1f2637"/><stop offset="1" stop-color="#0a0d14"/></linearGradient></defs>`;
const st=`stroke="${M[3]}" stroke-width=".8" stroke-linejoin="round"`;
const chev=y=>`<path d="M8 ${y}L20 ${y+7}L32 ${y}V${y+5}L20 ${y+12}L8 ${y+5}Z" fill="url(#${g}m)" ${st}/>`;
const star=(x,y,r)=>{let p="";for(let k=0;k<10;k++){const a=-Math.PI/2+k*Math.PI/5,rr=k%2?r*.45:r;p+=(k?"L":"M")+(x+Math.cos(a)*rr).toFixed(2)+" "+(y+Math.sin(a)*rr).toFixed(2)}return`<path d="${p}Z" fill="url(#${g}m)" ${st}/>`};
const shield=`<path d="M8 6H32V20C32 28 26 33 20 36C14 33 8 28 8 20Z" fill="url(#${g}e)" stroke="url(#${g}m)" stroke-width="2.4"/>`;
const laurel=(n)=>{let o="";for(const s of[-1,1])for(let k=0;k<n;k++){const a=Math.PI/2+s*(0.5+k*0.42),x=20+Math.cos(a)*15,y=21+Math.sin(a)*15,r=a*180/Math.PI-s*30;o+=`<ellipse cx="${x.toFixed(1)}" cy="${y.toFixed(1)}" rx="1.9" ry="4" transform="rotate(${r.toFixed(0)} ${x.toFixed(1)} ${y.toFixed(1)})" fill="url(#${g}m)" stroke="${M[3]}" stroke-width=".5"/>`}return o};
const wing=s=>`<path d="M${20+s*6} 22C${20+s*12} 14 ${20+s*17} 12 ${20+s*19} 8C${20+s*19} 16 ${20+s*16} 22 ${20+s*10} 27Z" fill="url(#${g}m)" ${st}/><path d="M${20+s*9} 20C${20+s*13} 17 ${20+s*15} 15 ${20+s*17} 12" stroke="${M[3]}" stroke-width=".6" fill="none"/>`;
const gem=(x,y,r,c)=>`<circle cx="${x}" cy="${y}" r="${r}" fill="${c}" stroke="${M[3]}" stroke-width=".6"/><circle cx="${x-r*.35}" cy="${y-r*.35}" r="${r*.35}" fill="#fff" opacity=".8"/>`;
const crown=(y)=>`<path d="M9 ${y+12}L7 ${y}L14 ${y+6}L20 ${y-3}L26 ${y+6}L33 ${y}L31 ${y+12}Z" fill="url(#${g}m)" ${st}/><path d="M9 ${y+12}H31V${y+15}H9Z" fill="url(#${g}m)" ${st}/>`;
let s="";
switch(i){
case 0:s=chev(15);break;
case 1:s=chev(10)+chev(20);break;
case 2:s=chev(5)+chev(14)+chev(23);break;
case 3:s=shield+star(20,19,7);break;
case 4:s=shield+star(15,18,5)+star(25,18,5)+chev(24).replace(/M8 24L20 31L32 24V29L20 36L8 29Z/,"M13 26L20 30L27 26V28.5L20 32.5L13 28.5Z");break;
case 5:s=laurel(4)+shield.replace('stroke-width="2.4"','stroke-width="2.2"')+star(20,15,5.5)+`<path d="M13 23L20 27L27 23V26L20 30L13 26Z" fill="url(#${g}m)" ${st}/>`;break;
case 6:s=laurel(5)+star(20,20,11)+gem(20,20,2.2,"#dc2626");break;
case 7:s=wing(-1)+wing(1)+star(20,19,9)+gem(20,19,2,"#2563eb");break;
case 8:s=wing(-1)+wing(1)+crown(12)+gem(20,9,1.8,"#60a5fa")+gem(13,22,1.3,"#ef4444")+gem(27,22,1.3,"#22c55e");break;
case 9:s=`<g opacity=".55">${Array.from({length:12},(_,k)=>{const a=k/12*Math.PI*2;return`<path d="M20 20L${(20+Math.cos(a)*19).toFixed(1)} ${(20+Math.sin(a)*19).toFixed(1)}L${(20+Math.cos(a+.18)*19).toFixed(1)} ${(20+Math.sin(a+.18)*19).toFixed(1)}Z" fill="${M[1]}"/>`}).join("")}</g>`+wing(-1)+wing(1)+crown(11)+gem(20,8,2.2,"#a855f7")+gem(13,21,1.4,"#ef4444")+gem(27,21,1.4,"#22c55e")+`<path d="M15 30L20 37L25 30Z" fill="url(#${g}m)" ${st}/>`+gem(20,31.6,1.3,"#ef4444");break;}
return d+s}
if(typeof module!=="undefined")module.exports={TT,insignia};
