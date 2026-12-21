const fs=require("fs");const {P,portrait}=require("./portraits.js");const {F,frame}=require("./frames.js");
const A="/home/user/inventare/assets/";
P.forEach(c=>fs.writeFileSync(A+"portraits/"+c.id+".svg",`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">${portrait(c,0,1)}</svg>`));
F.forEach(f=>["de","en"].forEach(l=>fs.writeFileSync(A+`frames/${f.id}_${l}.svg`,`<svg xmlns="http://www.w3.org/2000/svg" viewBox="-31 -31 162 172">${frame(f.id,0,l)}</svg>`)));
console.log(P.length,F.length);
