#!/usr/bin/env node
// Self-test of the one-click kit for Orb (Performance and Platform, A2): copies kit/ into a folder whose name has a space, runs run-one-click.ps1 -SelfTest on an exported Windows program through
// tools/godot-run.sh (headless, short; nothing real is touched), and checks the one result file and that the program and the folder are left as they were.
//   node docs/perf/pending/orb-one-click/selftest-one-click.mjs --game <exported orb-combat-ex.exe> --work <NEW scratch folder>
import { spawnSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { cpSync, existsSync, mkdirSync, readFileSync, readdirSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const repo = resolve(here, '..', '..', '..', '..');
const argv = process.argv.slice(2);
const opt = (n) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : ''; };
const GAME = opt('--game'), WORK = opt('--work');
if (!GAME || !WORK || !existsSync(GAME)) { console.error('usage: selftest-one-click.mjs --game <orb-combat-ex.exe> --work <new scratch folder>'); process.exit(2); }
const fwd = (p) => p.split('\\').join('/');
const work = resolve(WORK);
if (existsSync(work) && readdirSync(work).length) { console.error('--work must be a new, empty folder'); process.exit(2); }
const kit = join(work, 'game folder', 'orb one-click');
mkdirSync(join(work, 'game folder'), { recursive: true });
cpSync(join(here, 'kit'), kit, { recursive: true });
const sha = (f) => createHash('sha1').update(readFileSync(f)).digest('hex');
const before = sha(resolve(GAME));
const wrap = join(work, 'launch.sh');
writeFileSync(wrap, `#!/bin/sh\nexec bash "${fwd(join(repo, 'tools', 'godot-run.sh'))}" --program "$@"\n`);
const env = { ...process.env, ORB_ONECLICK_LAUNCH: 'C:/Program Files/Git/bin/sh.exe', ORB_ONECLICK_LAUNCH_ARGS: `"${fwd(wrap)}"`, ORB_RUN_DATA: fwd(join(work, 'run-data')) };
const r = spawnSync('powershell', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', join(kit, 'run-one-click.ps1'), '-Game', resolve(GAME), '-SelfTest'], { env, encoding: 'utf8', maxBuffer: 1 << 26 });
process.stdout.write(r.stdout || ''); process.stderr.write(r.stderr || '');
let fails = 0;
const ok = (c, m) => { console.log((c ? 'ok   ' : 'FAIL ') + m); if (!c) fails++; };
const outFile = join(kit, 'orb-one-click-result.txt');
ok(r.status === 0, `the script ended cleanly (exit ${r.status})`);
ok(existsSync(outFile), 'the one result file is there');
const text = existsSync(outFile) ? readFileSync(outFile, 'utf8') : '';
ok(/=== part 1 and 2: loading and frame times ===/.test(text) && !/NOT RUN: the game closed/.test(text), 'part 1 and 2 are in it');
ok(/== second start/.test(text), 'the second start is in it');
ok(/loading, launch to the menu on screen/.test(text), 'the launch-to-menu time is in it');
ok(/=== part 3: press to picture ===/.test(text) && /== guard: \d+ presses/.test(text) && /== face: \d+ presses/.test(text), 'part 3 has guard and face');
ok(!/NOT RUN: part 1/.test(text), 'part 3 ran');
ok(!/[A-Za-z]:[\\/]/.test(text) && !/[\\/]home[\\/]/.test(text) && !new RegExp('[\\\\/]' + 'Us' + 'ers[\\\\/]').test(text), 'no folder path in the file (no drive letter, no home or user folder)');
ok(!readdirSync(kit).some((n) => n.startsWith('work-')), 'the work folder is gone');
ok(sha(resolve(GAME)) === before, 'the game program is unchanged');
// Legal RL-377: every "leave the PC alone" says how to stop; the safety block is in the README; part 3 waits for part 1's mark and the second start's heading
const rd = (n) => readFileSync(join(here, 'kit', n), 'utf8');
const ps = rd('run-one-click.ps1');
ok((rd('README.txt').match(/Alt and F4/g) || []).length >= 3 && /Safety first/.test(rd('README.txt')) && /does not show the warning again/.test(rd('README.txt')), 'the README has the safety block and the way to stop');
ok(/unless you want to stop: it runs about 8 minutes/.test(rd('ocx_bench.gd')), 'the on-screen bench line says how to stop');
ok((ps.match(/unless you want to stop/g) || []).length === 3 && /Test-Path -LiteralPath \$doneMark\) -and \(Test-Path -LiteralPath \$benchOut\) -and \(Select-String/.test(ps), 'the script says how to stop in its three lines and starts part 3 only after the mark and the heading');
console.log(fails ? `${fails} FAILED` : 'all passed');
process.exit(fails ? 1 : 0);
