// Finite shortlist search, not proof of a global optimum. Production is untouched.
const fs=require('node:fs');const w=require('./wardrobe-review.cjs');
let seed=20261214;function random(){seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/2**32;}
const report={checked:'2026-12-14',revision:'b052038be26ce017ad0dc92828b91f8b2965dd53',profiles:{}};
for(const key of ['budget','hit','allin']){
 const kind=key==='budget'?'budget':'raid',enemy=key==='budget'?62:63,pool=w.pools[key];
 let frontier=[],seen=new Set(),tested=0,feasible=0;
 const old=w.summary(w.old[key],kind,enemy),oldModel=w.evaluate(w.old[key],kind,enemy,1);
 const start=[...w.old[key]];
 const samples=[];
 function consider(ids){const sig=ids.join(',');if(seen.has(sig))return;seen.add(sig);tested++;
  if(!pool.every((p,i)=>p.includes(ids[i]))||key==='hit'&&!ids.includes(19325)||key==='budget'&&ids.includes(22328))return;
  if(!w.valid(ids,key))return;feasible++;const s=w.summary(ids,kind,enemy);samples.push({ids,s,int:w.stats(ids,kind).s[3]||0});}
 consider(start);
 if(key==='allin')consider([226989,275736,14552,272415,14624,226985,14525,226986,22328,226991,19325,13373,272440,20512,22383,12602,272435]);
 for(let i=0;i<25000;i++)consider(pool.map(p=>p[Math.floor(random()*p.length)]));
 // Supplement random starts with cap-constrained local changes, including two-slot trades.
 let centers=[start];
 for(let pass=0;pass<3;pass++){
  for(const base of centers){for(let i=0;i<pool.length;i++)for(const id of pool[i]){const one=[...base];one[i]=id;consider(one);
   if(pass===0)for(let j=i+1;j<pool.length;j++)for(const id2 of pool[j]){const two=[...one];two[j]=id2;consider(two);}}}
  centers=[];
  // SP is a search coordinate only. All finalists are judged by the live rotation engine below.
  for(const [lambda,mu] of [[0,0],[.15,0],[.35,0],[.6,0],[1,0],[.15,.15],[.35,.25],[.6,.4]]){
   const ranked=[...samples].sort((a,b)=>(Math.log(b.s.ehp)+lambda*Math.log(50+b.s.sp)+mu*Math.log(70+b.int))-(Math.log(a.s.ehp)+lambda*Math.log(50+a.s.sp)+mu*Math.log(70+a.int)));
   for(const entry of ranked.slice(0,3))if(!centers.some(x=>x.join(',')===entry.ids.join(',')))centers.push(entry.ids);
  }
 }
 const finalIds=new Map();
 for(const weapon of pool[14])for(const [lambda,mu] of [[0,0],[.15,0],[.35,0],[.6,0],[1,0],[.15,.15],[.35,.25],[.6,.4]]){
  const ranked=samples.filter(x=>x.ids[14]===weapon).sort((a,b)=>(Math.log(b.s.ehp)+lambda*Math.log(50+b.s.sp)+mu*Math.log(70+b.int))-(Math.log(a.s.ehp)+lambda*Math.log(50+a.s.sp)+mu*Math.log(70+a.int)));
  for(const e of ranked.slice(0,2))finalIds.set(e.ids.join(','),e);
 }
 for(const e of finalIds.values()){
  e.single=w.evaluate(e.ids,kind,enemy,1);e.pack=w.evaluate(e.ids,kind,enemy,3);
  e.ehpVsOld=100*(e.s.ehp/old.ehp-1);e.threatVsOld=100*(e.single.tps/oldModel.tps-1);
 }
 const finals=[...finalIds.values()].sort((a,b)=>b.s.ehp-a.s.ehp);
 // No threat is silently exchanged for health: show both axes and the original benchmark.
 const kept=finals.filter(e=>e.single.tps>=oldModel.tps).slice(0,8);
 const compromise=finals.filter(e=>e.single.tps>=oldModel.tps*.95).slice(0,5);
 report.profiles[key]={tested,feasible,finalists:finals.length,old:{ids:w.old[key],stats:old,model:oldModel},kept,compromise,all:finals};
 console.log(key,JSON.stringify({tested,feasible,finalists:finals.length,best:kept[0]||compromise[0]}));
}
fs.writeFileSync(__dirname+'/wardrobe-search-results.json',JSON.stringify(report,null,2)+'\n');
