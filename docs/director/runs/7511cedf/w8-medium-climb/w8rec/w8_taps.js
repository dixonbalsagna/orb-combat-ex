// node w8_taps.js <dir>: the computer's (and the scripted player's) gaps between consecutive light blows inside one brawl, old against new.
const fs = require('fs'); const d = process.argv[2];
const q = (a, p) => { const s = a.slice().sort((x, y) => x - y); return s.length ? s[Math.floor(p * (s.length - 1) + 0.5)] : NaN; };
console.log('| player | values | computer gaps (string, <= 40 ticks) | p10 / median / p90 ticks | mean | taps a second at the median | under 12 ticks | the player\'s median gap |');
console.log('| :--- | :--- | ---: | :--- | ---: | ---: | ---: | ---: |');
for (const m of ['mash', 'rbeam']) for (const [t, lab] of [['w8o', 'now (8 / 11)'], ['w8n', 'window 8 (10 / 12)']]) {
  const R = JSON.parse(fs.readFileSync(`${d}/tap_${t}_${m}.json`, 'utf8'));
  const g = R.flatMap(r => r.aiTaps).filter(x => x <= 40), h = R.flatMap(r => r.huTaps).filter(x => x <= 40);
  const mean = g.reduce((a, b) => a + b, 0) / g.length;
  console.log(`| ${m === 'mash' ? 'masher (X every 8 ticks)' : 'beam player (no taps)'} | ${lab} | ${g.length} | ${q(g, .1)} / ${q(g, .5)} / ${q(g, .9)} | ${mean.toFixed(1)} | ${(60 / q(g, .5)).toFixed(1)} | ${(100 * g.filter(x => x < 12).length / g.length).toFixed(1)}% | ${h.length ? q(h, .5) : '-'} |`);
}
