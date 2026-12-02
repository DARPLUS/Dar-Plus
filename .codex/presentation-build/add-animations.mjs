import fs from 'node:fs/promises';
import path from 'node:path';
import JSZip from 'file:///C:/Program%20Files/WindowsApps/OpenAI.CodexPrimaryRuntime.v26-1123-915-0_26.1123.915.0_x64__3k8sg7r9htsxt/dependencies/node/node_modules/jszip/lib/index.js';

const ROOT='C:/Users/lenovo/Desktop/portfolio/Dar-Plus';
const source=path.join(ROOT,'presentations/DAR_PLUS_Passeport_Maison_Business_Plan.pptx');
const build=path.join(ROOT,'presentations/_build_animations');
const candidate=path.join(build,'animated-candidate.pptx');
const P='http://schemas.openxmlformats.org/presentationml/2006/main';
await fs.mkdir(build,{recursive:true});
const zip=await JSZip.loadAsync(await fs.readFile(source));

function decodeXml(s){return s.replace(/&amp;/g,'&').replace(/&lt;/g,'<').replace(/&gt;/g,'>').replace(/&quot;/g,'"').replace(/&apos;/g,"'");}
function getNodes(xml){
 const out=[];
 for(const m of xml.matchAll(/<p:(sp|graphicFrame|pic)\b[\s\S]*?<\/p:\1>/g)){
  const block=m[0];
  const id=block.match(/<p:cNvPr[^>]*\bid="(\d+)"/);
  const off=block.match(/<a:off\s+x="(\d+)"\s+y="(\d+)"/);
  const text=[...block.matchAll(/<a:t>([\s\S]*?)<\/a:t>/g)].map(x=>decodeXml(x[1])).join(' ').trim();
  out.push({type:m[1],id:id?Number(id[1]):null,x:off?Number(off[1]):0,y:off?Number(off[2]):0,text});
 }
 return out.filter(n=>n.id!==null);
}
function buildTiming(targets){
 if(!targets.length)return '';
 const duration=440, gap=110;
 let elapsed=0, nextId=4;
 const steps=[];
 for(let i=0;i<targets.length;i++){
  const t=targets[i];
  if(i>0)elapsed+=duration+gap;
  const wrapper=nextId, leaf=nextId+1, set=nextId+2, effect=nextId+3; nextId+=4;
  const filter=t.animation==='fly'?'slide(fromBottom)':'fade';
  const preset=t.animation==='fly'?2:10, subtype=t.animation==='fly'?4:0;
  steps.push(`<p:par><p:cTn id="${wrapper}" fill="hold"><p:stCondLst><p:cond delay="${elapsed}"/></p:stCondLst><p:childTnLst><p:par><p:cTn id="${leaf}" presetID="${preset}" presetClass="entr" presetSubtype="${subtype}" fill="hold" nodeType="afterEffect"><p:stCondLst><p:cond delay="0"/></p:stCondLst><p:childTnLst><p:set><p:cBhvr><p:cTn id="${set}" dur="1" fill="hold"><p:stCondLst><p:cond delay="0"/></p:stCondLst></p:cTn><p:tgtEl><p:spTgt spid="${t.id}"/></p:tgtEl><p:attrNameLst><p:attrName>style.visibility</p:attrName></p:attrNameLst></p:cBhvr><p:to><p:strVal val="visible"/></p:to></p:set><p:animEffect transition="in" filter="${filter}"><p:cBhvr><p:cTn id="${effect}" dur="${duration}"/><p:tgtEl><p:spTgt spid="${t.id}"/></p:tgtEl></p:cBhvr></p:animEffect></p:childTnLst></p:cTn></p:par></p:childTnLst></p:cTn></p:par>`);
 }
 const buildList=targets.map(t=>`<p:bldP spid="${t.id}" grpId="0"/>`).join('');
 return `<p:timing><p:tnLst><p:par><p:cTn id="1" dur="indefinite" restart="never" nodeType="tmRoot"><p:childTnLst><p:seq concurrent="1" nextAc="seek"><p:cTn id="2" dur="indefinite" nodeType="mainSeq"><p:childTnLst><p:par><p:cTn id="3" fill="hold"><p:stCondLst><p:cond delay="indefinite"/><p:cond evt="onBegin" delay="0"><p:tn val="2"/></p:cond></p:stCondLst><p:childTnLst>${steps.join('')}</p:childTnLst></p:cTn></p:par></p:childTnLst></p:cTn><p:prevCondLst><p:cond evt="onPrev" delay="0"><p:tgtEl><p:sldTgt/></p:tgtEl></p:cond></p:prevCondLst><p:nextCondLst><p:cond evt="onNext" delay="0"><p:tgtEl><p:sldTgt/></p:tgtEl></p:cond></p:nextCondLst></p:seq></p:childTnLst></p:cTn></p:par></p:tnLst><p:bldLst>${buildList}</p:bldLst></p:timing>`;
}
function chooseTargets(nodes,slideNo){
 const byY=nodes.filter(n=>n.type==='sp'&&n.text.length>=8&&n.y>=650000&&n.y<6300000);
 const title=byY.find(n=>n.y>=650000&&n.y<1100000&&n.text.length>=8);
 const objects=nodes.filter(n=>n.type==='graphicFrame'&&n.y>=1200000&&n.y<6100000);
 let content=[];
 if(slideNo===1){
  const image=nodes.find(n=>n.type==='pic');
  const hero=nodes.find(n=>n.type==='sp'&&n.text.includes('Le passeport'));
  const subtitle=nodes.find(n=>n.type==='sp'&&n.text.startsWith('Du dépannage'));
  if(image)content.push({...image,animation:'fade'});
  if(hero)content.push({...hero,animation:'fly'});
  if(subtitle)content.push({...subtitle,animation:'fade'});
  return content;
 }
 if(slideNo===17){
  const hero=byY.find(n=>n.text.includes('Prouver que la maison'));
  const body=byY.filter(n=>n!==hero&&n.y>1500000&&n.y<6100000);
  content=[hero,...body].filter(Boolean).slice(0,5).map((n,i)=>({...n,animation:i===0?'fly':'fade'}));
  return content;
 }
 const chosenTitle=title;
 if(objects.length){
  content=objects.slice(0,2).map(n=>({...n,animation:'fade'}));
  const statements=byY.filter(n=>n!==chosenTitle&&n.y>5000000&&n.text.length>40).slice(-1);
  content.push(...statements.map(n=>({...n,animation:'fade'})));
 } else {
  let candidates=byY.filter(n=>n!==chosenTitle&&n.y>1300000&&n.y<6250000&&n.text.length>=28);
  if(candidates.length>5){
   const picks=[];
   for(let i=0;i<5;i++)picks.push(candidates[Math.round(i*(candidates.length-1)/4)]);
   candidates=[...new Map(picks.map(n=>[n.id,n])).values()];
  }
  content=candidates.map(n=>({...n,animation:'fade'}));
 }
 const result=[...(chosenTitle?[{...chosenTitle,animation:'fly'}]:[]),...content];
 return [...new Map(result.map(n=>[n.id,n])).values()].slice(0,6);
}

