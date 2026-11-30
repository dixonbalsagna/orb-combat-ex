#!/usr/bin/env node
// The look re-read (Performance and Platform, 2026-11-30): old aura against new aura on one commit, in adjacent runs, with the look off round them. The most wanted numbers run first.
// Each run waits for a quiet machine (under 4 Godot jobs, load at most 50%) and is run again (up to twice) if it comes out invalid. One browser at a time.
//   node docs/perf/tools/look-reread/matrix.mjs --new <site> --old <site> --out <folder> [--max-wait-h 10] [--only substring]
import { spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, appendFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { cpuLoad } from '../../../../tools/machine/browser.mjs';

const here = dirname(fileURLToPath(import.meta.url));
const l13 = join(here, '..', 'look-cost');
const argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const NEW = opt('--new'), OLD = opt('--old'), OUT = opt('--out'), ONLY = opt('--only'), MAXH = Number(opt('--max-wait-h', 10));
if (!NEW || !OLD || !OUT) { console.error('usage: matrix.mjs --new <site> --old <site> --out <folder>'); process.exit(2); }
mkdirSync(OUT, { recursive: true });
const site = { new: resolve(NEW), old: resolve(OLD) };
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
const gpu = (igpu) => (igpu ? 'igpu' : 'dgpu');
const plan = [];
const frame = (igpu, q, round, which, look, tag) => plan.push({ name: `${gpu(igpu)}-q${q}-r${round}-${tag}`, args: [join(l13, 'measure.mjs'), '--site', site[which], '--label', `${gpu(igpu)}-q${q}-r${round}-${tag}`, '--look', look, '--q', String(q), ...(igpu ? ['--igpu'] : [])] });
// one block = one GPU, level and round: look off, each look old and new side by side (the order swapped every round), look off again
const block = (igpu, q, round) => {
  frame(igpu, q, round, 'new', 'off', 'off-a');
  if (round === 1) frame(igpu, q, round, 'old', 'off', 'off-old');
  for (const look of LOOKS) for (const which of round % 2 ? ['old', 'new'] : ['new', 'old']) frame(igpu, q, round, which, look, `${which}-${look}`);
  frame(igpu, q, round, 'new', 'off', 'off-b');
};
// first use and the boot's link, on the player's own start
const player = (igpu) => {
  for (let n = 1; n <= 3; n++) for (const which of n % 2 ? ['old', 'new'] : ['new', 'old']) plan.push({ name: `${gpu(igpu)}-boot${n}-${which}`, args: [join(here, 'boot-compile.mjs'), '--site', site[which], '--look', 'black_plasma_waves', ...(igpu ? ['--igpu'] : [])] });
  for (const look of LOOKS) for (const which of ['old', 'new']) plan.push({ name: `${gpu(igpu)}-first-${which}-${look}`, args: [join(l13, 'first-use.mjs'), '--site', site[which], '--look', look, '--seconds', '150', ...(igpu ? ['--igpu'] : [])] });
};
block(true, 2, 1); block(true, 1, 1); block(true, 0, 1);
player(true);
block(true, 2, 2); block(true, 1, 2); block(true, 0, 2);
player(false);
block(false, 2, 1); block(false, 1, 1); block(false, 0, 1);

for (const r of plan) {
  if (ONLY && !r.name.includes(ONLY)) continue;
  const out = join(OUT, `${r.name}.json`);
  const valid = () => { try { return JSON.parse(readFileSync(out, 'utf8')).valid === true; } catch { return false; } };
  if (existsSync(out) && valid()) { log(`${r.name}: already valid`); continue; }
  for (let attempt = 0; attempt < 3 && !valid(); attempt++) {
    if (!(await quiet())) { log(`gave up waiting for a quiet machine at ${r.name}`); process.exit(3); }
    const x = spawnSync(process.execPath, [...r.args, '--out', out], { encoding: 'utf8', timeout: 1200000 });
    log(`${r.name} :: ${(x.stdout || x.stderr || '').trim().split('\n').pop().slice(0, 400)}`);
  }
}
log(`re-read done: ${plan.length} in the plan`);
