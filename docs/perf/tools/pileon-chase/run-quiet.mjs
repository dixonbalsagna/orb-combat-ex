#!/usr/bin/env node
// The Pile-On chase's quiet-window readings (Performance and Platform, 2026-12-10). Takes about 6 minutes. One program at a time, at normal priority.
//   node run-quiet.mjs --sim <pc folder, prepare.mjs --export> --frame <pf folder, prepare.mjs --frame --export> [--after <the same with --patch>] --out <NEW folder> [--reps 2]
// Before and after each run: the machine's load and the Godot processes. A run with load over 60% or 8 or more Godot processes is written as INVALID and not for quoting.
import { spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const repo = resolve(here, '..', '..', '..', '..');
const argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const AFTER = opt('--after'), SIM = opt('--sim'), FRAME = opt('--frame'), OUT = opt('--out'), REPS = Number(opt('--reps', 2));
if (!FRAME || !OUT) { console.error('usage: run-quiet.mjs --sim <folder> --frame <folder> --out <new folder>'); process.exit(2); }
const fwd = (p) => resolve(p).split('\\').join('/');
mkdirSync(OUT, { recursive: true });
const state = () => {
  const r = spawnSync('powershell', ['-NoProfile', '-Command', "(Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average; @(Get-Process | Where-Object { $_.ProcessName -like '*godot*' -or $_.ProcessName -like 'orb-combat-ex*' }).Count"], { encoding: 'utf8' });
  const [load, jobs] = r.stdout.trim().split(/\s+/).map(Number);
  return { load, jobs };
};
const sleep = (ms) => Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, ms);
const WAIT_MIN = Number(opt('--wait-min', 0));   // wait up to this long, in all, for a quiet machine; a disturbed run is taken again until it is clean or the time is up
const deadline = Date.now() + WAIT_MIN * 60000;
const quiet = () => { const s = state(); return s.load <= 45 && s.jobs < 8; };
const waitQuiet = () => { while (Date.now() < deadline) { if (quiet()) { sleep(20000); if (quiet()) return; } sleep(20000); } };
const run = (name, folder, args, attempt = 1) => {
  waitQuiet();
  const before = state();
  const r = spawnSync('bash', [fwd(join(repo, 'tools', 'godot-run.sh')), '--program', fwd(join(folder, 'tree', 'build', 'win', 'orb-combat-ex.exe')), '--', ...args], { env: { ...process.env, ORB_RUN_DATA: fwd(join(folder, 'data')) }, encoding: 'utf8', maxBuffer: 1 << 26, timeout: 600000 });
  const after = state();
  const valid = before.load <= 60 && after.load <= 60 && before.jobs < 8 && after.jobs < 8;
  const line = `${name}: exit ${r.status} (139 after the file is written is the headless program's crash on quit) | load ${before.load}%/${after.load}%, Godot ${before.jobs}/${after.jobs} | ${valid ? 'VALID' : 'INVALID'}`;
  console.log(line);
  if (!valid && attempt < 20 && Date.now() < deadline) return run(name, folder, args, attempt + 1);
  return line;
};
const log = [];
for (let i = 1; i <= REPS; i++) {
  if (SIM) log.push(run(`sim-r${i}`, resolve(SIM), [`--out=${fwd(join(OUT, `sim-r${i}.txt`))}`, '--ticks=7200']));   // the LAN path's snapshots and rewinds
  const pair = [['frame', FRAME], ...(AFTER ? [['after', AFTER]] : [])];
  for (const [name, folder] of (i % 2 ? pair : pair.slice().reverse())) log.push(run(`${name}-r${i}`, resolve(folder), [`--out=${fwd(join(OUT, `${name}-r${i}.csv`))}`, '--seconds=120']));
}
const csvs = ['frame', 'after'].flatMap((n) => Array.from({ length: REPS }, (_, i) => join(OUT, `${n}-r${i + 1}.csv`))).filter(existsSync);
const sum = spawnSync('node', [join(here, 'summarize.mjs'), ...csvs], { encoding: 'utf8' }).stdout;
writeFileSync(join(OUT, 'summary.txt'), log.join('\n') + '\n\n' + Array.from({ length: SIM ? REPS : 0 }, (_, i) => `== sim-r${i + 1}\n` + (existsSync(join(OUT, `sim-r${i + 1}.txt`)) ? readFileSync(join(OUT, `sim-r${i + 1}.txt`), 'utf8') : 'not written\n')).join('') + '\n' + sum);
console.log('written ' + join(OUT, 'summary.txt'));