const reports=[];
for(let i=1;i<=17;i++){
 const file=zip.file(`ppt/slides/slide${i}.xml`);if(!file)throw new Error(`Slide XML absent: ${i}`);
 let xml=await file.async('string');
 xml=xml.replace(/<p:transition\b[\s\S]*?<\/p:transition>/g,'').replace(/<p:timing\b[\s\S]*?<\/p:timing>/g,'');
 const nodes=getNodes(xml), targets=chooseTargets(nodes,i);
 const transition='<p:transition spd="med" advClick="1"><p:fade/></p:transition>';
 const timing=buildTiming(targets);
 if(xml.includes('</p:clrMapOvr>'))xml=xml.replace('</p:clrMapOvr>',`</p:clrMapOvr>${transition}${timing}`);
 else if(xml.includes('</p:cSld>'))xml=xml.replace('</p:cSld>',`</p:cSld>${transition}${timing}`);
 else throw new Error(`Structure inattendue pour la diapositive ${i}`);
 zip.file(`ppt/slides/slide${i}.xml`,xml);
 reports.push({slide:i,transition:'fade',animatedTargets:targets.map(t=>({id:t.id,type:t.type,animation:t.animation,text:t.text.slice(0,64)}))});
}
const bytes=await zip.generateAsync({type:'nodebuffer',compression:'DEFLATE',compressionOptions:{level:7}});
await fs.writeFile(candidate,bytes);
await fs.writeFile(path.join(build,'animation-report.json'),JSON.stringify(reports,null,2));
console.log(JSON.stringify({candidate,bytes:bytes.length,slides:reports.length,targetCount:reports.reduce((n,r)=>n+r.animatedTargets.length,0),report:reports.map(r=>({slide:r.slide,count:r.animatedTargets.length}))}));
