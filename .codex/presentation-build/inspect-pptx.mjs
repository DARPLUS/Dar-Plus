import fs from 'node:fs/promises';
import JSZip from 'file:///C:/Program%20Files/WindowsApps/OpenAI.CodexPrimaryRuntime.v26-1123-915-0_26.1123.915.0_x64__3k8sg7r9htsxt/dependencies/node/node_modules/jszip/lib/index.js';
const p='C:/Users/lenovo/Desktop/portfolio/Dar-Plus/presentations/DAR_PLUS_Passeport_Maison_Business_Plan.pptx';
const z=await JSZip.loadAsync(await fs.readFile(p));
for(let i=1;i<=3;i++){
 const x=await z.file(`ppt/slides/slide${i}.xml`).async('string');
 console.log(`SLIDE ${i}`);
 for(const m of x.matchAll(/<p:(sp|graphicFrame|pic)\b[\s\S]*?<\/p:\1>/g)){
  const b=m[0], id=b.match(/<p:cNvPr[^>]*\bid="(\d+)"[^>]*\bname="([^"]*)"/), tx=[...b.matchAll(/<a:t>([\s\S]*?)<\/a:t>/g)].map(t=>t[1].replace(/&amp;/g,'&').replace(/&lt;/g,'<')).join(' ');
  const off=b.match(/<a:off x="(\d+)" y="(\d+)"/);
  console.log(JSON.stringify({type:m[1],id:id?.[1],name:id?.[2],xy:off?.slice(1),text:tx.slice(0,100)}));
 }
}
