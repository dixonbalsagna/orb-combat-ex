#!/usr/bin/env node
// The whole L13 matrix (Performance and Platform, 2026-11-29): every look at every level on both GPUs, with the look off between them, each run held back until the machine is quiet
// (under 4 Godot jobs, load at most 60%) and run again (up to twice) if it came out invalid. One browser at a time.
//
//   node docs/perf/tools/look-cost/matrix.mjs --head <built head site> [--prev <built site of the commit before L3>] --out <scratch folder> [--max-wait-h 6] [--only substring]
import { spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, appendFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { cpuLoad } from '../../../../tools/machine/browser.mjs';

const here = dirname(fileURLToPath(import.meta.url));
const argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const HEAD = opt('--head'), PREV = opt('--prev'), OUT = opt('--out'), ONLY = opt('--only'), MAXH = Number(opt('--max-wait-h', 6));
if (!HEAD || !OUT) { console.error('usage: matrix.mjs --head <site> [--prev <site>] --out <folder>'); process.exit(2); }
mkdirSync(OUT, { recursive: true });
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const godots = () => Number((spawnSync('powershell', ['-NoProfile', '-Command', '(Get-Process Godot* -ErrorAction SilentlyContinue | Measure-Object).Count'], { encoding: 'utf8', timeout: 30000 }).stdout || '0').trim()) || 0;
const log = (m) => { console.log(m); appendFileSync(join(OUT, 'matrix.log'), `${new Date().toISOString()} ${m}\n`); };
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
const LOOKS = ['blue_jump_sparks', 'black_plasma_waves', 'golden_cloud_atom_rain', 'orb_first_find'];
const plan = [];
for (const igpu of [true, false]) {
  const g = igpu ? 'igpu' : 'dgpu';
  if (PREV) plan.push({ name: `${g}-q2-prev`, site: PREV, look: 'off', q: 2, igpu });
  for (const q of [2, 1, 0]) {
    // off, two looks, off, two looks: the look-off reading brackets the others
    plan.push({ name: `${g}-q${q}-off-a`, look: 'off', q, igpu }, { name: `${g}-q${q}-${LOOKS[0]}`, look: LOOKS[0], q, igpu }, { name: `${g}-q${q}-${LOOKS[1]}`, look: LOOKS[1], q, igpu },
      { name: `${g}-q${q}-off-b`, look: 'off', q, igpu }, { name: `${g}-q${q}-${LOOKS[2]}`, look: LOOKS[2], q, igpu }, { name: `${g}-q${q}-${LOOKS[3]}`, look: LOOKS[3], q, igpu });
  }
}
// the first use on the player's own start (the look compiled by the boot or not, and the worst frame in the 2 s after it first draws), per look and GPU
for (const igpu of [true, false]) for (const look of LOOKS) plan.push({ name: `${igpu ? 'igpu' : 'dgpu'}-first-${look}`, first: true, look, igpu });
let done = 0;
for (const r of plan) {
  if (ONLY && !r.name.includes(ONLY)) continue;
  const out = join(OUT, `${r.name}.json`);
  const valid = () => { try { return JSON.parse(readFileSync(out, 'utf8')).valid === true; } catch { return false; } };
  if (existsSync(out) && valid()) { log(`${r.name}: already valid`); continue; }
  for (let attempt = 0; attempt < 3 && !valid(); attempt++) {
    if (!(await quiet())) { log(`gave up waiting for a quiet machine at ${r.name}`); process.exit(3); }
    const args = r.first
      ? [join(here, 'first-use.mjs'), '--site', resolve(HEAD), '--look', r.look, '--seconds', '150', ...(r.igpu ? ['--igpu'] : []), '--out', out]
      : [join(here, 'measure.mjs'), '--site', resolve(r.site || HEAD), '--label', r.name, '--look', r.look, '--q', String(r.q), ...(r.igpu ? ['--igpu'] : []), '--out', out];
    const x = spawnSync(process.execPath, args, { encoding: 'utf8', timeout: 1200000 });
    log((x.stdout || x.stderr || '').trim().split('\n').pop());
  }
  done++;
}
log(`matrix done: ${done} configs run, ${plan.length} in the plan`);
