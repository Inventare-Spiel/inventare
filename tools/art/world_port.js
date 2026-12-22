// Welthafen auf dem Festland gegenüber der Insel (offen ab Liga Legendär): Segler, Kontorhaus, Speicher, Markt.
// Liegt an der Küste unten rechts bei gy = 13, Lage und viewBox stehen auch in lib/widgets/island.dart (IslandView.worldPortRect).
const { P, isoBox, shade } = require("./island.js");
const GX0 = 15.1, GY0 = 13, VB = [145, 545, 280, 202];
const f=n=>+n.toFixed(2);const q=(x,y,z=0)=>{const p=P(x,y);return f(p[0])+' '+f(p[1]-z)};
const box=(x0,y0,x1,y1,z0,z1,c,top)=>isoBox(x0,y0,x1,y1,z0,z1,c,top||shade(c,.18),shade(c,-.2));
const poly=(pts,c,o='')=>`<path d="M${pts.map(p=>q(...p)).join('L')}Z" fill="${c}" ${o}/>`;
// Fenster/Türen auf der linken (gy=y) und rechten (gx=x) Wand
const winL=(x,y,z,w,h,c)=>poly([[x,y,z],[x+w,y,z],[x+w,y,z+h],[x,y,z+h]],c,'stroke="#f7f1e3" stroke-width=".35"');
const winR=(x,y,z,w,h,c)=>poly([[x,y,z],[x,y-w,z],[x,y-w,z+h],[x,y,z+h]],c,'stroke="#e6dcc6" stroke-width=".35"');
const coin=(x,y,r)=>`<circle cx="${f(x)}" cy="${f(y)}" r="${r}" fill="#ffd45e" stroke="#a86b09" stroke-width="${f(r*.16)}"/><circle cx="${f(x)}" cy="${f(y)}" r="${f(r*.68)}" fill="none" stroke="#c8901a" stroke-width="${f(r*.1)}"/><path d="M${f(x-r*.38)} ${f(y+r*.32)}h${f(r*.76)}M${f(x-r*.24)} ${f(y+r*.25)}v${f(-r*.4)}M${f(x)} ${f(y+r*.25)}v${f(-r*.4)}M${f(x+r*.24)} ${f(y+r*.25)}v${f(-r*.4)}M${f(x-r*.42)} ${f(y-r*.18)}L${f(x)} ${f(y-r*.46)}L${f(x+r*.42)} ${f(y-r*.18)}Z" fill="none" stroke="#8a5200" stroke-width="${f(r*.12)}"/>`;
// Backstein-Kontorhaus mit Treppengiebel nach links vorne (Wand gy = y1)
function kontor(x0,y0,x1,y1,z,h,c,o={}){
  const w=x1-x0,mx=(x0+x1)/2,H=w*20*1.25,t='#f1e6cf';let s=box(x0,y0,x1,y1,z,z+h,c);
  // Satteldach, First entlang gy
  s+=poly([[x1+.03,y1,z+h],[x1+.03,y0,z+h],[mx,y0,z+h+H],[mx,y1,z+h+H]],o.roof||'#4a5a63');
  for(let k=1;k<5;k++){const a=k/5,X=x1+(mx-x1)*a,Z=z+h+H*a;s+=`<path d="M${q(X,y1,Z)}L${q(X,y0,Z)}" stroke="#000" stroke-width=".35" opacity=".18"/>`}
  // Treppengiebel
  const n=4,pts=[[x0,y1,z+h]];for(let i=0;i<n;i++){const X=x0+(w/2)*(i/n),Z=z+h+(H+3)*((i+1)/n);pts.push([X,y1,Z]);pts.push([x0+(w/2)*((i+1)/n)*(i==n-1?.82:1),y1,Z])}
  const R=pts.slice().reverse().map(p=>[x0+x1-p[0],y1,p[2]]);
  s+=poly([...pts,...R],c,`stroke="${t}" stroke-width=".8" stroke-linejoin="round"`);
  // Sandsteinbänder
  for(let k=1;k<=Math.floor(h/9);k++)s+=`<path d="M${q(x0,y1,z+k*9)}L${q(x1,y1,z+k*9)}L${q(x1,y0,z+k*9)}" stroke="${t}" stroke-width=".55" fill="none" opacity=".85"/>`;
  const rows=Math.floor(h/9),cols=o.cols||3;
  for(let r=0;r<rows;r++){for(let i=0;i<cols;i++){const g=w/cols;if(r==0&&i==1&&o.door!==0){s+=winL(x0+g*i+g*.12,y1,z,g*.76,7,'#4a2a16');continue}s+=winL(x0+g*i+g*.24,y1,z+r*9+2.4,g*.52,4.6,(i+r)%3?'#ffe6a0':'#7fb2d6')}
    const L=y1-y0,m=Math.max(2,Math.round(L/.3));for(let i=0;i<m;i++)s+=winR(x1,y1-L/m*(i+.25),z+r*9+2.4,L/m*.5,4.4,(i*2+r)%3?'#7fa9c9':'#ffd98a')}
  s+=winL(mx-w*.09,y1,z+h+2.5,w*.18,5,'#ffe6a0');
  return s}
