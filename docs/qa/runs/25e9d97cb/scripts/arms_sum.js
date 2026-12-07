// node arms_sum.js <w8r folder>: Medium off, seeds 1001-2012 both seatings, window 8 against its put-back sets and window 7
const fs = require('fs'), B = process.argv[2];
const md = a => { const s = [...a].sort((x, y) => x - y), n = s.length; return n % 2 ? s[(n - 1) / 2] : (s[n / 2 - 1] + s[n / 2]) / 2; };
const mean = a => a.reduce((s, v) => s + v, 0) / a.length;
const load = d => { const o = {}; for (const n of fs.readdirSync(d).sort()) { const m = /^b[12]_medium_off_(default|swap)_\d+\.out$/.exec(n); if (!m) continue; for (const l of fs.readFileSync(d + '/' + n, 'utf8').split('\n')) if (l.startsWith('WAVE ')) { const r = JSON.parse(l.slice(5)); o[m[1] + r.seed] = r; } } return o; };
const base = load(B + '/out-new');
console.log('| Set (Medium off, 48 matches) | median s | p10 s | mean s | under 300 s | mean against window 8, same seeds (±2 SE) | damage a second | start to nearest building, units |');
console.log('| :--- | ---: | ---: | ---: | ---: | :--- | ---: | ---: |');
for (const [name, dir] of [['window 8', 'out-new'], ['window 8, pace back to 8', 'out-pace8'], ['window 8, clear opening off', 'out-open'], ['window 7', 'out-old']]) {
  const a = load(B + '/' + dir), k = Object.keys(base).filter(x => a[x]), T = k.map(x => a[x].T), s = [...T].sort((x, y) => x - y);
  const d = k.map(x => a[x].T - base[x].T), md_ = mean(d), se = Math.sqrt(d.reduce((q, v) => q + (v - md_) ** 2, 0) / (d.length - 1) / d.length);
  const dps = mean(k.map(x => { const r = a[x]; return [0, 1].reduce((q, i) => q + Object.entries(r.dmg[i]).filter(([n]) => n !== 'guard').reduce((z, [, v]) => z + v, 0), 0) / r.T; }));
  console.log(`| ${name} (n=${k.length}) | ${md(T).toFixed(0)} | ${s[Math.floor(0.1 * s.length)].toFixed(0)} | ${mean(T).toFixed(0)} | ${T.filter(t => t < 300).length} | ${dir === 'out-new' ? '-' : `${md_ >= 0 ? '+' : ''}${md_.toFixed(0)} (±${(2 * se).toFixed(0)})`} | ${dps.toFixed(1)} | ${md(k.map(x => a[x].w8.d0)).toFixed(0)} |`);
}
