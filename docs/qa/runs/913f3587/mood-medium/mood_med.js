// node mood_med.js <records.json> [maxSeed]: act timing, the brink, and light blows, from QA's batch records.
const fs = require('fs');
const [file, maxSeed] = process.argv.slice(2);
const D = JSON.parse(fs.readFileSync(file, 'utf8')).filter(r => !maxSeed || r.seed <= +maxSeed);
const med = a => { if (!a.length) return NaN; const s = a.slice().sort((x, y) => x - y), n = s.length; return n % 2 ? s[(n - 1) / 2] : (s[n / 2 - 1] + s[n / 2]) / 2; };
const acts = { 2: [], 3: [], 4: [] };
let brinks = [], before = 0, late345 = 0, never4 = 0, clockBefore = 0, withBrink = 0;
for (const r of D) {
  const st = {};
  for (const e of r.events) if (e.type === 'act_change' && st[e.n] === undefined) st[e.n] = e.t;
  for (const a of [2, 3, 4]) if (st[a] !== undefined) acts[a].push(st[a]);
  if (st[4] === undefined) never4++; else if (st[4] > 345) late345++;
  const b = r.events.find(e => e.type === 'brink_enter');
  if (!b) continue;
  withBrink++; brinks.push(b.t);
  if (st[4] !== undefined && st[4] < b.t) before++;
  if (Math.min(st[4] === undefined ? 1e9 : st[4], 345) < b.t) clockBefore++;   // if act 4 were forced by 345 s and nothing else moved
}
console.log(`matches ${D.length}; match length median ${med(D.map(r => r.koAt)).toFixed(0)} s`);
for (const a of [2, 3, 4]) console.log(`act ${a}: reached in ${acts[a].length}, median ${med(acts[a]).toFixed(0)} s, range ${Math.min(...acts[a]).toFixed(0)}-${Math.max(...acts[a]).toFixed(0)}`);
console.log(`act 4 later than 345 s: ${late345}; never: ${never4}`);
console.log(`first brink: median ${med(brinks).toFixed(0)} s over ${withBrink}; act 4 before it ${before} (${(100 * before / withBrink).toFixed(1)}%); with act 4 forced by 345 s and nothing else moved ${clockBefore} (${(100 * clockBefore / withBrink).toFixed(1)}%)`);
const mins = D.reduce((s, r) => s + r.koAt, 0) / 60;
const blows = k => D.reduce((s, r) => s + (r.brawl.blows[k] || 0), 0);
const brawls = D.reduce((s, r) => s + (r.cues.brawl_start || 0), 0);
const lens = D.flatMap(r => r.brawl.lens);
console.log(`light blows a minute (both) ${(blows('light') / mins).toFixed(1)}; per minute of brawl ${(blows('light') / (lens.reduce((a, b) => a + b, 0) / 3600)).toFixed(1)}; all blows a minute ${(Object.keys(D[0].brawl.blows).length, D.reduce((s, r) => s + Object.values(r.brawl.blows).reduce((a, b) => a + b, 0), 0) / mins).toFixed(1)}`);
console.log(`brawls a minute ${(brawls / mins).toFixed(2)}; mean brawl length ${(lens.reduce((a, b) => a + b, 0) / Math.max(1, lens.length) / 60).toFixed(1)} s`);
