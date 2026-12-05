// node rt-sum.mjs run.json [ticks=91,94,541,544] [min_us=300]: the timers of the burst frames, against each timer's median over the frames with no event of note
import { readFileSync } from 'node:fs';
const j = JSON.parse(readFileSync(process.argv[2], 'utf8'));
const ticks = (process.argv[3] || '91,94,541,544').split(',').map(Number);
const minUs = Number(process.argv[4] || 300);
const rows = j.frameRows || [];
const parse = (ev) => { const o = {}; for (const p of String(ev).split(' ')) { const m = p.match(/^([^*]+)\*(\d+)$/); if (m) o[m[1]] = Number(m[2]); } return o; };
const quiet = rows.filter((r) => !/blast_us|building_|debris|crater/.test(r[6]));
const med = {};
const keys = new Set(); for (const r of quiet) for (const k of Object.keys(parse(r[6]))) keys.add(k);
for (const k of keys) { const v = quiet.map((r) => parse(r[6])[k] || 0).sort((a, b) => a - b); med[k] = v[Math.floor(v.length / 2)]; }
console.log(`${j.label} valid=${j.valid} load ${j.loadBefore?.all}/${j.loadAfter?.all}% frames ${rows.length}; quiet frames ${quiet.length}: frame median ${quiet.map((r) => r[1]).sort((a, b) => a - b)[Math.floor(quiet.length / 2)]} ms`);
for (const t of ticks) {
  const rs = rows.filter((r) => r[0] === t);
  for (const r of rs) {
    const o = parse(r[6]);
    const evs = Object.entries(o).filter(([k]) => !k.includes('.')).map(([k, v]) => `${k}*${v}`).join(' ');
    console.log(`\n== tick ${t}: frame ${r[1]} ms, tick ${r[2]}, fx ${r[3]}, view ${r[4]} | ${evs}`);
    const ts = Object.entries(o).filter(([k]) => k.includes('.')).map(([k, v]) => [k, v, med[k] || 0]).filter((x) => x[1] >= minUs).sort((a, b) => (b[1] - b[2]) - (a[1] - a[2]));
    for (const [k, v, m] of ts) console.log(`  ${k.padEnd(46)} ${(v / 1000).toFixed(2).padStart(7)} ms   quiet median ${(m / 1000).toFixed(2).padStart(6)}   extra ${((v - m) / 1000).toFixed(2).padStart(7)}`);
  }
}
