#!/usr/bin/env node
// The look re-read's tables (Performance and Platform, 2026-11-30), from matrix.mjs's run files. Plain text; a missing or invalid run prints as "-", never as a number.
//   node docs/perf/tools/look-reread/tabulate.mjs <matrix folder>
import { existsSync, readFileSync } from 'node:fs';
import { join } from 'node:path';

const M = process.argv[2];
if (!M) { console.error('usage: tabulate.mjs <matrix folder>'); process.exit(2); }
const load = (n) => { const p = join(M, `${n}.json`); if (!existsSync(p)) return null; const r = JSON.parse(readFileSync(p, 'utf8')); return r.valid ? r : null; };
const LOOKS = ['blue_jump_sparks', 'black_plasma_waves', 'golden_cloud_atom_rain', 'orb_first_find'];
const LEVELS = [[2, 'High'], [1, 'Medium'], [0, 'Low']];
const avg = (a) => { const v = a.filter((x) => x !== null && x !== undefined); return v.length ? v.reduce((s, x) => s + x, 0) / v.length : null; };
const f = (x, n = 2) => (x === null || x === undefined || Number.isNaN(x) ? '-' : x.toFixed(n));
const sg = (x, n = 2) => (x === null || x === undefined ? '-' : (x >= 0 ? '+' : '') + x.toFixed(n));
const sub = (a, b) => (a === null || b === null ? null : a - b);
const list = (a, n = 1) => a.map((x) => (x === null ? '-' : sg(x, n))).join(' / ');
const out = ['Look re-read: old aura (prev) against new aura (head) on one commit. Web build, headless Chrome 1280x720, vsync off; clash scene, seed 12345, the Protagonist looked.',
  'Paused = the same picture (tick 301) drawn 359 times. Added = look minus the mean of the two look-off runs of the same block. ms. Two rounds listed as r1 / r2.'];
for (const [g, gname] of [['igpu', 'Built-in graphics'], ['dgpu', 'Graphics card']]) {
  out.push('', `${gname}: ${load(`${g}-q2-r1-off-a`)?.gpu || '?'}`);
  for (const [q, name] of LEVELS) {
    const rounds = [1, 2].filter((r) => existsSync(join(M, `${g}-q${q}-r${r}-off-a.json`)));
    if (!rounds.length) continue;
    const offs = rounds.map((r) => ['off-a', 'off-b'].map((t) => load(`${g}-q${q}-r${r}-${t}`)).filter(Boolean));
    const om = offs.map((o) => avg(o.map((x) => x.paused.frame_ms.mean))), o95 = offs.map((o) => avg(o.map((x) => x.paused.frame_ms.p95)));
    const oo = load(`${g}-q${q}-r1-off-old`);
    out.push(`${name}: look off ${offs.map((o) => o.map((x) => f(x.paused.frame_ms.mean)).join(' ')).join(' / ')} mean; old build off ${f(oo?.paused.frame_ms.mean)}; draws off ${offs[0][0]?.paused.draws ?? '-'} (old build ${oo?.paused.draws ?? '-'})`);
    out.push('look                      added mean old | added mean new | new - old, mean | added p95 old | added p95 new | p99 old     | p99 new     | draws o/n | script o/n ms');
    for (const look of LOOKS) {
      const get = (w) => rounds.map((r) => load(`${g}-q${q}-r${r}-${w}-${look}`));
      const o = get('old'), n = get('new');
      const am = (runs) => runs.map((x, i) => (x ? sub(x.paused.frame_ms.mean, om[i]) : null));
      const a95 = (runs) => runs.map((x, i) => (x ? sub(x.paused.frame_ms.p95, o95[i]) : null));
      const p99 = (runs) => runs.map((x) => (x ? f(x.paused.frame_ms.p99, 1) : '-')).join(' / ');
      const d = rounds.map((_, i) => (o[i] && n[i] ? n[i].paused.frame_ms.mean - o[i].paused.frame_ms.mean : null));
      const script = (runs) => f(avg(runs.map((x) => x?.lookScript?.msPerFrame ?? null)), 3);
      out.push(`${look.padEnd(26)}${list(am(o)).padEnd(15)}| ${list(am(n)).padEnd(15)}| ${list(d).padEnd(16)}| ${list(a95(o)).padEnd(14)}| ${list(a95(n)).padEnd(14)}| ${p99(o).padEnd(12)}| ${p99(n).padEnd(12)}| ${o[0]?.paused.draws ?? '-'}/${n[0]?.paused.draws ?? '-'}   | ${script(o)}/${script(n)}`);
    }
  }
}
out.push('', "Boot link on the player's own start (black_plasma_waves; the look's programs: asked at, built in, seconds / ms):");
for (const g of ['igpu', 'dgpu']) for (const w of ['old', 'new']) {
  const runs = [1, 2, 3].map((n) => load(`${g}-boot${n}-${w}`));
  out.push(`${g} ${w.padEnd(4)}${runs.map((r) => (r ? r.look_programs.map((p) => `${p.atS} s: ${p.buildMs} ms (blocked ${p.blockedMs})`).join(', ') + ` [all programs blocked ${r.allBlockedMs} ms of ${r.programs}]` : '-')).join(' | ')}`);
}
out.push('', "First use on the player's own start (vsync on):", 'run                                      first draw frame | worst in 2 s after | over 33 ms | look programs linked at | match start');
for (const g of ['igpu', 'dgpu']) for (const look of LOOKS) for (const w of ['old', 'new']) {
  const n = `${g}-first-${w}-${look}`, r = load(n);
  if (!r) { out.push(`${n.padEnd(41)}-`); continue; }
  out.push(`${n.padEnd(41)}${f(r.firstUse?.frameMs ?? null, 1).padStart(13)} ms | ${f(r.firstUse?.worstIn2s ?? null, 1).padStart(15)} ms | ${String(r.firstUse?.over33in2s ?? '-').padStart(10)} | ${(r.lookLinks.length ? (r.lookLinks[0].t / 1000).toFixed(1) + ' s' : 'none').padStart(23)} | ${(r.matchStartedAt / 1000).toFixed(1)} s`);
}
// the capture hook's start (every frame run): where the look's programs link now that the warm-up lists them
const count = (r, look) => { const all = (r.links || []).filter((l) => l.wait === undefined), ready = (r.linksAtReady || []).filter((l) => l.wait === undefined); return look ? [ready.filter((l) => l.look).length, all.filter((l) => l.look).length - ready.filter((l) => l.look).length] : [ready.length, all.length - ready.length]; };
out.push('', 'Capture hook start, programs linked before ready / after ready (first valid High run of round 1):');
for (const g of ['igpu']) for (const [tag, label] of [['off-a', 'new off'], ['off-old', 'old off'], ...LOOKS.flatMap((l) => [[`old-${l}`, `old ${l}`], [`new-${l}`, `new ${l}`]])]) {
  const r = load(`${g}-q2-r1-${tag}`);
  out.push(`${label.padEnd(34)}${r ? `all ${count(r).join(' / ')}; the look's ${count(r, true).join(' / ')}; moving first-draw worst ${r.firstUse?.worstIn2s ?? '-'} ms` : '-'}`);
}
console.log(out.join('\n'));
