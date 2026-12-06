const fs=require('fs'),path=require('path');const dir=process.argv[2];const cells={};
for(const f of fs.readdirSync(dir)){const m=/^b\d_(easy|medium|hard)_(off|on)_(default|swap)_\d+\.out$/.exec(f);if(!m)continue;
for(const l of fs.readFileSync(path.join(dir,f),'utf8').split('\n')){if(!l.startsWith('WAVE '))continue;const r=JSON.parse(l.slice(5));if(!r.ko||r.walled)continue;
const e=(r.brinkIn||[]).filter(b=>b[0]===r.ko.loser&&b[1]==='enter').sort((a,b)=>a[2]-b[2])[0];if(!e)continue;(cells[m[1]+' '+m[2]]||(cells[m[1]+' '+m[2]]=[])).push(r.T-e[2]);}}
const md=a=>{const s=a.slice().sort((x,y)=>x-y),n=s.length;return n%2?s[(n-1)/2]:(s[n/2-1]+s[n/2])/2};
for(const [k,a] of Object.entries(cells)){let s=777;const rnd=()=>{s=(s*1103515245+12345)%2147483648;return s/2147483648};const p=[];
for(let i=0;i<4000;i++)p.push(md(a.map(()=>a[Math.floor(rnd()*a.length)])));p.sort((x,y)=>x-y);
console.log(k,a.length,'median',md(a).toFixed(1),'boot95',p[100].toFixed(0),p[3900].toFixed(0));}
