#!/usr/bin/env node
// Frames with a beam live against frames without, from run-scenes CSVs of a hook-beam build: node beam-read.mjs <csv> [more csvs, pooled]
// The first two seconds are left out. "Fire" is the first frame a beam shows. Parts are means a frame, in ms; TOP parts add up to the frame, INSIDE ones are timed within them.
import { readFileSync } from 'node:fs';

const runs = process.argv.slice(2).map((p) => {
  const l = readFileSync(p, 'utf8').trim().split('\n'); const h = l[0].split(',');
  return l.slice(1).map((x) => { const v = x.split(',').map(Number); return Object.fromEntries(h.map((k, i) => [k, v[i]])); }).slice(120);
});
const rows = runs.flat();
const live = rows.filter((r) => r.beam > 0), quiet = rows.filter((r) => !r.beam);
const q = (set, p) => { const s = set.map((r) => r.f_all).sort((a, b) => a - b); return s.length ? s[Math.min(s.length - 1, Math.floor(s.length * p))] / 1000 : 0; };
const over = (set) => (100 * set.filter((r) => r.f_all > 16700).length / (set.length || 1));
const mean = (set, k) => set.reduce((a, r) => a + (r[k] || 0), 0) / (set.length || 1) / 1000;
const line = (name, set) => console.log(`${name.padEnd(10)} ${String(set.length).padStart(5)} frames | median ${q(set, 0.5).toFixed(1)}  p95 ${q(set, 0.95).toFixed(1)}  p99 ${q(set, 0.99).toFixed(1)}  worst ${q(set, 1).toFixed(1)} ms | over 16.7: ${over(set).toFixed(1)}%`);
line('beam live', live);
line('no beam', quiet);
// the fire frame and the second after it, one row a shot
const fires = [];
for (const r of runs) for (let i = 1; i < r.length; i++) if (r[i].beam > 0 && !r[i - 1].beam) fires.push(r.slice(i, i + 60));
console.log(`shots ${fires.length} | pack within 1,500 at fire: ${fires.map((f) => Math.round(f[0].pack / 1000)).join(' ')} | bodies touched: ${fires.map((f) => Math.round(Math.max(...f.map((x) => x.touched)) / 1000)).join(' ')}`);
if (fires.length) {
  line('fire frame', fires.map((f) => f[0]));
  console.log(`  worst frame in the second after each shot, ms: ${fires.map((f) => (Math.max(...f.map((x) => x.f_all)) / 1000).toFixed(0)).join(' ')}`);
}
const TOP = ['f_pre', 't_sim', 't_cam', 't_consume', 't_drained', 't_vfx', 't_rest', 'f_sync', 'v_pre', 'v_sweep', 'v_planet', 'v_tiles', 'v_fighters', 'v_cues', 'v_vfxlayer', 'v_beams', 'v_particles', 'f_hud_audio'];
const INSIDE = ['g_profile', 'g_keepoff', 'g_select', 'g_scar', 'g_bowls', 'c_swingsim', 'c_refresh', 'c_sight', 'd_rig', 'd_anim'];
const extra = (a, b) => [...TOP, ...INSIDE].map((k) => [k, mean(a, k) - mean(b, k)]).sort((x, y) => y[1] - x[1]).filter(([, v]) => v >= 0.15).slice(0, 10).map(([k, v]) => `${k} +${v.toFixed(2)}`).join('  ');
for (const n of [1]) {
  const a = live.filter((r) => r.ticks === n), b = quiet.filter((r) => r.ticks === n);
  if (a.length >= 30 && b.length >= 30) {
    console.log(`  frames with ${n} tick: live median ${q(a, 0.5).toFixed(1)} p95 ${q(a, 0.95).toFixed(1)} | quiet median ${q(b, 0.5).toFixed(1)} p95 ${q(b, 0.95).toFixed(1)}`);
    console.log('    extra mean ms, beam live: ' + extra(a, b));
  }
}
if (fires.length) console.log('  extra mean ms, fire frames over quiet: ' + extra(fires.map((f) => f[0]), quiet));
const slowLive = live.filter((r) => r.f_all > 16700);
if (slowLive.length) console.log(`  slow beam frames (${slowLive.length}), extra: ` + extra(slowLive, quiet));