function stall(x,y,z,c){let s=box(x,y,x+.42,y+.3,z,z+3.2,'#a9743f');for(const [a,b] of [[0,.3],[.42,.3],[.42,0]])s+=`<path d="M${q(x+a,y+b,z)}L${q(x+a,y+b,z+9)}" stroke="#6b4726" stroke-width=".7"/>`;
  const G=['#e2574c','#f2a93b','#7bb661','#8f6bd1'];for(let i=0;i<4;i++){const p=P(x+.06+i*.1,y+.18);s+=`<circle cx="${f(p[0])}" cy="${f(p[1]-z-4)}" r="1" fill="${G[i]}"/>`}
  for(let i=0;i<5;i++){const a=i/5*.54-.06,b=(i+1)/5*.54-.06;s+=poly([[x+a,y-.02,z+11.5],[x+b,y-.02,z+11.5],[x+b,y+.4,z+8.2],[x+a,y+.4,z+8.2]],i%2?'#fff8ea':c)}
  return s+poly([[x+.48,y+.4,z+8.2],[x+.48,y-.02,z+11.5],[x+.48,y-.02,z+9.8],[x+.48,y+.4,z+6.8]],shade(c,-.3))}
const crate=(x,y,z,s=.17,c='#b98247')=>box(x,y,x+s,y+s,z,z+s*20,c)+`<path d="M${q(x,y+s,z)}L${q(x+s,y+s,z+s*20)}M${q(x+s,y+s,z)}L${q(x+s,y,z+s*20)}" stroke="#7a4f27" stroke-width=".4"/>`;
const barrel=(x,y,z)=>{const p=P(x,y);return `<g transform="translate(${f(p[0])} ${f(p[1]-z)})"><path d="M-1.8 0Q-2.6-2.4-1.8-5H1.8Q2.6-2.4 1.8 0Q0 1-1.8 0Z" fill="#8a5a2f"/><ellipse cy="-5" rx="1.8" ry=".8" fill="#b9874f"/><path d="M-2.2-1.4Q0-.4 2.2-1.4M-2.2-3.5Q0-2.5 2.2-3.5" stroke="#3f2b18" stroke-width=".5" fill="none"/></g>`};
const lamp=(x,y,z)=>{const p=P(x,y);return `<g transform="translate(${f(p[0])} ${f(p[1]-z)})"><path d="M0 0V-13" stroke="#26313f" stroke-width=".9"/><circle cy="-14.4" r="4" fill="#ffe9a8" opacity=".3"/><path d="M-1.4-13h2.8l.5-3h-3.8z" fill="#ffe08a" stroke="#26313f" stroke-width=".4"/><path d="M-2.2-16L0-18L2.2-16Z" fill="#26313f"/></g>`};
const man=(x,y,z,c)=>{const p=P(x,y);return `<g transform="translate(${f(p[0])} ${f(p[1]-z)}) scale(1.15)"><ellipse rx="1.7" ry=".7" fill="#0b1220" opacity=".2"/><path d="M-.6 0V-2.2M.6 0V-2.2" stroke="#334155" stroke-width=".8"/><path d="M-1.2-5H1.2L1-1.9H-1Z" fill="${c}"/><circle cy="-6.2" r="1.15" fill="#f1c7a5"/></g>`};
// Handelssegler, Rumpf entlang gy (Bug bei großem gy)
function ship(cx,y0,y1){const w=.34,L=y1-y0;let s='';
  const D=[[cx-w,y0+.12],[cx-w*.96,y0+L*.62],[cx,y1],[cx+w*.96,y0+L*.62],[cx+w,y0+.12],[cx+w*.6,y0],[cx-w*.6,y0]];
  s+=poly(D.map(([x,y])=>[x+(x-cx)*.5,y+.05,-3]),'#dff6fb','opacity=".55"');
  const dz=[7,7,10,7,8.5,9,9],top=D.map((p,i)=>[p[0],p[1],dz[i]]),bot=D.map(p=>[cx+(p[0]-cx)*.72,y0+(p[1]-y0)*.93+.05,-2]);
  for(let i=0;i<7;i++){const j=(i+1)%7;const side=[0,1,1,1,1,0,0][i];const c=i==1?'#8d5530':i==2||i==3||i==4?'#6d3f22':'#57311a';if(side)s+=poly([top[i],top[j],bot[j],bot[i]],c)}
  for(let i of [1,2,3]){const j=i+1,mid=(a,b,k)=>[0,1,2].map(n=>a[n]+(b[n]-a[n])*k);s+=`<path d="M${q(...mid(top[i],bot[i],.3))}L${q(...mid(top[j],bot[j],.3))}" stroke="#f0c14b" stroke-width="1"/>`}
  s+=poly(top,'#c99a62','stroke="#4a2a16" stroke-width=".9" stroke-linejoin="round"');
  s+=box(cx-w*.62,y0+.08,cx+w*.62,y0+.5,8,15,'#9a6238','#d6aa74')+winL(cx-.14,y0+.5,10,.1,3,'#ffe6a0')+winL(cx+.05,y0+.5,10,.1,3,'#ffe6a0');
  s+=crate(cx-.12,y0+L*.4,7.5,.16)+crate(cx+.02,y0+L*.43,7.5,.13,'#caa04f');
  // Masten mit bauchigen Segeln
  for(const [k,h,ww,big] of [[.3,58,.62,1],[.66,46,.5,0]]){const y=y0+L*k,a=P(cx,y);s+=`<path d="M${f(a[0])} ${f(a[1]-7)}V${f(a[1]-h)}" stroke="#5b3a1f" stroke-width="1.5"/>`;
    const sail=(z0,z1,w0,w1)=>{const A=P(cx-w1,y+.02),B=P(cx+w1,y+.02),C=P(cx+w0,y+.02),E=P(cx-w0,y+.02);const mx=(C[0]+E[0])/2-6,my=(C[1]+E[1])/2-z0+5;
      return `<path d="M${f(A[0])} ${f(A[1]-z1)}L${f(B[0])} ${f(B[1]-z1)}Q${f((B[0]+C[0])/2-5)} ${f((B[1]-z1+C[1]-z0)/2+2)} ${f(C[0])} ${f(C[1]-z0)}Q${f(mx)} ${f(my-3)} ${f(E[0])} ${f(E[1]-z0)}Q${f((A[0]+E[0])/2-6)} ${f((A[1]-z1+E[1]-z0)/2+2)} ${f(A[0])} ${f(A[1]-z1)}Z" fill="#fbf3de" stroke="#cdbb91" stroke-width=".6"/><path d="M${f(A[0])} ${f(A[1]-z1)}L${f(B[0])} ${f(B[1]-z1)}" stroke="#5b3a1f" stroke-width="1.3" stroke-linecap="round"/>`};
    s+=sail(big?20:18,big?40:33,ww,ww*.88)+sail(big?42:35,big?53:42,ww*.72,ww*.55);
    if(big){s+=coin(a[0]-4.5,a[1]-30,6.2);s+=`<path d="M${f(a[0])} ${f(a[1]-h)}q5-2.4 9 0t8-1v5q-4 2-8 1t-9 0z" fill="#b91c3c"/>`}
    else s+=`<path d="M${f(a[0])} ${f(a[1]-h)}q4-2 7 0t5-1v3.6q-3 1.4-5 .8t-7 0z" fill="#e9bd52"/>`}
  const bow=P(cx,y1);s+=`<path d="M${f(bow[0])} ${f(bow[1]-10)}L${f(bow[0]-11)} ${f(bow[1]-13)}" stroke="#5b3a1f" stroke-width="1.2"/>`;
  return s}
