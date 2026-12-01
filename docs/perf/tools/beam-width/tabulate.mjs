#!/usr/bin/env node
// Tables from the beam-width runs (Performance and Platform, 2026-11-30): for each group, chip, quality level and scene, the paused frame's mean ms for main and for the park, and what the park adds
// (the average over the rounds, with each round's own difference). Only valid runs; an arm whose sim state differs from its twin (another frozen tick) is named and left out.
//   node docs/perf/tools/beam-width/tabulate.mjs <runs folder>
import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';

const dir = process.argv[2];
if (!dir) { console.error('usage: tabulate.mjs <runs folder>'); process.exit(2); }
const runs = new Map(), bad = [];
for (const f of readdirSync(dir)) {
  const m = /^(\w+)-(igpu|dgpu)-q(\d)-r(\d)-(flight|struggle)-(main|park)\.json$/.exec(f);
  if (!m) continue;
  const j = JSON.parse(readFileSync(join(dir, f), 'utf8'));
  if (!j.valid) { bad.push(f); continue; }
  const [, group, gpu, q, round, scene, arm] = m;
  const key = `${group} ${gpu} q${q} ${scene}`;
  if (!runs.has(key)) runs.set(key, {});
  (runs.get(key)[round] ||= {})[arm] = j;
}
const avg = (a) => a.reduce((s, x) => s + x, 0) / a.length;
console.log('group chip level scene | main ms | park ms | added mean (each round) | added p95 | draws main/park | drawn half-widths main / park');
for (const [key, rounds] of runs) {
  const pairs = [];
  for (const r of Object.keys(rounds).sort()) {
    const { main, park } = rounds[r];
    if (!main || !park) continue;
    if (main.at.tick !== park.at.tick) { console.log(`${key} r${r}: the arms froze at different ticks (${main.at.tick}, ${park.at.tick}): left out`); continue; }
    pairs.push({ main, park });
  }
  if (!pairs.length) { console.log(`${key} | no valid pair`); continue; }
  const m = (arm, k) => avg(pairs.map((p) => p[arm].paused.frame_ms[k]));
  const d = pairs.map((p) => p.park.paused.frame_ms.mean - p.main.paused.frame_ms.mean);
  const one = pairs[0];
  console.log(`${key} | ${m('main', 'mean').toFixed(2)} | ${m('park', 'mean').toFixed(2)} | ${avg(d) >= 0 ? '+' : ''}${avg(d).toFixed(2)} (${d.map((x) => x.toFixed(2)).join(', ')}) | ${(m('park', 'p95') - m('main', 'p95')).toFixed(2)} | ${one.main.paused.draws}/${one.park.paused.draws} | ${JSON.stringify(one.main.at.bw.halves)} / ${JSON.stringify(one.park.at.bw.halves)}`);
}
if (bad.length) console.log(`invalid, not counted (${bad.length}): ${bad.join(' ')}`);
