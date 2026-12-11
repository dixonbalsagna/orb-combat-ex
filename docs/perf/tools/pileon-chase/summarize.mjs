#!/usr/bin/env node
// Reads chase_frame.gd's CSVs (Performance and Platform, 2026-12-10): each part's mean, p95, p99 and worst a frame, then what the slowest 1% of frames were made of.
//   node summarize.mjs <csv> [<csv> ...]
import { readFileSync } from 'node:fs';
const PARTS = [['f_all', "main's frame, all"], ['t_sim', '  sim step'], ['t_cam', '  camera step (a tick)'], ['t_consume', '  event readers (impact, audio)'], ['t_drained', '  drained listeners'], ['d_rig', '    split camera rig (a tick)'], ['d_planet', '    planet events'], ['d_anim', '    animation events'], ['d_hud', '    HUD events'], ['d_rest', '    haptics, feed'],
  ['t_vfx', '  VFX events'], ['t_rest', '  host, rest'], ['f_view', '  the picture (render_view)'], ['v_pre', '    sky, camera, cues'], ['v_sweep', '    building sweep'], ['v_planet', '    planet update'], ['v_tiles', '    tile ground'], ['g_params', '      shader numbers'], ['g_water', '      water marks'], ['g_foot', '      building feet'], ['g_scar', '      scars'], ['g_bowls', '      crater bowls'], ['g_select', '      tile choice (select)'], ['g_profile', '      ground profile'], ['g_cull', '      chunk culling'], ['g_ahead', '      look ahead'], ['g_keepoff', '      keep off-screen'], ['g_fill', '      field fill'],
  ['v_fighters', '    fighters (pose, animation)'], ['v_cues', '    occlusion, marks'], ['v_vfxlayer', '    VFX drawing'], ['v_beams', '    beams'], ['v_particles', '    particles'], ['f_hud_audio', '  HUD and audio']];
const ms = (v) => (v / 1000).toFixed(2).padStart(6);
for (const file of process.argv.slice(2)) {
  const lines = readFileSync(file, 'utf8').trim().split('\n');
  const head = lines[0].split(',');
  const rows = lines.slice(1).map((l) => { const v = l.split(',').map(Number); return Object.fromEntries(head.map((h, i) => [h, v[i]])); });
  const ticks = rows.reduce((a, r) => a + r.ticks, 0);
  console.log(`== ${file.split(/[\\/]/).pop()}: ${rows.length} frames, ${ticks} ticks, to wave ${rows[rows.length - 1].wave}`);
  console.log(`${'part'.padEnd(46)}   mean    p95    p99  worst   (ms a frame)`);
  for (const [k, name] of PARTS) {
    const s = rows.map((r) => r[k]).sort((a, b) => a - b);
    console.log(`${name.padEnd(46)} ${ms(s.reduce((a, b) => a + b, 0) / s.length)} ${ms(s[Math.floor(s.length * 0.95)])} ${ms(s[Math.floor(s.length * 0.99)])} ${ms(s[s.length - 1])}`);
  }
  if (rows[0].g_budget !== undefined) {
    const pct = (f) => (100 * rows.filter(f).length / rows.length).toFixed(1);
    console.log(`fill: ran urgent on ${pct((r) => r.g_urgent)}% of frames, budget mean ${ms(rows.reduce((a, r) => a + r.g_budget, 0) / rows.length).trim()} ms; main's frame over 13.7 ms on ${pct((r) => r.f_all > 13700)}% and over 16.7 ms on ${pct((r) => r.f_all > 16700)}%`);
  }
  const slow = [...rows].sort((a, b) => b.f_all - a.f_all).slice(0, Math.max(1, Math.floor(rows.length / 100)));
  const mean = (set, k) => set.reduce((a, r) => a + r[k], 0) / set.length;
  console.log(`slowest 1% (${slow.length} frames), mean ms above the average frame, largest first:`);
  const over = PARTS.filter(([k]) => k !== 'f_all' && k !== 'f_view' && k !== 'v_tiles' && k !== 't_drained').map(([k, name]) => [mean(slow, k) - mean(rows, k), name.trim()]).sort((a, b) => b[0] - a[0]).slice(0, 5);
  for (const [d, name] of over) console.log(`  +${(d / 1000).toFixed(2)} ${name}`);
}
