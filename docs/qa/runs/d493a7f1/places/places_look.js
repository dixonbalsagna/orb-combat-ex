const fs=require('fs'),path=require('path');const dir=process.argv[2];
const md=a=>{const s=[...a].sort((x,y)=>x-y),n=s.length;return n?(n%2?s[(n-1)/2]:(s[n/2-1]+s[n/2])/2):NaN};
for(const sw of['off','on']){const over=[];let all=0;const ps={};
for(const f of fs.readdirSync(dir).filter(x=>(x.includes('_medium_'+sw+'_')&&x.endsWith('.out'))))for(const l of fs.readFileSync(path.join(dir,f),'utf8').split('\n')){if(!l.startsWith('WAVE '))continue;const r=JSON.parse(l.slice(5));all++;const L=r.placesLow;if(!L)continue;
 const top=[...L.list].sort((a,b)=>b[3]/b[1]-a[3]/a[1])[0];if(!top)continue;ps[top[0]]=(ps[top[0]]||0)+1;
 if(top[3]/top[1]>.3)over.push({seed:r.seed,arm:r.arm,place:top[0],n:top[1],falls:top[3],share:top[3]/top[1],T:r.T,fbt:r.fallsByTier,tier:r.tier,reached:L.reached});}
console.log(sw,'matches',all,'over 30%:',over.length);
console.log(' place sizes of the over-30 settlements (n buildings):',over.map(o=>o.n).sort((a,b)=>a-b).join(','));
console.log(' falls in them:',over.map(o=>o.falls).join(','),' T:',over.map(o=>o.T.toFixed(0)).join(','));
console.log(' fall tiers in those matches (fallsByTier):',over.map(o=>JSON.stringify(o.fbt)).slice(0,6).join(' '));
console.log(' how often each place is the hardest-hit (place:count):',Object.entries(ps).sort((a,b)=>b[1]-a[1]).slice(0,6).map(([k,v])=>k+':'+v).join(' '));
const sizes=[];for(const f of fs.readdirSync(dir).filter(x=>(x.includes('_medium_'+sw+'_')&&x.endsWith('.out'))))for(const l of fs.readFileSync(path.join(dir,f),'utf8').split('\n')){if(!l.startsWith('WAVE '))continue;const r=JSON.parse(l.slice(5));for(const x of r.placesLow.list)sizes.push(x[1]);}
const small=a=>a.filter(n=>n<40).length;
console.log(' places with a low-tier fall: median size',md(sizes),'; under 40 buildings',small(sizes),'of',sizes.length);
}
