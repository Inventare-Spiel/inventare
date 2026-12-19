const {P,portrait}=require("./portraits.js");const {F,frame,clipFor}=require("./frames.js");
let h="<html><body style=\"background:#161b22;display:flex;flex-wrap:wrap;gap:6px;padding:10px;font:12px Arial;color:#ddd\">";
F.forEach((f,i)=>{const c=clipFor(f.id);const cp=c?`<clipPath id="c${i}"><path d="${c}"/></clipPath>`:"";
h+=`<div style="text-align:center;width:140px"><svg width="130" height="139" viewBox="-20 -20 140 150"><defs>${cp}</defs><g transform="translate(8 8) scale(.84)" ${c?`clip-path="url(#c${i})"`:""}>${portrait(P[i%12],i,1)}</g>${frame(f.id,i,"de")}</svg><br>${f.de}</div>`});
require("fs").writeFileSync("f.html",h+"</body></html>");
