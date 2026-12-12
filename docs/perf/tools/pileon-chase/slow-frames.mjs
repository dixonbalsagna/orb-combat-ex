#!/usr/bin/env node
// What the frames over 16.7 ms are made of, from a run-scenes.mjs folder (repetitions pooled). For each part it says how many frames would still be over if that part cost only its
// median on every frame. That is arithmetic on one run's frames, not a measurement of a fix, and the parts' savings do not simply add.
//   node slow-frames.mjs <folder> <variant-scene>            e.g.  B3-brawl-2p
//   node slow-frames.mjs <folder> --same B0,B3 <scene>       did the two variants play the same fight? (x and live bodies at each match tick, first repetition)
import { readFileSync, readdirSync } from 'node:fs';
import { join } from 'node:path';

const [dir, ...args] = process.argv.slice(2);
const load = (f) => {
  const l = readFileSync(join(dir, f), 'utf8').trim().split('\n'); const h = l[0].split(',');
  return l.slice(1).map((x) => { const v = x.split(',').map(Number); return Object.fromEntries(h.map((k, i) => [k, v[i]])); });
};

if (args[0] === '--same') {
  const [a, b] = args[1].split(',');
  const at = new Map(load(`${a}-${args[2]}-r1.csv`).map((r) => [r.tick, r]));
  let n = 0, x = 0, alive = 0;
  for (const r of load(`${b}-${args[2]}-r1.csv`)) {
    const o = at.get(r.tick);
    if (!o || r.ticks !== 1 || o.ticks !== 1) continue;
    n++; if (o.x !== r.x) x++; if (o.alive !== r.alive) alive++;
  }
  console.log(`${args[2]} ${a} against ${b}: ${n} match ticks in both, camera x differs on ${x}, live bodies differ on ${alive}`);
  process.exit(0);
}

const pre = args[0];
const rows = readdirSync(dir).filter((f) => f.startsWith(pre + '-r') && f.endsWith('.csv')).sort().flatMap(load);
const slow = rows.filter((r) => r.f_all > 16700), rest = rows.filter((r) => r.f_all <= 16700);
const mean = (s, k) => s.reduce((a, r) => a + r[k], 0) / s.length / 1000;
const PARTS = ['t_sim', 'v_tiles', 'v_fighters', 'v_vfxlayer', 't_vfx', 'v_planet'];
const med = Object.fromEntries(PARTS.map((k) => { const s = rows.map((r) => r[k]).sort((a, b) => a - b); return [k, s[s.length >> 1]]; }));
const over = (...ks) => rows.filter((r) => r.f_all - ks.reduce((a, k) => a + Math.max(0, r[k] - med[k]), 0) > 16700).length;
console.log(`${pre}: ${rows.length} frames, ${slow.length} over 16.7 ms (${(100 * slow.length / rows.length).toFixed(2)}%)`);
for (const k of PARTS) console.log(`  ${k.padEnd(11)} mean in slow frames ${mean(slow, k).toFixed(2)}  in the rest ${mean(rest, k).toFixed(2)}  |  frames still over if it cost its median: ${over(k)}`);
console.log(`  sim step and ground tiles both at their median: ${over('t_sim', 'v_tiles')} still over`);
console.log(`  sim step over 5 ms: ${rows.filter((r) => r.t_sim > 5000).length} frames in all, ${slow.filter((r) => r.t_sim > 5000).length} of the slow ones; worst ${(Math.max(...rows.map((r) => r.t_sim)) / 1000).toFixed(1)} ms`);
