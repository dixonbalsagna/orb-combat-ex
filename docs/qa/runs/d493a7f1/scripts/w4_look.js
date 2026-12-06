const fs=require('fs'),path=require('path');
const dir=process.argv[2];
const cells={};
for(const f of fs.readdirSync(dir).sort()){
  const m=/^b(\d)_(easy|medium|hard)_(off|on)_(default|swap)_\d+\.out$/.exec(f); if(!m)continue;
  for(const l of fs.readFileSync(path.join(dir,f),'utf8').split('\n')){
    if(!l.startsWith('WAVE '))continue; const r=JSON.parse(l.slice(5)); if(r.walled)continue;
    (cells[m[2]+' '+m[3]]||(cells[m[2]+' '+m[3]]=[])).push({r,b:m[1],arm:m[4]});
  }
}
let first=true;
for(const [k,c] of Object.entries(cells)){
  if(first){console.log('keys',Object.keys(c[0].r).join(','));first=false;}
  const len=c.map(x=>x.r.dur??x.r.len??x.r.T??x.r.t).filter(Number.isFinite).sort((a,b)=>a-b);
  if(!len.length){console.log(k,'no length key');continue;}
  const under=len.filter(v=>v<300).length;
  // bootstrap of the 10th percentile
  let s=12345; const rnd=()=>{s=(s*1103515245+12345)%2147483648;return s/2147483648};
  const p=[]; const q=a=>{const i=0.1*(a.length-1),lo=Math.floor(i);return a[lo]+(a[Math.min(lo+1,a.length-1)]-a[lo])*(i-lo)};
  for(let n=0;n<4000;n++){const a=len.map(()=>len[Math.floor(rnd()*len.length)]).sort((x,y)=>x-y);p.push(q(a));}
  p.sort((a,b)=>a-b);
  const byBlock=['1','2','3','4'].map(b=>c.filter(x=>x.b===b&&(x.r.dur??x.r.len??x.r.T??x.r.t)<300).length);
  console.log(k,'n',len.length,'under300',under,'by block',byBlock.join('/'),'p10',q(len).toFixed(1),'boot95',p[100].toFixed(0),p[3900].toFixed(0),'share boot under 300',(p.filter(v=>v<300).length/4000).toFixed(2),'min',len[0].toFixed(0));
}
