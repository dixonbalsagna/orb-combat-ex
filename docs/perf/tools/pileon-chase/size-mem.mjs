#!/usr/bin/env node
// The native process's memory and its build time at a planet size (Performance and Platform, 2026-12-21; ADR 0016 plan, section 2). One exported scratch program of
// prepare.mjs --frame --export, one run at a time, below-normal, quiet check first. Samples the engine's own process (found by its command line holding this program's path: read
// only, nothing is stopped by name) every second: private bytes, working set and the OS's peak working set; stamps each line the program prints, so "screen 1280x720" (the match is
// built and drawing) gives the time from launch to a built match.
//   node size-mem.mjs --folder <prepare.mjs --out folder> --size small|medium|big --out <NEW json> [--mode brawl] [--seconds 60] [--seed 77] [--wait-min 0]
import { spawn, spawnSync } from 'node:child_process';
import { existsSync, writeFileSync } from 'node:fs';
import { constants, setPriority } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const repo = resolve(here, '..', '..', '..', '..');
const argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const folder = opt('--folder'), size = opt('--size'), out = opt('--out');
if (!folder || !size || !out) { console.error('usage: size-mem.mjs --folder <dir> --size <name> --out <new json>'); process.exit(2); }
if (existsSync(out)) { console.error('--out must be new'); process.exit(2); }
const seconds = Number(opt('--seconds', 60)), seed = opt('--seed', '77'), mode = opt('--mode', 'brawl'), waitMin = Number(opt('--wait-min', 0));
setPriority(0, constants.priority.PRIORITY_BELOW_NORMAL);
const fwd = (p) => resolve(p).split('\\').join('/');
const exe = fwd(join(folder, 'tree', 'build', 'win', 'orb-combat-ex.exe'));
const csv = fwd(`${out}.csv`);
const ps = (cmd) => spawnSync('powershell', ['-NoProfile', '-Command', cmd], { encoding: 'utf8' }).stdout.trim();
const state = () => { const [load, jobs] = ps("(Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average; @(Get-Process | Where-Object { $_.ProcessName -like '*godot*' -or $_.ProcessName -like 'orb-combat*' }).Count").split(/\s+/).map(Number); return { load, jobs }; };
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const deadline = Date.now() + waitMin * 60000;
const quiet = () => { const s = state(); return s.load <= 45 && s.jobs < 8; };
while (!quiet()) { if (Date.now() > deadline) { console.error('machine not quiet'); process.exit(3); } await sleep(15000); }
const before = state();
const t0 = Date.now();
const lines = [];
const child = spawn('bash', [fwd(join(repo, 'tools', 'godot-run.sh')), '--program', exe, '--', `--out=${csv}`, `--seconds=${seconds}`, `--mode=${mode}`, `--seed=${seed}`, `--size=${size}`], { env: { ...process.env, ORB_RUN_DATA: fwd(join(folder, 'data')) }, stdio: ['ignore', 'pipe', 'pipe'], windowsHide: true });
const stamp = (b) => { for (const l of String(b).split(/\r?\n/)) if (l) lines.push([Date.now() - t0, l]); };
child.stdout.on('data', stamp); child.stderr.on('data', stamp);
const samples = [];
let done = false;
child.on('close', () => { done = true; });
const pattern = resolve(join(folder, 'tree', 'build', 'win')).replaceAll("'", "''");   // the command line holds the path with backslashes
while (!done) {
  await sleep(1000);
  const r = ps(`Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like '*${pattern}*' -and $_.Name -like 'orb-combat*' } | ForEach-Object { $p = Get-Process -Id $_.ProcessId -ErrorAction SilentlyContinue; if ($p) { "$($p.Id) $($p.PrivateMemorySize64) $($p.WorkingSet64) $($p.PeakWorkingSet64)" } }`);
  for (const row of r.split('\n').filter(Boolean)) { const [pid, priv, ws, peak] = row.trim().split(/\s+/).map(Number); samples.push({ t: Date.now() - t0, pid, priv, ws, peak }); }
  if (Date.now() - t0 > (seconds + 400) * 1000) { spawnSync('taskkill', ['/PID', String(child.pid), '/T', '/F']); break; }
}
const after = state();
const mb = (x) => Math.round(x / 1048576);
const built = lines.find(([, l]) => /chase_frame: screen \d+x\d+ \(asked/.test(l));
const rec = {
  size, mode, seed, seconds, valid: before.load <= 60 && after.load <= 60 && before.jobs < 8 && after.jobs < 8, loadBefore: before.load, loadAfter: after.load,
  launchToBuiltMs: built ? built[0] : null, samples: samples.length,
  maxPrivateMB: mb(Math.max(0, ...samples.map((s) => s.priv))), maxWorkingSetMB: mb(Math.max(0, ...samples.map((s) => s.ws))), peakWorkingSetMB: mb(Math.max(0, ...samples.map((s) => s.peak))),
  atBuiltPrivateMB: built ? mb((samples.filter((s) => s.t <= built[0] + 1500).pop() || { priv: 0 }).priv) : null,
  lines: lines.filter(([, l]) => /chase_frame|ERROR|SCRIPT/.test(l)).slice(0, 40),
};
writeFileSync(out, JSON.stringify(rec, null, 1));
console.log(JSON.stringify({ ...rec, lines: undefined }));
