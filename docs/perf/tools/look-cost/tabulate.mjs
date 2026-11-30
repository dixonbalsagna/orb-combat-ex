#!/usr/bin/env node
// The L13 tables (Performance and Platform, 2026-11-29), from the run files of matrix.mjs and followup.mjs. Prints plain text; nothing is dropped silently (an invalid run prints as such).
//   node docs/perf/tools/look-cost/tabulate.mjs <matrix folder> <followup folder>
import { existsSync, readFileSync } from 'node:fs';
import { join } from 'node:path';

const [M, F] = process.argv.slice(2);
if (!M || !F) { console.error('usage: tabulate.mjs <matrix folder> <followup folder>'); process.exit(2); }
const load = (dir, n) => { const p = join(dir, `${n}.json`); if (!existsSync(p)) return null; const r = JSON.parse(readFileSync(p, 'utf8')); return r.valid ? r : null; };
const LOOKS = ['blue_jump_sparks', 'black_plasma_waves', 'golden_cloud_atom_rain', 'orb_first_find'];
const f = (x, n = 2) => (x === null || x === undefined || Number.isNaN(x) ? '-' : x.toFixed(n));
const sg = (x) => (x === null ? '-' : (x >= 0 ? '+' : '') + x.toFixed(2));
const avg = (a) => (a.length ? a.reduce((s, x) => s + x, 0) / a.length : null);
const out = [];
const gpu = (igpu) => load(M, `${igpu}-q2-off-a`)?.gpu || '?';
out.push('L13: cost of the Look Profile trial (L3), web build of 31e7813d, headless Chrome 1280x720, vsync off; the clash scene, seed 12345, one fighter looked (the Protagonist).');
out.push('Paused = the same picture (tick 301) drawn 359 times. Added = look minus the mean of the two look-off runs beside it. ms.');
for (const g of ['igpu', 'dgpu']) {
  out.push('', `${g === 'igpu' ? 'Built-in graphics' : 'Graphics card'}: ${gpu(g)}`);
  out.push('level   look                      mean   added | p95    added | p99   | draws (paused) | moving p50 | view script p50');
  for (const [q, name] of [[2, 'High'], [1, 'Medium'], [0, 'Low']]) {
    const offs = ['off-a', 'off-b'].map((o) => load(M, `${g}-q${q}-${o}`)).filter(Boolean);
    const om = avg(offs.map((r) => r.paused.frame_ms.mean)), o95 = avg(offs.map((r) => r.paused.frame_ms.p95));
    for (const [n, r] of [...['off-a', 'off-b', ...LOOKS].map((n) => [n, load(M, `${g}-q${q}-${n}`)])]) {
      if (!r) { out.push(`${name.padEnd(8)}${n.padEnd(26)}no valid run`); continue; }
      const p = r.paused.frame_ms, isLook = LOOKS.includes(n);
      out.push(`${name.padEnd(8)}${n.padEnd(26)}${f(p.mean).padStart(5)}  ${(isLook ? sg(p.mean - om) : '').padStart(6)} | ${f(p.p95, 1).padStart(5)} ${(isLook ? sg(p.p95 - o95) : '').padStart(6)} | ${f(p.p99, 1).padStart(5)} | ${String(r.paused.draws).padStart(14)} | ${f(r.moving.frame_ms.p50, 1).padStart(10)} | ${f(r.moving.view_ms.p50, 1)}`);
    }
  }
}
out.push('', 'Built-in graphics, High, two more rounds (follow-up; added = against that round\'s own look-off run):', 'look                      added mean r1 / r2 | added p95 r1 / r2 | p99 r1 / r2');
for (const look of ['off', ...LOOKS, 'prev']) {
  const cells = [1, 2].map((n) => ({ r: load(F, `r${n}-${look}`), o: load(F, `r${n}-off`) }));
  out.push(`${look.padEnd(26)}${cells.map((c) => (c.r && c.o ? sg(c.r.paused.frame_ms.mean - c.o.paused.frame_ms.mean) : '-')).join(' / ').padEnd(19)}| ${cells.map((c) => (c.r && c.o ? sg(c.r.paused.frame_ms.p95 - c.o.paused.frame_ms.p95) : '-')).join(' / ').padEnd(18)}| ${cells.map((c) => (c.r ? f(c.r.paused.frame_ms.p99, 1) : '-')).join(' / ')}`);
}
out.push('', "The look's own script (a stopwatch round its per-pane update, 599 frames):");
for (const n of ['script-igpu-blue_jump_sparks', 'script-igpu-black_plasma_waves', 'script-dgpu-black_plasma_waves']) {
  const r = load(F, n);
  out.push(r && r.lookScript ? `${n.padEnd(34)}${f(r.lookScript.msPerFrame, 3)} ms a frame (${r.lookScript.calls} calls in ${r.lookScript.frames} frames; ${r.moving.lookFrames} frames drew it)` : `${n}: no valid run`);
}
out.push('', "First use on the player's own start (vsync on; staged boot, then a match with the computer on both slots):");
out.push('run                                   look program linked | match start | first draw frame | worst in 2 s after | over 33 ms');
const firsts = [...['igpu', 'dgpu'].flatMap((g) => LOOKS.map((l) => [M, `${g}-first-${l}`])), ...['start-igpu-off', 'start-igpu-blue_jump_sparks', 'start-dgpu-off', 'start-dgpu-blue_jump_sparks'].map((n) => [F, n])];
for (const [d, n] of firsts) {
  const r = load(d, n);
  if (!r) { out.push(`${n}: no valid run`); continue; }
  const link = r.lookLinks.length ? `${(r.lookLinks[0].t / 1000).toFixed(1)} s` : 'none';
  out.push(`${n.padEnd(38)}${link.padStart(19)} | ${(r.matchStartedAt / 1000).toFixed(1).padStart(9)} s | ${r.firstUse ? f(r.firstUse.frameMs, 1).padStart(13) + ' ms' : '-'.padStart(16)} | ${r.firstUse ? f(r.firstUse.worstIn2s, 1).padStart(15) + ' ms' : '-'.padStart(18)} | ${r.firstUse ? r.firstUse.over33in2s : '-'}${r.matchStart ? `   (the match's first 120 frames, worst ${r.matchStart.worstMs} ms at tick ${r.matchStart.tick})` : ''}`);
}
const hashRuns = (g, k) => [1, 2].map((n) => load(F, `hash-${g}-r${n}-${k}`)).filter(Boolean);
if (hashRuns('igpu', 'head').length) {
  out.push('', 'Look switch OFF: this build, this build with only the effect shaders as they were before, and the commit before L3 (paused mean ms, two rounds):');
  for (const g of ['igpu', 'dgpu']) for (const k of ['head', 'oldshaders', 'prev']) out.push(`${g}  ${k.padEnd(12)}${hashRuns(g, k).map((r) => f(r.paused.frame_ms.mean)).join(' / ')}`);
}
console.log(out.join('\n'));
