#!/usr/bin/env node
// The crash-through bench (Performance and Platform, 2026-12-21): what the meet and the walls cost, and where the worst frame comes from. Two steps, so the quiet window is
// spent timing only. Exported scratch programs, headless (the CPU's side: nothing is drawn), Orb's state, the city.
//   node crash-bench.mjs prepare --dir <NEW scratch folder> [--rev HEAD]     any time: builds two programs, "off" (as today) and "on" (walls, meet and repeat marks on)
//   node crash-bench.mjs run --dir <that folder> --out <NEW folder> [--wait-min 15] [--only micro,city,volley,apart]     in the quiet window, about 25 minutes
//   node crash-bench.mjs asks --dir <that folder> --out <NEW csv>            counts, not timings (crash_asks.gd): how often a swing is asked and how far apart, about 10 minutes
// Scenes: micro, the sim's pieces one at a time (crash_swing.gd: the swing's clear-angle search above all); city, one and two seats as the bot plays; volley, every pack body sent
// into buildings at once every 10 s; apart, two players 20,000 apart while swings are asked. Then crash-read.mjs prints the tables.
import { spawnSync } from 'node:child_process';
import { copyFileSync, existsSync, mkdirSync, writeFileSync } from 'node:fs';
import { constants, setPriority } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const repo = resolve(here, '..', '..', '..', '..');
const [cmd, ...argv] = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const fwd = (p) => resolve(p).split('\\').join('/');
const DIR = opt('--dir');
if (!['prepare', 'run', 'asks'].includes(cmd) || !DIR) { console.error('usage: crash-bench.mjs prepare|run|asks --dir <folder> [...]'); process.exit(2); }
setPriority(0, constants.priority.PRIORITY_BELOW_NORMAL);
const node = (script, args) => spawnSync('node', [join(here, script), ...args], { stdio: 'inherit' }).status;

const ON = ['data/combat/depth.json:walls=true', 'data/fight/meet.json:enabled=true', 'data/biomes/brunt.json:repeatMarks=2'];

if (cmd === 'prepare') {
  const rev = opt('--rev', 'HEAD');
  for (const [name, sets] of [['off', []], ['on', ON]]) {
    const st = node('prepare.mjs', ['--out', join(DIR, name), '--rev', rev, '--orb-state', '--frame', '--city', '--crash', '--export', '--below-normal', ...sets.flatMap((s) => ['--set', s])]);
    if (st) process.exit(st);
  }
  process.exit(0);
}

const OUT = opt('--out');
if (!OUT || existsSync(OUT)) { console.error('--out <NEW folder or csv> is needed'); process.exit(2); }

// a script run in the "on" tree, on its own scratch data
const inTree = (script, args, timeout) => {
  const tree = join(DIR, 'on', 'tree');
  copyFileSync(join(here, script), join(tree, script));
  return spawnSync('bash', [fwd(join(repo, 'tools', 'godot-run.sh')), '--path', '.', '--script', `res://${script}`, ...args], { cwd: tree, env: { ...process.env, ORB_RUN_DATA: fwd(join(DIR, 'on', 'data')) }, encoding: 'utf8', maxBuffer: 1 << 26, timeout });
};
if (cmd === 'asks') {
  const r = inTree('crash_asks.gd', ['--', `--out=${fwd(OUT)}`], 3600000);
  console.log(String(r.stdout || '').split('\n').filter((l) => l.startsWith('ASKS') || l.includes('SCRIPT ERROR')).join('\n'));
  process.exit(r.status ?? 1);
}
mkdirSync(OUT, { recursive: true });
const only = opt('--only', 'micro,city,volley,apart').split(',');
const wait = opt('--wait-min', '15');

if (only.includes('micro')) {
  const r = inTree('crash_swing.gd', [], 900000);
  writeFileSync(join(OUT, 'micro.txt'), (r.stdout || '') + (r.stderr || ''));
  console.log(String(r.stdout || '').split('\n').filter((l) => l.startsWith('CRASH')).join('\n'));
}

const scenes = [
  ['city', 'brawl-1p,brawl-2p', '--stage=city', 2],
  ['volley', 'brawl-1p', '--stage=city,--volley=600', 2],
  ['apart', 'brawl-2p', '--stage=city,--apart=20000,--swing-every=120', 1],
];
for (const [name, list, extra, reps] of scenes) {
  if (!only.includes(name)) continue;
  node('run-scenes.mjs', ['--variant', `off=${join(DIR, 'off')}`, '--variant', `on=${join(DIR, 'on')}`, '--out', join(OUT, name), '--scenes', list, '--reps', String(reps), '--brawl-seconds', '60', '--extra', extra, '--wait-min', wait, '--below-normal']);
}
node('crash-read.mjs', [OUT]);
