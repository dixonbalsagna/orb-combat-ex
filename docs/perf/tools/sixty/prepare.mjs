#!/usr/bin/env node
// A scratch tree for the 60 plan's first step (Performance and Platform, 2026-12-22): one commit in Orb's state (every trial row, as the second copy), pileon-chase's frame timers,
// hook-effects.mjs on top, exported. Never touches the working tree.
//   node docs/perf/tools/sixty/prepare.mjs --out <NEW scratch folder> [--rev 0783d710b]
// Then, headless, a two-player Pile-On near a town (add --net-seat=0 to frame it as one PC of a LAN pair does):
//   ORB_RUN_DATA=<out>/data bash tools/godot-run.sh --program <out>/tree/build/win/orb-combat-ex.exe -- --lan --mode=brawl --seed=77 --seconds=90 --out=<file.csv>
import { spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const chase = join(here, '..', 'pileon-chase');
const argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const OUT = opt('--out'), REV = opt('--rev', '0783d710b');
if (!OUT) { console.error('usage: prepare.mjs --out <new folder> [--rev <commit>]'); process.exit(2); }
const out = resolve(OUT), tree = join(out, 'tree');
const node = (args) => {
  const r = spawnSync('node', args, { stdio: 'inherit' });
  if (r.status) process.exit(r.status || 1);
};
node([join(chase, 'prepare.mjs'), '--out', out, '--rev', REV, '--frame', '--orb-state']);
node([join(here, 'hook-effects.mjs'), tree]);
mkdirSync(join(tree, 'build', 'win'), { recursive: true });
const presets = join(tree, 'export_presets.cfg');
writeFileSync(presets, readFileSync(presets, 'utf8').replaceAll('exclude_filter="net/*, ', 'exclude_filter="net/tools/*, '));
const exp = spawnSync('bash', ['tools/godot-run.sh', '--path', '.', '--export-release', 'Windows Desktop', 'build/win/orb-combat-ex.exe'], { cwd: tree, env: { ...process.env, ORB_RUN_DATA: join(out, 'data').split('\\').join('/') }, encoding: 'utf8', maxBuffer: 1 << 26, timeout: 1800000 });
writeFileSync(join(out, 'export.log'), (exp.stdout || '') + (exp.stderr || ''));
const exe = join(tree, 'build', 'win', 'orb-combat-ex.exe');
if (!existsSync(exe)) { console.error('export failed'); process.exit(1); }
writeFileSync(join(tree, 'build', 'win', 'override.cfg'), `[autoload]\n\nOcxChase="*${join(tree, 'chase_frame.gd').split('\\').join('/')}"\n`);
console.log('exported ' + exe);
