#!/usr/bin/env node
// Scratch trees for an aura reading of one patch (Performance and Platform, 2026-12-02; first used for VFX's aura-medium): one commit with the perf and look hooks, the patch on the "head" tree only.
//   node docs/perf/tools/look-cost/prepare-patch.mjs --out <NEW scratch folder> --rev <commit> --patch <file> [--template <web template zip>]
//   node docs/perf/tools/look-cost/build.mjs --out <folder> --rev <commit> --prev <commit>      (imports and exports; it keeps a tree that already has a project.godot)
// head = the commit + the patch; prev = the commit alone. Never touches the working tree.
import { spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const repo = resolve(here, '..', '..', '..', '..');
const argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const OUT = opt('--out'), REV = opt('--rev'), PATCH = opt('--patch'), TEMPLATE = opt('--template');
if (!OUT || !REV || !PATCH) { console.error('usage: prepare-patch.mjs --out <folder> --rev <commit> --patch <file> [--template <zip>]'); process.exit(2); }
const out = resolve(OUT);
const run = (cmd, args, cwd, what) => {
  const r = spawnSync(cmd, args, { cwd, encoding: 'utf8', maxBuffer: 1 << 26 });
  if (r.status !== 0) throw new Error(`${what}: ${r.stderr || r.stdout}`);
  return r.stdout;
};
const full = run('git', ['rev-parse', REV], repo, 'rev-parse').trim();

for (const name of ['head', 'prev']) {
  const dir = join(out, name);
  if (existsSync(join(dir, 'project.godot'))) { console.log(`${name}: already prepared, skipped`); continue; }
  mkdirSync(dir, { recursive: true });
  const r = spawnSync(`git -C "${repo}" -c core.autocrlf=false archive ${full} | tar -x`, { cwd: dir, shell: true, encoding: 'utf8' });
  if (r.status) throw new Error('git archive failed: ' + r.stderr);
  if (name === 'head') run('git', ['-c', 'core.autocrlf=false', '-c', 'core.eol=lf', 'apply', resolve(PATCH)], dir, `head: git apply ${PATCH}`);
  for (const h of [join(here, '..', 'scratch-hooks', 'hook-perf.mjs'), join(here, 'hook-look.mjs')]) process.stdout.write(run(process.execPath, [h, dir], dir, h));
  if (TEMPLATE) {
    const ep = join(dir, 'export_presets.cfg'), t = readFileSync(ep, 'utf8');
    if (!t.includes('custom_template/release=""')) throw new Error('the preset already names a release template');
    writeFileSync(ep, t.replace('custom_template/release=""', 'custom_template/release="' + resolve(TEMPLATE).split('\\').join('/') + '"'));
  }
  writeFileSync(join(dir, 'LOOKCOST_REV.txt'), `${full}\n${name === 'head' ? 'patch blob ' + run('git', ['hash-object', '--no-filters', resolve(PATCH)], repo, 'hash').trim().slice(0, 8) : 'no patch'}\n`);
  console.log(`${name}: prepared (${name === 'head' ? 'with the patch' : 'the commit alone'})`);
}
