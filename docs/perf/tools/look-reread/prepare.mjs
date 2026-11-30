#!/usr/bin/env node
// The two scratch trees of the look re-read (Performance and Platform, 2026-11-30): one commit, the same scratch hooks, the old aura against VFX's look-cost park. Never touches the working tree.
//   head = <rev> + docs/vfx/pending/look-cost (both patches) + docs/rendering/pending/look-warm      (new aura)
//   prev = <rev> + docs/rendering/pending/look-warm only                                            (old aura)
// Then docs/perf/tools/look-cost/build.mjs imports and exports them (it keeps a tree that already has a project.godot):
//   node docs/perf/tools/look-reread/prepare.mjs --out <scratch folder> [--rev 7a24ccaa] [--template <web template zip>]
//   node docs/perf/tools/look-cost/build.mjs --out <same folder> --rev <rev> --prev <rev>
import { spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const repo = resolve(here, '..', '..', '..', '..');
const argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const OUT = opt('--out'), REV = opt('--rev', '7a24ccaa'), TEMPLATE = opt('--template');
if (!OUT) { console.error('usage: prepare.mjs --out <scratch folder> [--rev <commit>] [--template <zip>]'); process.exit(2); }
const out = resolve(OUT);
const VFX = ['docs/vfx/pending/look-cost/apply.patch', 'docs/vfx/pending/look-cost/grant-tools-look-quality.patch'];
const WARM = ['docs/rendering/pending/look-warm/look-warm.diff'];
const run = (cmd, args, cwd, what) => {
  const r = spawnSync(cmd, args, { cwd, encoding: 'utf8', maxBuffer: 1 << 26 });
  if (r.status !== 0) throw new Error(`${what}: ${r.stderr || r.stdout}`);
  return r.stdout;
};
const full = run('git', ['rev-parse', REV], repo, 'rev-parse').trim();

for (const [name, patches] of [['head', [...VFX, ...WARM]], ['prev', WARM]]) {
  const dir = join(out, name);
  if (existsSync(join(dir, 'project.godot'))) { console.log(`${name}: already prepared, skipped`); continue; }
  mkdirSync(dir, { recursive: true });
  const r = spawnSync(`git -C "${repo}" -c core.autocrlf=false archive ${full} | tar -x`, { cwd: dir, shell: true, encoding: 'utf8' });
  if (r.status) throw new Error('git archive failed: ' + r.stderr);
  const files = patches.map((p) => join(repo, p));
  run('git', ['-c', 'core.autocrlf=false', 'apply', ...files], dir, `${name}: git apply`);
  const sha = files.map((f) => run('git', ['hash-object', '--no-filters', f], repo, 'hash').trim().slice(0, 8));
  for (const h of [join(here, '..', 'scratch-hooks', 'hook-perf.mjs'), join(here, '..', 'look-cost', 'hook-look.mjs')]) process.stdout.write(run(process.execPath, [h, dir], dir, h));
  if (TEMPLATE) {
    const ep = join(dir, 'export_presets.cfg'), t = readFileSync(ep, 'utf8');
    if (!t.includes('custom_template/release=""')) throw new Error('the preset already names a release template');
    writeFileSync(ep, t.replace('custom_template/release=""', 'custom_template/release="' + resolve(TEMPLATE).split('\\').join('/') + '"'));
  }
  writeFileSync(join(dir, 'LOOKCOST_REV.txt'), `${full}\n${patches.map((p, i) => `${p} (blob ${sha[i]})`).join('\n')}\n`);
  console.log(`${name}: prepared (${patches.length} patches)`);
}
