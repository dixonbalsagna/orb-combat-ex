#!/usr/bin/env node
// Runs the press-to-picture probe (ocx_latency.gd) on a COPY of an exported desktop program, headless, through tools/godot-run.sh (the one way a script starts the game: nothing of anyone's real data is touched).
//   node docs/perf/latency/run-latency.mjs --game <exported program (.exe or the Linux program) or the zip it came in> --work <NEW scratch folder, no spaces> [--trials 24] [--pace 60] [--actions guard,dash,strike,face] [--selftest]
// The program is copied into --work, an override.cfg beside the copy loads the probe as an autoload, and the result is <work>/orb-latency-result.txt. The installed program and the player's folders are not touched.
// A window is NOT opened here (headless only: the machine's rule). For a drawn run the same probe is started by a person on a Deck or PC (README.md, the "windowed" kit): it then also times the frame drawn.
import { spawnSync } from 'node:child_process';
import { copyFileSync, existsSync, mkdirSync, readFileSync, readdirSync, statSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { cpuLoad } from '../../../tools/machine/browser.mjs';

const here = dirname(fileURLToPath(import.meta.url));
const repo = resolve(here, '..', '..', '..');
const argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const GAME = opt('--game'), WORK = opt('--work');
if (!GAME || !WORK || !existsSync(GAME)) { console.error('usage: node docs/perf/latency/run-latency.mjs --game <program or zip> --work <new scratch folder>'); process.exit(2); }
const fwd = (p) => p.split('\\').join('/');
const work = resolve(WORK);
if (existsSync(work) && readdirSync(work).length) { console.error('--work must be a new, empty folder'); process.exit(2); }
mkdirSync(join(work, 'game'), { recursive: true });
let prog = resolve(GAME);
if (/\.zip$/i.test(prog)) {
  const un = spawnSync('powershell', ['-NoProfile', '-Command', 'Expand-Archive -LiteralPath "' + prog + '" -DestinationPath "' + join(work, 'game') + '" -Force'], { encoding: 'utf8' });
  if (un.status) { console.error('could not unpack: ' + un.stderr); process.exit(1); }
  const dirs = [join(work, 'game'), ...readdirSync(join(work, 'game')).map((d) => join(work, 'game', d)).filter((d) => statSync(d).isDirectory())];   // the zip may hold one folder
  const found = dirs.flatMap((d) => readdirSync(d).filter((f) => /\.exe$|\.x86_64$/.test(f) && !/console/.test(f)).map((f) => join(d, f)));
  if (found.length !== 1) { console.error('expected one program in the zip, found: ' + found.join(', ')); process.exit(1); }
  prog = found[0];
} else { const c = join(work, 'game', 'program' + (/\.exe$/i.test(prog) ? '.exe' : '')); copyFileSync(prog, c); prog = c; }
copyFileSync(join(here, 'ocx_latency.gd'), join(work, 'ocx_latency.gd'));
writeFileSync(join(dirname(prog), 'override.cfg'), `[autoload]\n\nOcxLatency="*${fwd(join(work, 'ocx_latency.gd'))}"\n`);
const out = join(work, 'orb-latency-result.txt');
const args = ['--ocx-latency', `--ocx-out=${fwd(out)}`, `--ocx-trials=${opt('--trials', '24')}`, `--ocx-pace=${opt('--pace', '60')}`];
if (opt('--actions')) args.push(`--ocx-actions=${opt('--actions')}`);
if (argv.includes('--selftest')) args.push('--ocx-selftest');
const godots = () => Number((spawnSync('powershell', ['-NoProfile', '-Command', '(Get-Process Godot* -ErrorAction SilentlyContinue | Measure-Object).Count'], { encoding: 'utf8', timeout: 30000 }).stdout || '0').trim()) || 0;
const before = { load: Math.round(await cpuLoad(3000)), godots: godots() };
const r = spawnSync('C:/Program Files/Git/bin/bash.exe', [fwd(join(repo, 'tools', 'godot-run.sh')), '--program', fwd(prog), '--', ...args],
  { cwd: dirname(prog), encoding: 'utf8', env: { ...process.env, ORB_RUN_DATA: fwd(join(work, 'run-data')) }, timeout: 20 * 60 * 1000 });
writeFileSync(join(work, 'run.log'), `${r.stdout || ''}\n${r.stderr || ''}`);
const after = { load: Math.round(await cpuLoad(3000)), godots: godots() };
// the project's rule: a reading taken while the machine was saturated is marked invalid, not reported (load at most 60%, under 8 Godot processes, before and after; this run's own is one)
const valid = before.load <= 60 && after.load <= 60 && before.godots < 8 && after.godots < 8;
const note = `machine before/after: load ${before.load}%/${after.load}%, Godot processes ${before.godots}/${after.godots}: ${valid ? 'VALID' : 'INVALID (the machine was loaded: do not report these milliseconds)'}`;
writeFileSync(join(work, 'machine.txt'), note + '\n');
console.log(note);
console.log(`exit ${r.status}${r.signal ? ' ' + r.signal : ''}; ${existsSync(out) ? 'result file written' : 'NO result file (see run.log)'}`);
if (existsSync(out)) process.stdout.write(readFileSync(out, 'utf8'));
process.exit(existsSync(out) ? 0 : 1);
