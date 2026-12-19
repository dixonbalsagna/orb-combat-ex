// What the frames on half-second ticks cost, and the timed calls, from a run's CSV and notes (hook-spike.mjs): node spike-read.mjs <csv>
import fs from 'node:fs';
const p = process.argv[2];
const l = fs.readFileSync(p, 'utf8').trim().split('\n'); const h = l[0].split(',');
const rows = l.slice(1).map((x) => { const v = x.split(',').map(Number); return Object.fromEntries(h.map((k, i) => [k, v[i]])); });
const med = (a) => { const s = a.slice().sort((x, y) => x - y); return s.length ? s[s.length >> 1] : 0; };
const half = rows.filter((r) => r.tick % 30 === 0 && r.ticks === 1), rest = rows.filter((r) => r.tick % 30 !== 0 && r.ticks === 1);
const over = rows.filter((r) => r.f_all > 33400);
console.log(`${p.split('/').slice(-1)[0]}: ${rows.length} frames | over 33.4 ms ${over.length} (on a half-second tick ${over.filter((r) => r.tick % 30 === 0).length}) | median frame on half-second ticks ${(med(half.map((r) => r.f_all)) / 1000).toFixed(1)} ms, on others ${(med(rest.map((r) => r.f_all)) / 1000).toFixed(1)} ms | p95 ${(med([...half].map((r) => r.f_all).sort((a,b)=>a-b).slice(Math.floor(half.length*0.9))) / 1000).toFixed(1)} vs ${(med([...rest].map((r) => r.f_all).sort((a,b)=>a-b).slice(Math.floor(rest.length*0.9))) / 1000).toFixed(1)}`);
const parts = ['f_pre', 't_sim', 't_cam', 't_consume', 't_drained', 'd_anim', 'd_hud', 't_vfx', 't_rest', 'f_sync', 'f_view', 'v_tiles', 'g_copy', 'v_fighters', 'v_planet', 'f_hud_audio'];
const mean = (s, k) => s.reduce((a, r) => a + (r[k] || 0), 0) / s.length / 1000;
console.log('  extra on half-second ticks (mean ms, half minus rest): ' + parts.map((k) => [k, mean(half, k) - mean(rest, k)]).sort((a, b) => b[1] - a[1]).slice(0, 7).map(([k, v]) => `${k} +${v.toFixed(2)}`).join('  '));
const nf = fs.existsSync(p + '.notes.txt') ? fs.readFileSync(p + '.notes.txt', 'utf8').split('\n') : [];
const byName = {};
for (const x of nf) { const m = x.match(/^f(\d+) (\S+) (\d+) us(?: tick (\d+))?/); if (!m) continue; (byName[m[2]] ||= []).push({ f: +m[1], us: +m[3], tick: m[4] ? +m[4] : null }); }
for (const [k, v] of Object.entries(byName)) console.log(`  ${k.padEnd(12)} calls noted ${v.length}  median ${(med(v.map((r) => r.us)) / 1000).toFixed(1)} ms  worst ${(Math.max(...v.map((r) => r.us)) / 1000).toFixed(1)} ms${v[0].tick != null ? `  on tick%30==0: ${v.filter((r) => r.tick % 30 === 0).length}` : ''}`);
