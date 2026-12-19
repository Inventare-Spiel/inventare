// Exportiert Gebäude, Stadt-Deko und Insel-Grundfläche als SVG-Assets für Flutter.
const fs=require("fs");const {building}=require("./buildings.js");const I=require("./island.js");
const A="/home/user/inventare/assets/";
const svg=(vb,b)=>`<svg xmlns="http://www.w3.org/2000/svg" viewBox="${vb}">${b}</svg>`;
for(const id of ["hq","trade","bull","vault","acad","tower","port","cb","bourse","corp","parl"])for(const st of [1,2,3])fs.writeFileSync(A+`buildings/${id}_${st}.svg`,svg("0 0 100 110",building(id,st)));
for(const id of ["houses0","houses1","houses2","houses3","houses4","houses5","school","pond","mall","parking","sports","park"])fs.writeFileSync(A+`buildings/${id}.svg`,svg("0 0 100 110",building(id,2)));
fs.writeFileSync(A+"buildings/site.svg",svg("0 0 100 110",building("x",0)));
fs.writeFileSync(A+"buildings/locked.svg",svg("0 0 100 110",building("x","locked")));
fs.writeFileSync(A+"island/base.svg",svg(`0 0 ${I.VW} ${I.VH}`,I.islandBase()));
console.log("ok");
