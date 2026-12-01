#!/usr/bin/env node
// The two scratch trees of beam-width's cost reading (Performance and Platform, 2026-11-30): one commit, the same scratch hooks and the beam trial switched on in data (Tools' trial-switches applyRows),
// with and without VFX's park. Never touches the working tree.
//   head = <rev> + docs/vfx/pending/beam-width (both patches)   (the wide beams)
//   prev = <rev>                                                 (main)
// The names head and prev are look-cost/build.mjs's, which then imports and exports them (it keeps a tree that already has a project.godot):
//   node docs/perf/tools/beam-width/prepare.mjs --out <scratch folder> [--rev eab96c82] [--template <web template zip>]
//   node docs/perf/tools/look-cost/build.mjs --out <same folder> --rev <rev> --prev <rev>
import { spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { applyRows, choose, loadList, LIST_FILE } from '../../../../tools/trial-switches.mjs';

const here = dirname(fileURLToPath(import.meta.url));
const repo = resolve(here, '..', '..', '..', '..');
const argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const OUT = opt('--out'), REV = opt('--rev', 'eab96c82'), TEMPLATE = opt('--template');
if (!OUT) { console.error('usage: prepare.mjs --out <scratch folder> [--rev <commit>] [--template <zip>]'); process.exit(2); }
const out = resolve(OUT);
const PARK = ['docs/vfx/pending/beam-width/apply.patch', 'docs/vfx/pending/beam-width/grant-rendering-beam-width.patch'];
const run = (cmd, args, cwd, what) => {
  const r = spawnSync(cmd, args, { cwd, encoding: 'utf8', maxBuffer: 1 << 26 });
  if (r.status !== 0) throw new Error(`${what}: ${r.stderr || r.stdout}`);
  return r.stdout;
};
const full = run('git', ['rev-parse', REV], repo, 'rev-parse').trim();

for (const [name, patches] of [['head', PARK], ['prev', []]]) {
  const dir = join(out, name);
  if (existsSync(join(dir, 'project.godot'))) { console.log(`${name}: already prepared, skipped`); continue; }
  mkdirSync(dir, { recursive: true });
  const r = spawnSync(`git -C "${repo}" -c core.autocrlf=false archive ${full} | tar -x`, { cwd: dir, shell: true, encoding: 'utf8' });
  if (r.status) throw new Error('git archive failed: ' + r.stderr);
  const files = patches.map((p) => join(repo, p));
  if (files.length) run('git', ['-c', 'core.autocrlf=false', 'apply', ...files], dir, `${name}: git apply`);
  const sha = files.map((f) => run('git', ['hash-object', '--no-filters', f], repo, 'hash').trim().slice(0, 8));
  for (const h of [join(here, '..', 'scratch-hooks', 'hook-perf.mjs'), join(here, '..', 'look-cost', 'hook-look.mjs'), join(here, 'hook-beam.mjs')]) process.stdout.write(run(process.execPath, [h, dir], dir, h));
  // the switch, as Orb's build flips it: the list of the commit under test
  const list = loadList(readFileSync(join(dir, LIST_FILE), 'utf8'));
  if (list.problems.length) throw new Error(list.problems.join('; '));
  for (const line of applyRows(dir, choose(list.rows, 'beam_trial'))) console.log(`${name}: ${line}`);
  if (TEMPLATE) {
    const ep = join(dir, 'export_presets.cfg'), t = readFileSync(ep, 'utf8');
    if (!t.includes('custom_template/release=""')) throw new Error('the preset already names a release template');
    writeFileSync(ep, t.replace('custom_template/release=""', 'custom_template/release="' + resolve(TEMPLATE).split('\\').join('/') + '"'));
  }
  writeFileSync(join(dir, 'LOOKCOST_REV.txt'), `${full}\nbeam_trial on\n${patches.map((p, i) => `${p} (blob ${sha[i]})`).join('\n')}\n`);
  console.log(`${name}: prepared (${patches.length} patches)`);
}
