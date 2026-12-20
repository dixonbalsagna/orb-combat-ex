#!/usr/bin/env node
// Lays out the finished one-click kit for Orb (Performance and Platform, A2). Text files only: no game, no program.
//   node docs/perf/pending/orb-one-click/build-one-click.mjs [--check]
// Copies the two game-side scripts into kit/ from where they live (the Deck bench's ocx_bench.gd, the probe's ocx_latency.gd). The bench's one on-screen line says "Deck" and "(A)"; for this kit
// those two phrases are replaced (nothing else changes), so the file in kit/ is not byte-equal to the Deck kit's: --check says whether kit/ matches what this would write.
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const repo = resolve(here, '..', '..', '..', '..');
const check = process.argv.includes('--check');
const read = (p) => readFileSync(p, 'utf8').replace(/\r\n/g, '\n');
const SWAPS = [
  ['then choose I understand, start (A).\\nThen put the Deck down: it runs about 8 minutes and closes by itself.', 'then choose I understand, start.\\nThen leave the PC alone unless you want to stop: it runs about 8 minutes and closes by itself.'],
];
let bench = read(join(repo, 'docs', 'perf', 'deck', 'kit', 'ocx_bench.gd'));
for (const [from, to] of SWAPS) {
  if (bench.split(from).length !== 2) throw new Error('anchor not found once in ocx_bench.gd: ' + from.slice(0, 60));
  bench = bench.replace(from, () => to);
}
const files = { 'ocx_bench.gd': bench, 'ocx_latency.gd': read(join(repo, 'docs', 'perf', 'latency', 'ocx_latency.gd')) };
let ok = true;
for (const [name, text] of Object.entries(files)) {
  const f = join(here, 'kit', name);
  const have = existsSync(f) ? read(f) : null;
  if (check) { if (have !== text) { ok = false; console.log(`${name}: differs from what the sources give`); } }
  else { writeFileSync(f, text); console.log(`${name}: written`); }
}
if (check) { console.log(ok ? 'kit/ matches its sources' : 'kit/ is stale: run without --check'); process.exit(ok ? 0 : 1); }
