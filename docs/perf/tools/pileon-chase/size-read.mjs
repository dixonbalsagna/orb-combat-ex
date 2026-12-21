#!/usr/bin/env node
// Reads the folder of size-mem.mjs runs: per run the build time and memory, and the per-frame means and p95 of the frame's parts (microseconds in the csv, shown in ms) after the first 600 frames.
//   node size-read.mjs <folder with <size>-r<N>.json and .json.csv> [--skip 600]
import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
const dir = process.argv[2];
const skip = Number(process.argv.includes('--skip') ? process.argv[process.argv.indexOf('--skip') + 1] : 600);
const KEYS = ['wall_us', 't_sim', 'f_view', 'v_planet', 'v_tiles', 'g_params', 'g_water', 'g_foot', 'g_scar', 'g_bowls', 'g_select', 'g_profile', 'g_cull', 'g_ahead', 'g_keepoff', 'g_fill', 'v_fighters', 'v_vfxlayer', 'v_particles', 'f_hud_audio'];
const q = (a, p) => { const s = a.slice().sort((x, y) => x - y); return s[Math.min(s.length - 1, Math.floor(p * s.length))]; };
const ms = (x) => (x / 1000).toFixed(2);
for (const f of readdirSync(dir).filter((x) => /-r\d+\.json$/.test(x)).sort()) {
  const j = JSON.parse(readFileSync(join(dir, f), 'utf8'));
  const rows = readFileSync(join(dir, `${f}.csv`), 'utf8').trim().split('\n');
  const h = rows[0].split(',');
  const col = (k) => h.indexOf(k);
  const body = rows.slice(1 + skip).map((r) => r.split(',').map(Number));
  console.log(`${f.replace('.json', '')}: ${j.valid ? 'VALID' : 'INVALID'} built ${(j.launchToBuiltMs / 1000).toFixed(1)} s | private at built ${j.atBuiltPrivateMB} MB, max ${j.maxPrivateMB}, peak working set ${j.peakWorkingSetMB} | frames ${body.length}`);
  const parts = KEYS.filter((k) => col(k) >= 0).map((k) => { const v = body.map((r) => r[col(k)]); return `${k} ${ms(v.reduce((a, b) => a + b, 0) / v.length)}/${ms(q(v, 0.95))}`; });
  console.log('   mean/p95 ms: ' + parts.join(', '));
}