// Kaimauer mit allem darauf. open = false: noch nicht freigeschaltet, nur der leere Kai mit Kran, Kisten und Schloss.
function quay(gy,gx,open){const Z=5,X=a=>gx+a,Y=b=>gy+b;let s='';
  // Wasserkante, Kaimauer aus Naturstein
  s+=poly([[X(-.3),Y(-2.1),-6],[X(0),Y(-2.1),-6],[X(0),Y(2.15),-6],[X(-.3),Y(2.3),-6]],'#c4f3f2','opacity=".6"');
  s+=box(X(-.1),Y(-1.95),X(2.2),Y(2.15),-6,Z,'#a8998a','#d9cbb2');
  for(let k=0;k<12;k++)s+=`<path d="M${q(X(-.1)+k*.19+.05,Y(2.15),Z-(k%2?4:7))}l0 3.6" stroke="#756758" stroke-width=".5"/>`;
  s+=`<path d="M${q(X(-.1),Y(2.15),Z-3.6)}L${q(X(2.2),Y(2.15),Z-3.6)}M${q(X(-.1),Y(2.15),Z-7.2)}L${q(X(2.2),Y(2.15),Z-7.2)}" stroke="#756758" stroke-width=".5"/>`;
  for(let i=0;i<=11;i++)s+=`<path d="M${q(X(-.1+i*.2),Y(-1.95),Z)}L${q(X(-.1+i*.2),Y(2.15),Z)}" stroke="#b9a888" stroke-width=".3"/>`;
  for(let i=0;i<=20;i++)s+=`<path d="M${q(X(-.1),Y(-1.95+i*.2),Z)}L${q(X(2.2),Y(-1.95+i*.2),Z)}" stroke="#b9a888" stroke-width=".3"/>`;
  s+=`<path d="M${q(X(-.04),Y(-1.95),Z)}L${q(X(-.04),Y(2.12),Z)}" stroke="#f3ead6" stroke-width="1.8"/>`;
  // Windrose mit Münze im Pflaster
  if(open){const p=P(X(.85),Y(.95));s+=`<g transform="translate(${f(p[0])} ${f(p[1]-Z)}) scale(1 .5)"><circle r="16" fill="#c9b48e"/><path d="M0-15L3-3L15 0L3 3L0 15L-3 3L-15 0L-3-3Z" fill="#8b6b43"/>${coin(0,0,6)}</g>`}
  if(open){
  // Kontorhaus mit Uhrturm hinten, Speicher daneben
  s+=box(X(1.05),Y(-1.88),X(1.4),Y(-1.53),Z,Z+62,'#a4492f')+(()=>{const x0=X(1.0),x1=X(1.45),y0=Y(-1.93),y1=Y(-1.48),a=q(X(1.225),Y(-1.705),Z+86);return box(x0,y0,x1,y1,Z+62,Z+64.5,'#f1e6cf')+`<path d="M${q(x0,y1,Z+64.5)}L${q(x1,y1,Z+64.5)}L${a}Z" fill="#4f9d8a"/><path d="M${q(x1,y1,Z+64.5)}L${q(x1,y0,Z+64.5)}L${a}Z" fill="#377566"/>`})();
  {const p=P(X(1.225),Y(-1.53));s+=`<circle cx="${f(p[0])}" cy="${f(p[1]-Z-53)}" r="4.6" fill="#fffaf0" stroke="#d4ae4d" stroke-width="1"/><path d="M${f(p[0])} ${f(p[1]-Z-53)}v-3M${f(p[0])} ${f(p[1]-Z-53)}l2 1" stroke="#26313f" stroke-width=".7"/>`}
  s+=kontor(X(.95),Y(-1.55),X(2.05),Y(-.55),Z,36,'#b4553a',{cols:5,roof:'#46606a'});
  {const p=P(X(1.5),Y(-.55));s+=coin(p[0],p[1]-Z-49,5.6)}
  }
  // Marktstände, Waren, Kran, Leute
  if(open)s+=kontor(X(1.5),Y(-.12),X(2.08),Y(.5),Z,18,'#d9a35b',{cols:3,roof:'#7a3b2a'});
    {const x=X(.1),y=Y(-1.0);s+=box(x,y,x+.3,y+.3,Z,Z+12,'#7a5230')+box(x+.1,y+.1,x+.2,y+.2,Z+12,Z+34,'#8a5f38')+`<path d="M${q(x+.15,y+.15,Z+33)}L${q(x-.75,y+.15,Z+38)}M${q(x+.15,y+.15,Z+22)}L${q(x-.35,y+.15,Z+35.5)}" stroke="#6b4726" stroke-width="1.8" stroke-linecap="round"/><path d="M${q(x-.7,y+.15,Z+38)}V${f(P(x-.7,y+.15)[1]-Z-18)}" stroke="#333" stroke-width=".5"/>`+(()=>{const p=P(x-.7,y+.15);return `<rect x="${f(p[0]-3)}" y="${f(p[1]-Z-18)}" width="6" height="5" fill="#c08a4c" stroke="#7a4f27" stroke-width=".5"/>`})()}
  if(open)s+=stall(X(.42),Y(-.45),Z,'#c0392b');
  s+=crate(X(.18),Y(.35),Z)+crate(X(.38),Y(.33),Z,.2,'#c99655')+crate(X(.22),Y(.36),Z+3.4,.14,'#a9743f')+barrel(X(.2),Y(.72),Z)+barrel(X(.32),Y(.8),Z);
  if(open){s+=stall(X(1.45),Y(.85),Z,'#2563a8')+stall(X(1.45),Y(1.45),Z,'#c0392b')+stall(X(.75),Y(1.6),Z,'#2f8a5b');
  s+=man(X(1.25),Y(.6),Z,'#1d4ed8')+man(X(1.3),Y(1.2),Z,'#dc2626')+man(X(.5),Y(1.35),Z,'#f59e0b')+man(X(.62),Y(.35),Z,'#7c3aed')+man(X(.92),Y(-.2),Z,'#0f766e');}
  s+=lamp(X(.05),Y(-.05),Z)+lamp(X(.05),Y(1.1),Z)+lamp(X(.08),Y(2.0),Z)+lamp(X(2.1),Y(2.0),Z);
  if(!open){const p=P(X(1.2),Y(.1)),x=p[0],y=p[1]-Z;s+=`<ellipse cx="${f(x)}" cy="${f(y)}" rx="20" ry="9" fill="#0b1220" opacity=".18"/><path d="M${f(x-8)} ${f(y-20)}v-8a8 8 0 0 1 16 0v8" fill="none" stroke="#5b6470" stroke-width="4"/><rect x="${f(x-13)}" y="${f(y-21)}" width="26" height="21" rx="4" fill="#e9bd52" stroke="#8a5200" stroke-width="1.2"/><circle cx="${f(x)}" cy="${f(y-12)}" r="2.8" fill="#5b3a1f"/><rect x="${f(x-1.2)}" y="${f(y-11)}" width="2.4" height="6" fill="#5b3a1f"/>`}
  return s}
// Geschlossen: alles in Grautönen wie die anderen gesperrten Gebäude, nur das Wasser an der Kante bleibt blau
const grey = s => s.replace(/#([0-9a-f]{6}|[0-9a-f]{3})\b/gi, (h, c) => {
  if (h === "#c4f3f2") return h;
  const [r, g, b] = (c.length === 3 ? [...c].map(x => x + x) : c.match(/../g)).map(x => parseInt(x, 16));
  const v = Math.round(.3 * r + .5 * g + .1 * b).toString(16).padStart(2, "0");
  return "#" + v + v + v;
});
const worldPort = open => `<svg xmlns="http://www.w3.org/2000/svg" viewBox="${VB.join(" ")}" width="${VB[2]}" height="${VB[3]}">${open ? ship(GX0 - .65, GY0 - 1.2, GY0 + 1.7) : ""}${open ? quay(GY0, GX0, true) : grey(quay(GY0, GX0, false))}</svg>`;
module.exports = { worldPort, VB };
