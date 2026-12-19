const {building}=require("./buildings.js");
const ids=["hq","trade","bull","vault","acad","tower","port","cb","bourse","corp","parl"];
let h="<html><body style=\"background:#1b2333;font:11px Arial;color:#ddd;margin:8px\"><table>";
for(const id of ids){h+=`<tr><td>${id}</td>`;for(const st of [1,2,3])h+=`<td><svg width="150" height="165" viewBox="0 0 100 110" style="background:#7cc47a33">${building(id,st)}</svg></td>`;h+="</tr>"}
require("fs").writeFileSync("b.html",h+"</table></body></html>");
