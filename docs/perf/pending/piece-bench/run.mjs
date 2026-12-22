#!/usr/bin/env node
// The piece bench (Performance and Platform, 2026-12-21; README.md beside this). Its own small Godot project, exported, run in a guarded off-screen window.
//   node run.mjs prepare --dir <NEW scratch folder>    copies the project there, imports and exports it. Headless, any time.
//   node run.mjs check --dir <that>                    a tiny headless pass: does it run to the end? Its numbers mean nothing (nothing is drawn).
//   node run.mjs run --dir <that> [--limit 420] [-- <bench arguments, e.g. --piece-us=250>]    the quiet window only: one off-screen window through tools/machine/window-guard.mjs
import { spawnSync } from 'node:child_process';
import { cpSync, existsSync, mkdirSync, readFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const repo = resolve(here, '..', '..', '..', '..');
const [cmd, ...argv] = process.argv.slice(2);
const dd = argv.indexOf('--');
const own = dd < 0 ? argv : argv.slice(0, dd), extra = dd < 0 ? [] : argv.slice(dd + 1);
const opt = (n, d) => { const i = own.indexOf(n); return i >= 0 && i + 1 < own.length ? own[i + 1] : d; };
const fwd = (p) => resolve(p).split('\\').join('/');
const DIR = opt('--dir');
if (!DIR || !['prepare', 'check', 'run'].includes(cmd)) { console.error('usage: run.mjs prepare --dir <new> | check --dir <d> | run --dir <d> [--limit 420] [-- bench args]'); process.exit(2); }
const env = { ...process.env, ORB_RUN_DATA: fwd(join(DIR, 'data')) };
const project = join(DIR, 'project'), exe = join(DIR, 'build', 'piece-bench.exe');
const godot = (args) => spawnSync('bash', ['tools/godot-run.sh', ...args], { cwd: repo, env, encoding: 'utf8', maxBuffer: 1 << 26, timeout: 600000 });
const need = (ok, what, r) => { if (ok) return; console.error(`${what} failed\n${((r.stdout || '') + (r.stderr || '')).split('\n').slice(-30).join('\n')}`); process.exit(1); };

if (cmd === 'prepare') {
  if (existsSync(DIR)) { console.error('--dir must be new'); process.exit(2); }
  cpSync(join(here, 'project'), project, { recursive: true });
  mkdirSync(join(DIR, 'build'), { recursive: true });
  const imp = godot(['--path', fwd(project), '--import']);
  need(!imp.status, 'import', imp);
  const exp = godot(['--path', fwd(project), '--export-release', 'Windows Desktop', fwd(exe)]);
  need(existsSync(exe), 'export', exp);
  console.log('exported ' + fwd(exe));
} else if (cmd === 'check') {
  const out = join(DIR, 'check.txt');
  const r = godot(['--time-limit', '240', '--path', fwd(project), '--', '--pieces=60', '--blows=1', '--sets=1', '--piece-us=5', `--out=${fwd(out)}`]);
  const log = (r.stdout || '') + (r.stderr || '');
  need(!r.status && existsSync(out) && !/SCRIPT ERROR|Parse Error|Compile Error/.test(log), 'check', r);
  console.log('runs to the end (numbers below are not readings)\n' + readFileSync(out, 'utf8'));
} else {
  const out = join(DIR, `result-${new Date().toISOString().replace(/[:.]/g, '-')}.txt`);
  const r = spawnSync('node', ['tools/machine/window-guard.mjs', '--limit', opt('--limit', '420'), '--proof', fwd(join(DIR, 'proof.json')), '--', '--program', fwd(exe), '--', '--bench', `--out=${fwd(out)}`, ...extra], { cwd: repo, env, stdio: 'inherit' });
  if (existsSync(out)) console.log('\n' + readFileSync(out, 'utf8'));
  console.log(`window-guard exit ${r.status}; a reading counts only if the proof HOLDS (${fwd(join(DIR, 'proof.json'))}: it holds window titles, never commit it)`);
  process.exit(r.status ?? 1);
}
