// node sub300.js <wave out folder> [level] [sw]: the matches under 300 s, split by climb (to the loser's first brink entry) and brink (from it to the KO), and by who dominated
const fs=require('fs'),path=require('path');const dir=process.argv[2],lvl=process.argv[3]||'medium',sw=process.argv[4]||'on';
const md=a=>{const s=[...a].sort((x,y)=>x-y),n=s.length;if(!n)return NaN;return n%2?s[(n-1)/2]:(s[n/2-1]+s[n/2])/2};
const rows=[];
for(const f of fs.readdirSync(dir)){const m=/^b(\d)_([a-z]+)_(on|off)_(default|swap)_\d+\.out$/.exec(f);if(!m||m[2]!==lvl||m[3]!==sw)continue;
 for(const l of fs.readFileSync(path.join(dir,f),'utf8').split('\n')){if(!l.startsWith('WAVE '))continue;const r=JSON.parse(l.slice(5));if(r.walled||!r.ko)continue;
  const loser=r.ko.loser,win=1-loser;
  const enters=(r.brinkIn||[]).filter(b=>b[1]==='enter');
  const le=enters.filter(b=>b[0]===loser).map(b=>b[2]).sort((a,b)=>a-b)[0];
  const we=enters.filter(b=>b[0]===win).map(b=>b[2]).sort((a,b)=>a-b)[0];
  const dm=i=>Object.entries(r.dmg[i]).filter(([k])=>k!=='guard').reduce((s,[,v])=>s+v,0);
  const dw=dm(win),dl=dm(loser);
  rows.push({seed:r.seed,arm:m[4],T:r.T,climb:le,brink:le==null?null:r.T-le,share:dw/Math.max(dw+dl,1),tot:dw+dl,winEnter:we!=null,winName:r.names[win],tier:r.tier,fall:r.falls,why:r.ko.why});}}
const grp=(name,a)=>{if(!a.length){console.log(name,'n=0');return;}
 console.log(`${name.padEnd(16)} n=${String(a.length).padStart(2)}  T med ${md(a.map(x=>x.T)).toFixed(0)}  climb med ${md(a.filter(x=>x.climb!=null).map(x=>x.climb)).toFixed(0)}  brink med ${md(a.filter(x=>x.brink!=null).map(x=>x.brink)).toFixed(0)}  climb share of match ${(100*md(a.filter(x=>x.climb!=null).map(x=>x.climb/x.T))).toFixed(0)}%  winner dmg share med ${(100*md(a.map(x=>x.share))).toFixed(0)}%  share>=75%: ${a.filter(x=>x.share>=.75).length}  winner never on brink: ${a.filter(x=>!x.winEnter).length}  no brink for loser: ${a.filter(x=>x.climb==null).length}`);};
const under=rows.filter(x=>x.T<300),rest=rows.filter(x=>x.T>=300);
console.log(lvl,sw,'matches',rows.length);
grp('under 300 s',under);grp('300 s or more',rest);grp('all',rows);
const q=(a,p)=>{const s=[...a].sort((x,y)=>x-y);return s[Math.min(s.length-1,Math.floor(p*s.length))]};
console.log('climb quartile cut: under300 climb<=',q(under.map(x=>x.climb).filter(x=>x!=null),.5).toFixed(0),'; rest climb median',md(rest.map(x=>x.climb).filter(x=>x!=null)).toFixed(0));
// fast climb: climb under 150 s; short brink: brink under 45 s
const cl=x=>x.climb!=null&&x.climb<150, sb=x=>x.brink!=null&&x.brink<45;
console.log('under-300 matches: fast climb (<150 s) '+under.filter(cl).length+', short brink (<45 s) '+under.filter(sb).length+', both '+under.filter(x=>cl(x)&&sb(x)).length+', neither '+under.filter(x=>!cl(x)&&!sb(x)).length);
console.log('rest: fast climb '+rest.filter(cl).length+' of '+rest.length+', short brink '+rest.filter(sb).length);
console.log('ko finisher why under300:',JSON.stringify(under.reduce((o,x)=>(o[x.why]=(o[x.why]||0)+1,o),{})),'by winner:',JSON.stringify(under.reduce((o,x)=>(o[x.winName]=(o[x.winName]||0)+1,o),{})),'rest by winner:',JSON.stringify(rest.reduce((o,x)=>(o[x.winName]=(o[x.winName]||0)+1,o),{})));
console.log('under 300 list (seed arm T climb brink share):');for(const x of under.sort((a,b)=>a.T-b.T))console.log(`  ${x.seed} ${x.arm} T ${x.T.toFixed(0)} climb ${x.climb==null?'-':x.climb.toFixed(0)} brink ${x.brink==null?'-':x.brink.toFixed(0)} share ${(100*x.share).toFixed(0)}% winner ${x.winName}${x.winEnter?'':' (never on brink)'}`);
// extra: damage rate before the loser's first brink entry is not recorded by time; use the whole match's damage a second, and the split of the shortfall
const rate=a=>md(a.map(x=>x.tot/x.T));
const med=(a,f)=>md(a.map(f));
console.log('shortfall: T median under300 '+med(under,x=>x.T).toFixed(0)+' vs rest '+med(rest,x=>x.T).toFixed(0)+' = '+(med(rest,x=>x.T)-med(under,x=>x.T)).toFixed(0)+' s; climb '+md(under.map(x=>x.climb)).toFixed(0)+' vs '+md(rest.map(x=>x.climb)).toFixed(0)+' = '+(md(rest.map(x=>x.climb))-md(under.map(x=>x.climb))).toFixed(0)+' s; brink '+md(under.map(x=>x.brink)).toFixed(0)+' vs '+md(rest.map(x=>x.brink)).toFixed(0)+' = '+(md(rest.map(x=>x.brink))-md(under.map(x=>x.brink))).toFixed(0)+' s');
const nb=a=>a.filter(x=>!x.winEnter), yb=a=>a.filter(x=>x.winEnter);
console.log('winner never on brink: under300 '+nb(under).length+'/'+under.length+' (T med '+md(nb(under).map(x=>x.T)).toFixed(0)+', brink med '+md(nb(under).map(x=>x.brink)).toFixed(0)+', climb med '+md(nb(under).map(x=>x.climb)).toFixed(0)+'); winner also on brink '+yb(under).length+' (T med '+md(yb(under).map(x=>x.T)).toFixed(0)+', brink '+md(yb(under).map(x=>x.brink)).toFixed(0)+')');
console.log('rest: winner never on brink '+nb(rest).length+'/'+rest.length+' (T med '+md(nb(rest).map(x=>x.T)).toFixed(0)+', brink med '+md(nb(rest).map(x=>x.brink)).toFixed(0)+', climb med '+md(nb(rest).map(x=>x.climb)).toFixed(0)+')');
