#!/usr/bin/env node
// Turning frames against still ones, from run-scenes CSVs (hook-frame.mjs and hook-city.mjs): node turn-read.mjs <csv> [more csvs, pooled]
// The first two seconds (the staging move) are left out. "Turning" is a frame whose swing is active. Parts are means a frame, in ms; TOP parts add up to the frame, INSIDE ones
// are timed within them (and may nest), so they are not added.
import { readFileSync } from 'node:fs';

const rows = process.argv.slice(2).flatMap((p) => {
  const l = readFileSync(p, 'utf8').trim().split('\n'); const h = l[0].split(',');
  return l.slice(1).map((x) => { const v = x.split(',').map(Number); return Object.fromEntries(h.map((k, i) => [k, v[i]])); }).slice(120);
});
const turn = rows.filter((r) => r.swing), still = rows.filter((r) => !r.swing);
const q = (set, p) => { const s = set.map((r) => r.f_all).sort((a, b) => a - b); return s.length ? s[Math.min(s.length - 1, Math.floor(s.length * p))] / 1000 : 0; };
const over = (set) => (100 * set.filter((r) => r.f_all > 16700).length / (set.length || 1));
const mean = (set, k) => set.reduce((a, r) => a + (r[k] || 0), 0) / (set.length || 1) / 1000;
for (const [name, set] of [['turning', turn], ['still', still]]) console.log(`${name.padEnd(8)} ${String(set.length).padStart(5)} frames | median ${q(set, 0.5).toFixed(1)}  p95 ${q(set, 0.95).toFixed(1)}  p99 ${q(set, 0.99).toFixed(1)}  worst ${q(set, 1).toFixed(1)} ms | over 16.7: ${over(set).toFixed(1)}%`);
const TOP = ['f_pre', 't_sim', 't_cam', 't_consume', 't_drained', 't_vfx', 't_rest', 'f_sync', 'v_pre', 'v_sweep', 'v_planet', 'v_tiles', 'v_fighters', 'v_cues', 'v_vfxlayer', 'v_beams', 'v_particles', 'f_hud_audio'];
const INSIDE = ['c_refresh', 'c_cull', 'c_occl', 'c_streets', 'c_sight', 'c_swingsim', 'g_profile', 'g_select', 'g_cull', 'g_keepoff', 'g_fill', 'g_foot', 'g_bowls', 'g_scar', 'g_water', 'g_params', 'g_ahead', 'g_copy', 'd_rig', 'd_planet', 'd_anim'];
for (const [label, keys] of [['top parts (turning, still, extra)', TOP], ['inside them', INSIDE]]) {
  console.log('  ' + label);
  for (const [k, a, b] of keys.map((k) => [k, mean(turn, k), mean(still, k)]).sort((x, y) => (y[1] - y[2]) - (x[1] - x[2])).filter(([, a, b]) => Math.abs(a - b) >= 0.05 || a >= 0.5).slice(0, 10)) console.log(`    ${k.padEnd(12)} ${a.toFixed(2).padStart(6)} ${b.toFixed(2).padStart(6)} ${(a - b >= 0 ? '+' : '') + (a - b).toFixed(2)}`);
}
// Like for like: longer frames run more sim ticks, so compare frames that ran the same number of ticks.
if (rows[0] && 'ticks' in rows[0]) {
  const tm = (set) => (set.reduce((a, r) => a + r.ticks, 0) / (set.length || 1)).toFixed(2);
  console.log(`  ticks a frame: turning ${tm(turn)}, still ${tm(still)}`);
  for (const n of [0, 1]) {
    const a = turn.filter((r) => r.ticks === n), b = still.filter((r) => r.ticks === n);
    if (a.length < 30 || b.length < 30) continue;
    console.log(`  frames with ${n} tick(s): turning ${a.length}, median ${q(a, 0.5).toFixed(1)} p95 ${q(a, 0.95).toFixed(1)} | still ${b.length}, median ${q(b, 0.5).toFixed(1)} p95 ${q(b, 0.95).toFixed(1)}`);
    console.log('    extra mean ms: ' + [...TOP, ...INSIDE].map((k) => [k, mean(a, k) - mean(b, k)]).sort((x, y) => y[1] - x[1]).filter(([, v]) => v >= 0.15).slice(0, 10).map(([k, v]) => `${k} +${v.toFixed(2)}`).join('  '));
  }
}
// what the slow turning frames are made of, against the still frames' mean
const slow = turn.filter((r) => r.f_all > 16700);
if (slow.length) console.log(`  slow turning frames (${slow.length}), extra over a still frame: ` + [...TOP, ...INSIDE].map((k) => [k, mean(slow, k) - mean(still, k)]).sort((a, b) => b[1] - a[1]).slice(0, 8).map(([k, v]) => `${k} +${v.toFixed(2)}`).join('  '));
