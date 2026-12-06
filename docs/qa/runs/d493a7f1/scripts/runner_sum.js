// node runner_sum.js <runner folder>: the scripted-runner wind read, by level (both seatings pooled)
const fs=require('fs'),path=require('path');const d=process.argv[2];
const q=(a,p)=>{const s=[...a].sort((x,y)=>x-y);if(!s.length)return NaN;const i=(s.length-1)*p,lo=Math.floor(i),hi=Math.ceil(i);return s[lo]+(s[hi]-s[lo])*(i-lo);};
for(const lv of['easy','medium','hard']){let ms=[];for(const arm of['default','swap']){const f=path.join(d,lv+'_'+arm+'.out');for(const l of fs.readFileSync(f,'utf8').split('\n'))if(l.startsWith('WAVE '))ms.push(JSON.parse(l.slice(5)));}
 const v=ms.flatMap(m=>m.windAfter||[]);const fl=ms.reduce((s,m)=>s+(m.runnerFlees||0),0);
 const T=ms.map(m=>m.T);const wm=ms.filter(m=>(m.windedTicks||[0,0]).some(x=>x>0)).length;
 console.log(lv,'matches',ms.length,'runner flees',fl,'(per match',(fl/ms.length).toFixed(1)+')','winded stretches',v.length,'median',v.length?q(v,.5).toFixed(1):'-','longest',v.length?Math.max(...v).toFixed(1):'-','matches winded',wm,'len median',q(T,.5).toFixed(0),'runner KO losses',ms.filter(m=>m.ko&&m.ko.loser===0).length, 'values',JSON.stringify(v));
}
