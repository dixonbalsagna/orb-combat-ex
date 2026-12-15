#!/usr/bin/env node
// The Pile-On scenes of Orb's newest build, in quiet windows (Performance and Platform, 2026-12-11). One program at a time, normal priority, every run time-limited.
//   node run-scenes.mjs --variant A=<folder> --variant B=<folder> [--variant C=<folder>] --out <NEW folder> [--reps 2] [--scenes fly-1p,fly-2p,brawl-1p,brawl-2p] [--seconds 120] [--wait-min 120]
// Folders come from prepare.mjs --frame --export. A scene is a pad (fly: flat out round the planet with the ring tilting; brawl: near the start town with heavies, so bodies go down
// into roofs) and a seat count (1p: one player and the pack; 2p: the LAN's two human seats). A run is VALID only if the machine's load was 60% or less and fewer than 8 Godot
// programs ran before and after; a disturbed run is taken again (up to 20 tries or the wait's end). Order rotates each repetition so no variant always goes first.
import { spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, writeFileSync, appendFileSync } from 'node:fs';
import { constants, setPriority } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const repo = resolve(here, '..', '..', '..', '..');
const argv = process.argv.slice(2);
const opts = (n) => argv.flatMap((x, i) => (x === n ? [argv[i + 1]] : []));
const opt = (n, d) => { const v = opts(n); return v.length ? v[0] : d; };
const VARIANTS = opts('--variant').map((v) => { const [n, f] = v.split('='); return [n, resolve(f)]; });
const OUT = opt('--out'), REPS = Number(opt('--reps', 2)), SECONDS = Number(opt('--seconds', 120)), BRAWL_SECONDS = Number(opt('--brawl-seconds', 180));   // the brawl runs longer: its roof contacts and houses down are the events
const EXTRA = opt('--extra', '').split(',').filter(Boolean);   // more arguments for the program, comma between (--extra=--join,--join-after=90)
const SCENES = opt('--scenes', 'fly-1p,fly-2p,brawl-1p,brawl-2p').split(',');
if (!VARIANTS.length || !OUT) { console.error('usage: run-scenes.mjs --variant A=<folder> ... --out <new folder>'); process.exit(2); }
// --below-normal: for work done while others run (the programs inherit it); never for a timing that is to be quoted
if (argv.includes('--below-normal')) setPriority(0, constants.priority.PRIORITY_BELOW_NORMAL);
const fwd = (p) => resolve(p).split('\\').join('/');
mkdirSync(OUT, { recursive: true });
const state = () => {
  const r = spawnSync('powershell', ['-NoProfile', '-Command', "(Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average; @(Get-Process | Where-Object { $_.ProcessName -like '*godot*' -or $_.ProcessName -like 'orb-combat-ex*' }).Count"], { encoding: 'utf8' });
  const [load, jobs] = r.stdout.trim().split(/\s+/).map(Number);
  return { load, jobs };
};
const sleep = (ms) => Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, ms);
const deadline = Date.now() + Number(opt('--wait-min', 0)) * 60000;
const quiet = () => { const s = state(); return s.load <= 45 && s.jobs < 8; };
const waitQuiet = () => { while (Date.now() < deadline) { if (quiet()) { sleep(15000); if (quiet()) return; } sleep(15000); } };
const logf = join(OUT, 'runs.txt');
const run = (name, folder, args, attempt = 1) => {
  waitQuiet();
  const before = state();
  const r = spawnSync('bash', [fwd(join(repo, 'tools', 'godot-run.sh')), '--program', fwd(join(folder, 'tree', 'build', 'win', 'orb-combat-ex.exe')), '--', ...args], { env: { ...process.env, ORB_RUN_DATA: fwd(join(folder, 'data')) }, encoding: 'utf8', maxBuffer: 1 << 26, timeout: (Math.max(SECONDS, BRAWL_SECONDS) + 240) * 1000 });
  const after = state();
  // A timing is taken on a screen a player has: the program prints the size it ran at, and anything under 1280 by 720 stops the whole set (the headless default is 64 by 64, 2026-12-12).
  const sizes = [...String(r.stdout || '').matchAll(/chase_frame: screen(?: at end)? (\d+)x(\d+)/g)].map((m) => [Number(m[1]), Number(m[2])]);
  if (sizes.length < 2 || sizes.some(([w, h]) => w < 1280 || h < 720)) {
    const why = `${name}: REFUSED, screen ${sizes.length ? sizes.map((s) => s.join('x')).join(' then ') : 'not reported'}; 1280x720 or larger is needed`;
    console.error(why);
    appendFileSync(logf, why + '\n');
    process.exit(1);
  }
  const valid = before.load <= 60 && after.load <= 60 && before.jobs < 8 && after.jobs < 8;
  const line = `${name}: exit ${r.status} | load ${before.load}%/${after.load}%, Godot ${before.jobs}/${after.jobs} | ${valid ? 'VALID' : 'INVALID'}${attempt > 1 ? ` (try ${attempt})` : ''}`;
  console.log(line);
  appendFileSync(logf, line + '\n');
  if (!valid && attempt < 20 && Date.now() < deadline) return run(name, folder, args, attempt + 1);
  return valid;
};
writeFileSync(logf, `started ${new Date().toISOString()}\n`);
for (let i = 1; i <= REPS; i++) {
  for (const scene of SCENES) {
    const [mode, seats] = scene.split('-');
    const order = i % 2 ? VARIANTS : VARIANTS.slice().reverse();
    for (const [name, folder] of order) {
      const file = join(OUT, `${name}-${scene}-r${i}.csv`);
      if (existsSync(file)) continue;
      run(`${name}-${scene}-r${i}`, folder, [`--out=${fwd(file)}`, `--seconds=${mode === 'brawl' ? BRAWL_SECONDS : SECONDS}`, `--mode=${mode}`, ...(seats === '2p' ? ['--lan'] : []), ...EXTRA]);
    }
  }
}
console.log('done');
