#!/usr/bin/env node
// Two Windows programs that differ by one trial switch, for the press-to-picture probe (Performance and Platform, 2026-12-02; first used for Controls' fast_settle). Never touches the working tree.
//   node docs/perf/latency/prepare-switch.mjs --out <NEW scratch folder> --switch <row id> --patch <file> [--patch <file> ...] [--rev HEAD] [--only on,off]
// Each tree is a clean `git archive` of --rev with the patches applied in the order given and every row of its own tools/trial-switches.json flipped on, as the owner's trial build has them;
// "off" leaves only --switch at its main value. Each is imported and exported ("Windows Desktop") through tools/godot-run.sh with its own data folder inside --out, one Godot at a time at below-normal
// priority, and the switches are read back out of the built program (the tree's own trial-switches tool). Results: <out>/on/build/win/orb-combat-ex.exe and <out>/off/...; then
//   node docs/perf/latency/run-latency.mjs --game <that .exe> --work <NEW folder>
import { spawn, spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { constants, setPriority } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const repo = resolve(here, '..', '..', '..');
const argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const all = (n) => argv.flatMap((a, i) => (a === n && i + 1 < argv.length ? [argv[i + 1]] : []));
const OUT = opt('--out'), SWITCH = opt('--switch'), PATCHES = all('--patch'), REV = opt('--rev', 'HEAD'), ONLY = opt('--only', 'on,off').split(',');
const BASH = process.env.ORB_BASH || 'C:/Program Files/Git/bin/bash.exe';
if (!OUT || !SWITCH) { console.error('usage: prepare-switch.mjs --out <folder> --switch <row id> --patch <file>... [--rev HEAD]'); process.exit(2); }
const out = resolve(OUT);
const fwd = (p) => p.split('\\').join('/');
const run = (cmd, args, cwd, what) => {
  const r = spawnSync(cmd, args, { cwd, encoding: 'utf8', maxBuffer: 1 << 26 });
  if (r.status !== 0) throw new Error(`${what}: ${r.stderr || r.stdout}`);
  return r.stdout;
};
const full = run('git', ['rev-parse', REV], repo, 'rev-parse').trim();

function godot(dir, args, log, limitS) {
  return new Promise((ok) => {
    const p = spawn(BASH, [fwd(join(repo, 'tools', 'godot-run.sh')), '--path', fwd(dir), ...args], { cwd: dir, env: { ...process.env, ORB_RUN_DATA: fwd(join(out, 'run-data')) }, stdio: ['ignore', 'pipe', 'pipe'] });
    let text = '';
    p.stdout.on('data', (d) => { text += d; }); p.stderr.on('data', (d) => { text += d; });
    try { setPriority(p.pid, constants.priority.PRIORITY_BELOW_NORMAL); } catch { /* not allowed */ }
    const t = setTimeout(() => { try { process.kill(p.pid); } catch { /* gone */ } }, limitS * 1000);
    p.on('exit', (c) => { clearTimeout(t); writeFileSync(log, text); ok(c); });
  });
}

mkdirSync(out, { recursive: true });
for (const name of ONLY) {
  const dir = join(out, name), exe = join(dir, 'build', 'win', 'orb-combat-ex.exe');
  if (existsSync(exe)) { console.log(`${name}: already built, skipped`); continue; }
  if (!existsSync(join(dir, 'project.godot'))) {
    mkdirSync(dir, { recursive: true });
    const r = spawnSync(`git -C "${repo}" -c core.autocrlf=false archive ${full} | tar -x`, { cwd: dir, shell: true, encoding: 'utf8' });
    if (r.status) throw new Error('git archive failed: ' + r.stderr);
    for (const p of PATCHES) run('git', ['-c', 'core.autocrlf=false', '-c', 'core.eol=lf', 'apply', resolve(p)], dir, `${name}: git apply ${p}`);
  }
  const tool = await import(pathToFileURL(join(dir, 'tools', 'trial-switches.mjs')).href);
  const list = tool.loadList(readFileSync(join(dir, tool.LIST_FILE), 'utf8'));
  if (list.problems.length) throw new Error(list.problems.join('; '));
  if (!list.rows.some((r) => r.id === SWITCH)) throw new Error(`no row "${SWITCH}" in the tree's trial switches`);
  const ids = list.rows.map((r) => r.id).filter((id) => name === 'plain' ? false : (name === 'on' || id !== SWITCH));   // "plain": no row on, the program as main has it
  const chosen = ids.length ? tool.choose(list.rows, ids.join(',')) : [];
  for (const line of tool.applyRows(dir, chosen)) console.log(`${name}: ${line}`);
  mkdirSync(join(dir, 'build', 'win'), { recursive: true });
  console.log(`${name}: import`);
  const c1 = await godot(dir, ['--import'], join(out, `${name}-import.log`), 1500);
  console.log(`${name}: export`);
  const c2 = await godot(dir, ['--export-release', 'Windows Desktop', 'build/win/orb-combat-ex.exe'], join(out, `${name}-export.log`), 1500);
  if (!existsSync(exe)) throw new Error(`${name}: export failed (import ${c1}, export ${c2}); see the logs in ${out}`);
  const back = tool.readBack(readFileSync(exe), list.rows, chosen);
  console.log(`${name}: switches read back from the program: ${back.ok ? 'ok' : 'NOT ok: ' + back.problems.join('; ')} (${chosen.length} of ${list.rows.length} rows on)`);
  writeFileSync(join(out, `${name}-rev.txt`), `${full}\nrows on: ${ids.join(' ')}\n${PATCHES.map((p) => `${p} (blob ${run('git', ['hash-object', '--no-filters', resolve(p)], repo, 'hash').trim().slice(0, 8)})`).join('\n')}\nread back: ${back.ok ? 'ok' : 'NOT ok'}\n`);
  if (!back.ok) process.exit(1);
}
console.log('built ' + out);
