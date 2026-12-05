// node ledgersum.js <label=file[,file]> ...   Sums mood ledger lines (LEDGER seed ...): bands, acts, mood points a minute by source.
const fs = require('fs');
const sets = process.argv.slice(2).map(x => {
  const [label, files] = x.split('=');
  const rows = [];
  for (const f of files.split(',')) for (const l of fs.readFileSync(f, 'utf8').split('\n')) {
    if (!l.startsWith('LEDGER seed')) continue;
    const [head, mid, , srcs] = l.replace(/\r$/, '').split(' | ');
    const h = head.split(' ').filter(Boolean);
    const r = { T: +h[8], act2: +h[12], act3: +h[14], act4: +h[16], bands: [+h[18], +h[19], +h[20]], src: {} };
    for (const kv of mid.split(' ')) { const [k, v] = kv.split('='); r[k] = +v; }
    for (const m of srcs.matchAll(/\s*([^=]+?)=(-?\d+)\/(\d+)(?=\s|$)/g)) r.src[m[1].trim()] = [+m[2], +m[3]];
    r.src['casualty'] = [r.casualty, 0];
    r.src['(both aggressive, +1 a tick)'] = [r.aggressiveTicks, 0];
    rows.push(r);
  }
  return { label, rows };
});
const mins = R => R.reduce((s, r) => s + r.T, 0) / 60;
const med = a => { const s = a.slice().sort((x, y) => x - y), n = s.length; return n % 2 ? s[(n - 1) / 2] : (s[n / 2 - 1] + s[n / 2]) / 2; };
const out = [['matches', s => s.rows.length], ['mean length, s', s => (mins(s.rows) * 60 / s.rows.length).toFixed(0)],
  ['calm / tense / frenzied %', s => { const t = [0, 1, 2].map(i => s.rows.reduce((a, r) => a + r.bands[i], 0)), all = t[0] + t[1] + t[2]; return t.map(v => (100 * v / all).toFixed(1)).join(' / '); }],
  ['act 2 / 3 / 4, median s', s => ['act2', 'act3', 'act4'].map(k => { const v = s.rows.map(r => r[k]).filter(x => x >= 0); return v.length ? med(v).toFixed(0) : '-'; }).join(' / ')]];
console.log('| | ' + sets.map(s => s.label).join(' | ') + ' |');
console.log('| :--- |' + sets.map(() => ' ---: |').join(''));
for (const [n, f] of out) console.log(`| ${n} | ${sets.map(f).join(' | ')} |`);
const names = [...new Set(sets.flatMap(s => s.rows.flatMap(r => Object.keys(r.src))))];
const per = (s, k) => s.rows.reduce((a, r) => a + ((r.src[k] || [0])[0]), 0) / 60 / mins(s.rows);
const table = names.map(k => [k, sets.map(s => per(s, k))]).filter(x => x[1].some(v => Math.abs(v) >= 1)).sort((a, b) => Math.max(...b[1]) - Math.max(...a[1]));
for (const [k, v] of table) console.log(`| ${k}, points a minute | ${v.map(x => x.toFixed(1)).join(' | ')} |`);
console.log(`| all gains, points a minute | ${sets.map(s => names.reduce((a, k) => a + per(s, k), 0).toFixed(1)).join(' | ')} |`);
console.log(`| decay, guarded rate and clamps, points a minute | ${sets.map(s => (s.rows.reduce((a, r) => a + r.rest, 0) / 60 / mins(s.rows)).toFixed(1)).join(' | ')} |`);
