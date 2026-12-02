#!/usr/bin/env node
// Tables from matrix-cost.mjs's runs (Performance and Platform, 2026-12-01). For each group, chip, level and scene: the paused frame's mean and median ms per arm (the average over the rounds), then
// what each step adds or saves: wide minus off (what the landed width costs), cost minus off (what is left after VFX's cut), cost minus wide (what the cut saves), carry minus cost. The median is printed
// beside the mean because the 95th percentile of a sync-off reading near 16.7 ms is false (beam-width-2026-12-01.md); no p95 is printed. Only valid runs; a pair frozen on different ticks is named and left out.
//   node docs/perf/tools/beam-width/tabulate-cost.mjs <runs folder>
import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';

const dir = process.argv[2];
if (!dir) { console.error('usage: tabulate-cost.mjs <runs folder>'); process.exit(2); }
const cells = new Map(), bad = [];
for (const f of readdirSync(dir)) {
  const m = /^(\w+?)-(igpu|dgpu)-q(\d)-r(\d)-(flight|struggle)-(\w+)\.json$/.exec(f);
  if (!m) continue;
  const j = JSON.parse(readFileSync(join(dir, f), 'utf8'));
  if (!j.valid) { bad.push(f); continue; }
  const [, group, gpu, q, round, scene, arm] = m;
  const key = `${group} ${gpu} q${q} ${scene}`;
  if (!cells.has(key)) cells.set(key, {});
  (cells.get(key)[round] ||= {})[arm] = j;
}
const avg = (a) => a.reduce((s, x) => s + x, 0) / a.length;
const sg = (x) => `${x >= 0 ? '+' : ''}${x.toFixed(2)}`;
const STEPS = [['wide', 'off', 'wide-off'], ['cost', 'off', 'cost-off'], ['cost', 'wide', 'cost-wide'], ['carry', 'cost', 'carry-cost']];
console.log('cell | mean ms per arm | median ms per arm | steps: mean (each round) / median | draws per arm | drawn half-widths per arm');
for (const [key, rounds] of cells) {
  const rs = Object.keys(rounds).sort();
  const arms = ['off', 'wide', 'cost', 'carry'].filter((a) => rs.some((r) => rounds[r][a]));
  const val = (arm, k) => { const v = rs.filter((r) => rounds[r][arm]).map((r) => rounds[r][arm].paused.frame_ms[k]); return v.length ? avg(v) : null; };
  const ticks = new Set(rs.flatMap((r) => arms.filter((a) => rounds[r][a]).map((a) => rounds[r][a].at.tick)));
  const row = [key, arms.map((a) => `${a} ${val(a, 'mean').toFixed(2)}`).join(', '), arms.map((a) => `${a} ${val(a, 'p50').toFixed(2)}`).join(', ')];
  const steps = [];
  for (const [a, b, label] of STEPS) {
    const pairs = rs.filter((r) => rounds[r][a] && rounds[r][b]);
    if (!pairs.length) continue;
    const d = pairs.map((r) => rounds[r][a].paused.frame_ms.mean - rounds[r][b].paused.frame_ms.mean);
    const d50 = pairs.map((r) => rounds[r][a].paused.frame_ms.p50 - rounds[r][b].paused.frame_ms.p50);
    steps.push(`${label} ${sg(avg(d))} (${d.map(sg).join(', ')}) / ${sg(avg(d50))}`);
  }
  row.push(steps.join('; '));
  const first = rounds[rs[0]];
  row.push(arms.map((a) => `${a} ${first[a] ? first[a].paused.draws : '-'}`).join(', '));
  row.push(arms.map((a) => `${a} ${first[a] ? JSON.stringify(first[a].at.bw.halves) : '-'}`).join(', '));
  console.log(row.join(' | ') + (ticks.size > 1 ? `  [CAUTION: frozen on ticks ${[...ticks].join(', ')}]` : ''));
}
if (bad.length) console.log(`invalid, not counted (${bad.length}): ${bad.join(' ')}`);
