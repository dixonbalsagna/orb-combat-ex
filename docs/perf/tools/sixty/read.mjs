#!/usr/bin/env node
// Reads the CSVs of the 60 plan's first step (Performance and Platform, 2026-12-22): the effects step piece by piece (a tick), the bodies posed and posed but shown in no
// picture, and the view update's parts (a frame). Times in ms; mean, and the 95th of the frames.
//   node docs/perf/tools/sixty/read.mjs <run.csv>...
import { readFileSync } from 'node:fs';
const load = (p) => {
  const [head, ...lines] = readFileSync(p, 'utf8').trim().split(/\r?\n/);
  const cols = head.split(',');
  return lines.map((l) => Object.fromEntries(l.split(',').map((v, i) => [cols[i], Number(v)])));
};
const sum = (rows, f) => rows.reduce((a, r) => a + f(r), 0);
const pct = (xs, q) => { const s = [...xs].sort((a, b) => a - b); return s.length ? s[Math.min(s.length - 1, Math.floor(s.length * q))] : 0; };
const ms = (v) => (v / 1000).toFixed(3);
const EFFECTS = ['t_cam', 'x_feed', 'x_filter', 'x_fxv', 'x_impact', 'x_audio', 'd_rig', 'd_planet', 'd_anim', 'd_hud', 'd_rest', 't_vfx', 'x_flash_owners', 'x_flash_asks', 'x_horde', 'x_hub'];
const VIEW = ['f_view', 'v_pre', 'v_sweep', 'v_planet', 'v_tiles', 'g_fill', 'v_fighters', 'v_cues', 'v_vfxlayer', 'v_beams', 'v_particles', 'f_sync', 'f_pre', 'f_hud_audio', 'f_all'];
for (const path of process.argv.slice(2)) {
  const rows = load(path);
  const ticks = sum(rows, (r) => r.ticks);
  const one = rows.filter((r) => r.ticks === 1);
  console.log(`\n${path.replace(/.*[\\/]/, '')}: ${rows.length} frames, ${ticks} ticks, ${(100 * one.length / rows.length).toFixed(0)}% one tick, last wave ${rows.at(-1).wave}, panes a frame ${(sum(rows, (r) => r.n_panes) / rows.length).toFixed(2)}`);
  const whole = (r) => EFFECTS.reduce((a, k) => a + r[k], 0);
  console.log('effects step            ms a tick   p95 (one-tick frames)');
  for (const k of EFFECTS) console.log(`  ${k.padEnd(20)} ${ms(sum(rows, (r) => r[k]) / ticks).padStart(8)}   ${ms(pct(one.map((r) => r[k]), 0.95)).padStart(8)}`);
  console.log(`  ${'all of them'.padEnd(20)} ${ms(sum(rows, whole) / ticks).padStart(8)}   ${ms(pct(one.map(whole), 0.95)).padStart(8)}`);
  for (const k of ['t_sim', 'x_capture', 'x_ticked']) console.log(`  ${(k + ' (outside)').padEnd(20)} ${ms(sum(rows, (r) => r[k]) / ticks).padStart(8)}   ${ms(pct(one.map((r) => r[k]), 0.95)).padStart(8)}`);
  console.log('a frame                 mean ms     p95');
  for (const k of VIEW) console.log(`  ${k.padEnd(20)} ${ms(sum(rows, (r) => r[k]) / rows.length).padStart(8)}   ${ms(pct(rows.map((r) => r[k]), 0.95)).padStart(8)}`);
  const posed = sum(rows, (r) => r.b_posed), unseen = sum(rows, (r) => r.b_unseen), n = rows.length;
  console.log(`bodies: ${(sum(rows, (r) => r.b_all) / n).toFixed(1)} in the match, ${(posed / n).toFixed(1)} posed a frame, ${(unseen / n).toFixed(1)} of them in no picture (${(100 * unseen / Math.max(1, posed)).toFixed(0)}%); frames with none unseen ${(100 * rows.filter((r) => r.b_unseen === 0).length / n).toFixed(0)}%; unseen p50 ${pct(rows.map((r) => r.b_unseen), 0.5)}, p95 ${pct(rows.map((r) => r.b_unseen), 0.95)}`);
  console.log(`  body update, ms a frame: shown ${ms(sum(rows, (r) => r.u_on) / n)} (of it pose solve ${ms(sum(rows, (r) => r.s_on) / n)}), unshown ${ms(sum(rows, (r) => r.u_off) / n)} (solve ${ms(sum(rows, (r) => r.s_off) / n)})`);
  console.log(`  a body: shown ${ms(sum(rows, (r) => r.u_on) / Math.max(1, posed - unseen))} ms, unshown ${ms(sum(rows, (r) => r.u_off) / Math.max(1, unseen))} ms`);
}
