#!/usr/bin/env node
// L13's second pass (Performance and Platform, 2026-11-29): what the matrix left open. Same quiet rule and retries as matrix.mjs.
//  1. the look's own script time (a build with the stopwatch hook: --timed);
//  2. the match's first frames with the look off against on, on the player's own start (--timed);
//  3. the iGPU at High twice more, interleaved with the commit before L3, to size the run-to-run spread (the matrix's own builds: --head, --prev).
//
//   node docs/perf/tools/look-cost/followup.mjs --head <site> --prev <site> --timed <site> --out <folder> [--max-wait-h 2]
import { spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, appendFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { cpuLoad } from '../../../../tools/machine/browser.mjs';

const here = dirname(fileURLToPath(import.meta.url));
const argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const HEAD = opt('--head'), PREV = opt('--prev'), TIMED = opt('--timed'), OUT = opt('--out'), MAXH = Number(opt('--max-wait-h', 2));
if (!HEAD || !PREV || !TIMED || !OUT) { console.error('usage: followup.mjs --head <site> --prev <site> --timed <site> --out <folder>'); process.exit(2); }
mkdirSync(OUT, { recursive: true });
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const godots = () => Number((spawnSync('powershell', ['-NoProfile', '-Command', '(Get-Process Godot* -ErrorAction SilentlyContinue | Measure-Object).Count'], { encoding: 'utf8', timeout: 30000 }).stdout || '0').trim()) || 0;
const log = (m) => { console.log(m); appendFileSync(join(OUT, 'followup.log'), `${new Date().toISOString()} ${m}\n`); };
const start = Date.now();
async function quiet() {
  let good = 0;
  for (;;) {
    const g = godots(), c = await cpuLoad(3000);
    if (g < 8 && c <= 50) good++; else good = 0;
    if (good >= 2) return true;
    if (Date.now() - start > MAXH * 3600e3) return false;
    await sleep(good ? 1000 : 60000);
  }
}
const measure = (name, site, look, igpu) => ({ name, args: [join(here, 'measure.mjs'), '--site', resolve(site), '--label', name, '--look', look, '--q', '2', ...(igpu ? ['--igpu'] : [])] });
const first = (name, look, igpu) => ({ name, args: [join(here, 'first-use.mjs'), '--site', resolve(TIMED), ...(look ? ['--look', look] : []), '--seconds', '150', ...(igpu ? ['--igpu'] : [])] });
const plan = [
  measure('script-igpu-blue_jump_sparks', TIMED, 'blue_jump_sparks', true),
  measure('script-igpu-black_plasma_waves', TIMED, 'black_plasma_waves', true),
  measure('script-dgpu-black_plasma_waves', TIMED, 'black_plasma_waves', false),
  first('start-igpu-off', '', true), first('start-igpu-blue_jump_sparks', 'blue_jump_sparks', true),
  first('start-dgpu-off', '', false), first('start-dgpu-blue_jump_sparks', 'blue_jump_sparks', false),
];
for (const round of [1, 2]) {
  plan.push(measure(`r${round}-prev`, PREV, 'off', true), measure(`r${round}-off`, HEAD, 'off', true));
  for (const look of ['blue_jump_sparks', 'black_plasma_waves', 'golden_cloud_atom_rain', 'orb_first_find']) plan.push(measure(`r${round}-${look}`, HEAD, look, true));
}
// 4. (--oldhash <site>: this alone) where a switch-off difference from the commit before L3 comes from: --rev head, the same with only the effect shaders as they were before, and the commit before.
const OLDHASH = opt('--oldhash');
if (OLDHASH) {
  plan.length = 0;
  for (const igpu of [true, false]) for (const round of [1, 2]) {
    const g = igpu ? 'igpu' : 'dgpu';
    plan.push(measure(`hash-${g}-r${round}-head`, HEAD, 'off', igpu), measure(`hash-${g}-r${round}-oldshaders`, OLDHASH, 'off', igpu), measure(`hash-${g}-r${round}-prev`, PREV, 'off', igpu));
  }
}
for (const r of plan) {
  const out = join(OUT, `${r.name}.json`);
  const valid = () => { try { return JSON.parse(readFileSync(out, 'utf8')).valid === true; } catch { return false; } };
  if (existsSync(out) && valid()) { log(`${r.name}: already valid`); continue; }
  for (let attempt = 0; attempt < 3 && !valid(); attempt++) {
    if (!(await quiet())) { log(`gave up waiting for a quiet machine at ${r.name}`); process.exit(3); }
    const x = spawnSync(process.execPath, [...r.args, '--out', out], { encoding: 'utf8', timeout: 1200000 });
    log(`${r.name} :: ${(x.stdout || x.stderr || '').trim().split('\n').pop()}`);
  }
}
log(`follow-up done: ${plan.length} in the plan`);
