#!/usr/bin/env node
// Quitting after hosting a co-op match, on a GitHub-hosted Windows runner (Performance and Platform, 2026-12-22; README.md beside this).
//   node host-quit.mjs prepare --root <checkout> [--export]   network play, the horde and the dials on; with --export also net/ packed, as the LAN build does (see README: Legal). Runner checkout only.
//   node host-quit.mjs run --godot <Godot exe> --root <checkout>   the project itself (no build is made)
//   node host-quit.mjs run --exe <exported program>                an exported build
// Either form runs the control first (must fault), then the reading (must end with 0). Exit 0 only if both do.
// It refuses anywhere but a GitHub-hosted runner: hosting opens real sockets, and at home that raises a firewall box.
import { spawnSync } from 'node:child_process';
import { copyFileSync, existsSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';

const here = import.meta.dirname;
const [cmd, ...argv] = process.argv.slice(2);
const opt = (n) => { const i = argv.indexOf(n); return i >= 0 ? argv[i + 1] : ''; };
const die = (s) => { console.error('host-quit: ' + s); process.exit(1); };

if (process.env.GITHUB_ACTIONS !== 'true' || process.env.RUNNER_ENVIRONMENT !== 'github-hosted') die('REFUSED: a GitHub-hosted runner only (this opens network sockets)');

if (cmd === 'prepare') {
  const root = resolve(opt('--root') || die('prepare wants --root <checkout>'));
  const set = (file, path) => {
    const f = join(root, file), j = JSON.parse(readFileSync(f, 'utf8'));
    let o = j;
    for (const k of path.slice(0, -1)) o = o[k];
    o[path.at(-1)] = true;
    writeFileSync(f, JSON.stringify(j, null, 2) + '\n');
    console.log(`host-quit: ${file} ${path.join('.')} = true`);
  };
  set('ui/data/features.json', ['features', 'lan_play']);
  set('data/fight/horde.json', ['enabled']);
  set('data/biomes/dials.json', ['enabled']);
  if (argv.includes('--export')) {
    const presets = join(root, 'export_presets.cfg');
    const before = readFileSync(presets, 'utf8');
    if (!before.includes('exclude_filter="net/*, ')) die('the export presets no longer exclude net/ the way this expects');
    writeFileSync(presets, before.replaceAll('exclude_filter="net/*, ', 'exclude_filter="net/tools/*, '));
    console.log('host-quit: net/ packed, net/tools/ not');
  }
  process.exit(0);
}

if (cmd !== 'run') die('usage: prepare --root <checkout> [--export] | run --exe <program> | run --godot <exe> --root <checkout>');
const project = opt('--godot') ? resolve(opt('--root') || die('run --godot wants --root <checkout>')) : '';
const exe = resolve(opt('--godot') || opt('--exe') || die('run wants --exe <program> or --godot <exe>'));
if (!existsSync(exe)) die('no such program: ' + exe);
const dir = project || dirname(exe);
if (existsSync(join(dir, 'override.cfg'))) die('there is an override.cfg there already: not overwritten');
for (const n of ['host_quit_driver.gd', 'control_object.gd']) copyFileSync(join(here, n), join(dir, n));
writeFileSync(join(dir, 'override.cfg'), `[autoload]\n\nHostQuit="*${join(dir, 'host_quit_driver.gd').replaceAll('\\', '/')}"\n`);

const once = (name, extra) => {
  const log = join(dir, `${name}.log`);
  rmSync(log, { force: true });
  const r = spawnSync(exe, [...(project ? ['--path', project] : []), '--', `--quit-log=${log.replaceAll('\\', '/')}`, ...extra], { encoding: 'utf8', timeout: 600000, maxBuffer: 1 << 26 });
  const code = r.status === null ? null : r.status >>> 0;
  const text = existsSync(log) ? readFileSync(log, 'utf8') : '';
  console.log(`host-quit: ${name}: exit ${code === null ? 'none (killed at the time limit)' : `${code} (0x${code.toString(16).padStart(8, '0')})`}`);
  console.log(text.trimEnd());
  if (code !== 0) console.log((r.stdout || '').split('\n').slice(-25).join('\n'));
  return { code, text };
};
const reached = (t) => t.includes('hosting: waiting for the other PC') && t.includes('back at the list of modes') && t.includes('pressed Close the game') && !t.includes('FAILED');

const control = once('control', ['--control']);
const reading = once('reading', []);
rmSync(join(dir, 'override.cfg'), { force: true });
const controlOk = reached(control.text) && control.code !== null && control.code !== 0;
const readingOk = reached(reading.text) && reading.code === 0;
console.log(`host-quit: control ${controlOk ? 'faulted, as it must' : 'DID NOT do what it must, so the reading says nothing'}; quitting after hosting ${readingOk ? 'ends cleanly' : 'DOES NOT pass'}`);
process.exit(controlOk && readingOk ? 0 : 1);
