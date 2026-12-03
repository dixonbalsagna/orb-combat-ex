#!/usr/bin/env node
// Frames with falling buildings against frames without (Performance and Platform, 2026-12-03). Reads frame-bench.mjs runs made with --save-rows on a build with the evlog hook
// (make-audit-sites.mjs variant burst), normally --scene collapse (a blast through the front row every 150 ticks).
//   node docs/perf/tools/burst-table.mjs run1.json [run2.json ...]
// A "burst" is the ticks with a staged blast (blast_us, hook-burststage.mjs) or a building_fall event, joined when 6 ticks or less apart; its window runs from 1 tick before to 3 after. "settling" is 4 to 60 ticks after a burst (dust and
// debris still up), "without" is everything else. Frame ms is one tick plus one drawn frame with vsync off; tick, fx and view are the game's own timers inside it.
import { readFileSync } from 'node:fs';
import { basename } from 'node:path';

const files = process.argv.slice(2);
if (!files.length) { console.error('give frame-bench run files made with --save-rows'); process.exit(2); }
const count = (ev, name) => { const m = String(ev).match(new RegExp(`(?:^| )${name}\\*(\\d+)`)); return m ? Number(m[1]) : 0; };
const mean = (a) => (a.length ? a.reduce((s, x) => s + x, 0) / a.length : NaN);
const pct = (a, p) => { if (!a.length) return NaN; const s = [...a].sort((x, y) => x - y); return s[Math.min(s.length - 1, Math.max(0, Math.ceil(p * s.length) - 1))]; };
const f = (x) => (Number.isFinite(x) ? x.toFixed(1) : '-');
const COLS = { frame: 1, tick: 2, fx: 3, view: 4 };

const all = [];   // per run: the bursts
for (const file of files) {
  const j = JSON.parse(readFileSync(file, 'utf8'));
  // one row a sim tick: the frames drawn while the tick stood still are added to its time, and its events counted once
  const rows = [];
  for (const r of j.frameRows || []) {
    const last = rows[rows.length - 1];
    if (last && last[0] === r[0]) { last[1] += r[1]; for (const c of [2, 3, 4, 5]) last[c] = Math.max(last[c] || 0, r[c] || 0); last[6] = last[6] || r[6]; } else rows.push([...r]);
  }
  console.log(`\n== ${basename(file)} | ${j.valid ? 'valid by load' : 'INVALID by load'} (${j.loadBefore?.all}/${j.loadAfter?.all}%) | ${(j.frameRows || []).length} frames over ${rows.length} ticks (${j.ticks_per_frame} ticks a frame) | quality ${(j.qualityLevels || []).join(',')} | ${j.error || j.failure || 'no error'}`);
  if (!rows.length) continue;
  const bursts = [];
  rows.forEach((r, i) => {
    const falls = count(r[6], 'building_fall'), stages = count(r[6], 'building_stage');
    const blast = count(r[6], 'blast_us') / 1000;
    if (!falls && !blast) return;
    const b = bursts[bursts.length - 1];
    if (b && i - b.last <= 6) { b.last = i; b.falls += falls; b.stages += stages; b.blast += blast; } else bursts.push({ first: i, last: i, falls, stages, blast });
  });
  const kind = rows.map(() => 'without');
  for (const b of bursts) for (let i = b.last + 4; i <= b.last + 60 && i < rows.length; i++) kind[i] = 'settling';
  for (const b of bursts) for (let i = Math.max(0, b.first - 1); i <= b.last + 3 && i < rows.length; i++) kind[i] = 'burst';
  console.log('ticks       n      time a tick mean / p50 / p95 / worst      tick mean / worst    fx mean / worst    view mean / worst');
  for (const k of ['without', 'settling', 'burst']) {
    const set = rows.filter((_, i) => kind[i] === k);
    const col = (c) => set.map((r) => r[COLS[c]]).filter(Number.isFinite);
    const mw = (c) => `${f(mean(col(c)))} / ${f(Math.max(...col(c)))}`;
    console.log(`${k.padEnd(9)} ${String(set.length).padStart(4)}   ${f(mean(col('frame')))} / ${f(pct(col('frame'), 0.5))} / ${f(pct(col('frame'), 0.95))} / ${f(Math.max(...col('frame')))}      ${mw('tick')}      ${mw('fx')}      ${mw('view')}`);
  }
  console.log('burst  at tick  falls  stages  blast calls ms  worst tick ms in window  (tick / fx / view in that tick)  particles at most');
  const list = bursts.map((b, n) => {
    let w = -1, parts = 0;
    for (let i = Math.max(0, b.first - 1); i <= b.last + 3 && i < rows.length; i++) { if (w < 0 || rows[i][1] > rows[w][1]) w = i; parts = Math.max(parts, rows[i][5] || 0); }
    const r = rows[w];
    console.log(`${String(n + 1).padStart(5)}  ${String(rows[b.first][0]).padStart(7)}  ${String(b.falls).padStart(5)}  ${String(b.stages).padStart(6)}  ${f(b.blast).padStart(10)}      ${f(r[1]).padStart(8)}               (${f(r[2])} / ${f(r[3])} / ${f(r[4])})            ${parts}`);
    return { at: rows[b.first][0], falls: b.falls, worst: r[1] };
  });
  all.push(list);
}
if (all.length > 1) {
  console.log('\n== across runs: each burst by its tick, the worst frame in each run (the sim is the same in every run)');
  const ticks = [...new Set(all.flat().map((b) => b.at))].sort((a, b) => a - b);
  for (const t of ticks) {
    const hit = all.map((l) => l.find((b) => b.at === t));
    const v = hit.filter(Boolean).map((b) => b.worst);
    console.log(`tick ${String(t).padStart(5)}  falls ${hit.find(Boolean).falls}  worst tick ${hit.map((b) => (b ? f(b.worst) : '-')).join(' / ')}  middle ${f(pct(v, 0.5))}`);
  }
}
