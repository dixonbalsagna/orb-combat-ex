const fs=require('fs'),path=require('path');const dir=process.argv[2];
const want=[['easy',3011,'default'],['easy',4003,'swap'],['hard',2001,'default'],['hard',2004,'default'],['hard',3001,'default'],['medium',4003,'default'],['medium',4008,'default']];
for(const f of fs.readdirSync(dir)){const m=/^b\d_(easy|medium|hard)_on_(default|swap)_\d+\.out$/.exec(f);if(!m)continue;
for(const l of fs.readFileSync(path.join(dir,f),'utf8').split('\n')){if(!l.startsWith('WAVE '))continue;const r=JSON.parse(l.slice(5));
if(!want.some(w=>w[0]===m[1]&&w[1]===r.seed&&w[2]===m[2]))continue;
console.log(m[1],r.seed,m[2],'rallies',JSON.stringify(r.rallies),'fade keys',Object.keys(r).filter(k=>/fade|split/i.test(k)).join(','));}}
