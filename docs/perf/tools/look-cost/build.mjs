#!/usr/bin/env node
// Scratch web exports for the Look Profile cost reading (Performance and Platform, 2026-11-29; L13). Never touches the working tree. Node 24, git, tar, Git bash.
//
//   node docs/perf/tools/look-cost/build.mjs --out <NEW or half-built scratch folder> [--rev HEAD] [--prev <commit before L3>] [--template <web template zip>] [--only head,prev]
//
// head = git archive of --rev + scratch-hooks/hook-perf.mjs + hook-look.mjs; prev = the same for --prev (the switch-off identity check). Each is imported and exported through tools/godot-run.sh
// (the one way a script starts the game), with its own data folder inside --out, one Godot at a time at below-normal priority. The result is <out>/<name>/build/site/play for browser.mjs's server.
import { spawn, spawnSync } from 'node:child_process';
import { cpSync, existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { constants, setPriority } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const repo = resolve(here, '..', '..', '..', '..');
const argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const OUT = opt('--out'), REV = opt('--rev', 'HEAD'), PREV = opt('--prev'), TEMPLATE = opt('--template');
const BASH = process.env.ORB_BASH || 'C:/Program Files/Git/bin/bash.exe';
if (!OUT) { console.error('usage: node docs/perf/tools/look-cost/build.mjs --out <scratch folder> [--rev HEAD] [--prev <commit>] [--template <zip>] [--only head,prev]'); process.exit(2); }
const out = resolve(OUT);
const only = opt('--only') ? opt('--only').split(',') : ['head', ...(PREV ? ['prev'] : [])];
mkdirSync(out, { recursive: true });
const revs = { head: REV, prev: PREV };

// the launcher, with a data folder of its own inside --out: nothing of anyone's real game data is touched
function godot(dir, args, log, limitS) {
  return new Promise((ok) => {
    const p = spawn(BASH, [join(repo, 'tools', 'godot-run.sh').split('\\').join('/'), '--path', dir.split('\\').join('/'), ...args], { cwd: dir, env: { ...process.env, ORB_RUN_DATA: join(out, 'run-data').split('\\').join('/') }, stdio: ['ignore', 'pipe', 'pipe'] });
    let text = '';
    p.stdout.on('data', (d) => { text += d; }); p.stderr.on('data', (d) => { text += d; });
    try { setPriority(p.pid, constants.priority.PRIORITY_BELOW_NORMAL); } catch { /* not allowed */ }
    const t = setTimeout(() => { try { process.kill(p.pid); } catch { /* gone */ } }, limitS * 1000);
    p.on('exit', (c) => { clearTimeout(t); writeFileSync(log, text); ok(c); });
  });
}

for (const name of only) {
  const rev = revs[name];
  if (!rev) { console.error(`${name}: no commit named, skipped`); continue; }
  const dir = join(out, name);
  if (existsSync(join(dir, 'build', 'site', 'play', 'index.html'))) { console.log(`${name}: already built, skipped`); continue; }
  if (!existsSync(join(dir, 'project.godot'))) {
    mkdirSync(dir, { recursive: true });
    const r = spawnSync(`git -C "${repo}" archive ${rev} | tar -x`, { cwd: dir, shell: true, encoding: 'utf8' });   // tar runs inside the target folder: GNU tar reads "C:\..." as a remote host
    if (r.status) throw new Error('git archive failed: ' + r.stderr);
    for (const h of [join(here, '..', 'scratch-hooks', 'hook-perf.mjs'), join(here, 'hook-look.mjs')]) {
      const x = spawnSync(process.execPath, [h, dir], { encoding: 'utf8' });
      if (x.status) throw new Error(`${h}: ${x.stderr || x.stdout}`);
      process.stdout.write(x.stdout);
    }
    if (TEMPLATE) {
      const ep = join(dir, 'export_presets.cfg'), t = readFileSync(ep, 'utf8');
      if (!t.includes('custom_template/release=""')) throw new Error('the preset already names a release template');
      writeFileSync(ep, t.replace('custom_template/release=""', 'custom_template/release="' + resolve(TEMPLATE).split('\\').join('/') + '"'));   // the first one is the Web preset's
    }
    writeFileSync(join(dir, 'LOOKCOST_REV.txt'), spawnSync('git', ['rev-parse', rev], { cwd: repo, encoding: 'utf8' }).stdout);
  }
  console.log(`${name}: import`);
  const c1 = await godot(dir, ['--import'], join(out, `${name}-import.log`), 1500);
  mkdirSync(join(dir, 'build', 'web'), { recursive: true });
  console.log(`${name}: export`);
  const c2 = await godot(dir, ['--export-release', 'Web', 'build/web/index.html'], join(out, `${name}-export.log`), 1500);
  if (!existsSync(join(dir, 'build', 'web', 'index.wasm'))) { console.error(`${name}: export failed (import ${c1}, export ${c2}); see the logs in ${out}`); process.exitCode = 1; continue; }
  mkdirSync(join(dir, 'build', 'site'), { recursive: true });
  cpSync(join(dir, 'build', 'web'), join(dir, 'build', 'site', 'play'), { recursive: true });
  console.log(`${name}: built ${join(dir, 'build', 'site')}`);
}
