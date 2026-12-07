#!/usr/bin/env node
// Scratch trees for the second beam-width reading (Performance and Platform, 2026-12-01): the wide beams have landed (54bda7af), so "main without them" is made, not found. One commit, the same
// scratch hooks and the beam trial on in data, and one of four variants per tree:
//   off    the wide beams not drawn: VfxBeamWidth.on() returns false, so every beam keeps its old width (everything else of the landing stays)
//   wide   the commit as it is
//   cost   + docs/vfx/pending/beam-width-cost/apply.patch   (a wide beam works out only what shows)
//   carry  + cost + docs/vfx/pending/carryon-look/apply.patch   (a beam's carry-on is seen and ends on a burst)
//   step12 + cost + docs/vfx/pending/beam-width-cost2/apply.patch (a wide beam takes Medium's detail at most, and the glow is drawn only past its edge)
//   step1  step12 with data/vfx/energy.json edge.glow_hollow set back to 0 (the detail cap alone, so the glow step's own saving reads)
//   full   + cost + carry + docs/vfx/pending/beam-width-cost2/apply-after-carryon.patch   (everything parked for the beam, in its landing order)
//   reach, reachnj, reachbox   full + aura-reach; with no shake at High; with the aura's box at 60 (see AURA below)
//   reachnear   full + aura-reach + docs/vfx/pending/aura-near/apply.patch   (box 60 for the close-layer looks only)
// The names head and prev are look-cost/build.mjs's, which then imports and exports them (it keeps a tree that already has a project.godot):
//   node docs/perf/tools/beam-width/prepare2.mjs --out <folder> --rev <commit> --head wide --prev off [--template <web template zip>]
//   node docs/perf/tools/look-cost/build.mjs --out <folder> --rev <commit> --prev <commit>
import { spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const repo = resolve(here, '..', '..', '..', '..');
const argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const OUT = opt('--out'), REV = opt('--rev'), TEMPLATE = opt('--template'), HEAD = opt('--head', 'wide'), PREV = opt('--prev', 'off');
if (!OUT || !REV) { console.error('usage: prepare2.mjs --out <folder> --rev <commit> --head off|wide|cost|carry|step1|step12|full --prev <one of the same> [--template <zip>]'); process.exit(2); }
const COST = 'docs/vfx/pending/beam-width-cost/apply.patch', CARRY = 'docs/vfx/pending/carryon-look/apply.patch', COST2 = 'docs/vfx/pending/beam-width-cost2/apply.patch', COST2B = 'docs/vfx/pending/beam-width-cost2/apply-after-carryon.patch';
// The aura's arms, 2026-12-02: reach = full + VFX's aura-reach (the same picture); reachnj and reachbox change pixels and are for timing only
const AURA = 'docs/vfx/pending/aura-reach/apply.patch';
const AURA_SET = [COST, CARRY, COST2B, AURA], NEAR = 'docs/vfx/pending/aura-near/apply.patch';
const VARIANTS = { off: { patches: [], off: true }, wide: { patches: [] }, cost: { patches: [COST] }, carry: { patches: [COST, CARRY] }, step12: { patches: [COST, COST2] }, step1: { patches: [COST, COST2], noHollow: true }, full: { patches: [COST, CARRY, COST2B] },
  bdbefore: { patches: ['docs/perf/runs/77c7f294e/patches/beam-detail-reversed.patch'] },
  reach: { patches: AURA_SET },
  reachnear: { patches: [COST, CARRY, COST2B, AURA, NEAR] },
  reachnj: { patches: AURA_SET, edit: ['data/look/energy-quality.json', '"trail": true, "jitter": true', '"trail": true, "jitter": false'] },
  reachbox: { patches: AURA_SET, edit: ['render/vfx/look/energy_view.gd', 'const REACH: float = 80.0', 'const REACH: float = 60.0'] } };
const out = resolve(OUT);
const run = (cmd, args, cwd, what) => {
  const r = spawnSync(cmd, args, { cwd, encoding: 'utf8', maxBuffer: 1 << 26 });
  if (r.status !== 0) throw new Error(`${what}: ${r.stderr || r.stdout}`);
  return r.stdout;
};
const full = run('git', ['rev-parse', REV], repo, 'rev-parse').trim();

for (const [name, variant] of [['head', HEAD], ['prev', PREV]]) {
  const v = VARIANTS[variant];
  if (!v) throw new Error(`unknown variant ${variant}`);
  const dir = join(out, name);
  if (existsSync(join(dir, 'project.godot'))) { console.log(`${name}: already prepared, skipped`); continue; }
  mkdirSync(dir, { recursive: true });
  const r = spawnSync(`git -C "${repo}" -c core.autocrlf=false archive ${full} | tar -x`, { cwd: dir, shell: true, encoding: 'utf8' });
  if (r.status) throw new Error('git archive failed: ' + r.stderr);
  // each patch is applied one at a time, in the landing order, with the line endings the repo has
  for (const p of v.patches) run('git', ['-c', 'core.autocrlf=false', '-c', 'core.eol=lf', 'apply', join(repo, p)], dir, `${name}: git apply ${p}`);
  if (v.off) {
    const f = join(dir, 'render', 'vfx', 'beam_width.gd'), t = readFileSync(f, 'utf8').replace(/\r\n/g, '\n');
    const a = 'static func on(b) -> bool:\n\treturn b != null and float(b.sv) > 0.0 and float(b.hw) > 0.0';
    if (!t.includes(a)) throw new Error('anchor missing: VfxBeamWidth.on');
    writeFileSync(f, t.replace(a, 'static func on(b) -> bool:\n\treturn false   # SCRATCH (beam-width cost): the wide beams not drawn; the same code otherwise'));
  }
  if (v.noHollow) {
    const f = join(dir, 'data', 'vfx', 'energy.json'), t = readFileSync(f, 'utf8');
    if (!t.includes('"glow_hollow": 1')) throw new Error('anchor missing: edge.glow_hollow');
    writeFileSync(f, t.split('"glow_hollow": 1').join('"glow_hollow": 0'));
  }
  if (v.edit) {
    const [rel, from, to] = v.edit, f = join(dir, rel), t = readFileSync(f, 'utf8');
    if (t.split(from).length !== 2) throw new Error(`anchor not found once in ${rel}: ${from}`);
    writeFileSync(f, t.replace(from, to));
    console.log(`${name}: ${rel}: ${to}`);
  }
  const sha = v.patches.map((p) => run('git', ['hash-object', '--no-filters', join(repo, p)], repo, 'hash').trim().slice(0, 8));
  for (const h of [join(here, '..', 'scratch-hooks', 'hook-perf.mjs'), join(here, '..', 'look-cost', 'hook-look.mjs'), join(here, 'hook-beam.mjs')]) process.stdout.write(run(process.execPath, [h, dir], dir, h));
  const { applyRows, choose, loadList, LIST_FILE } = await import(pathToFileURL(join(dir, 'tools', 'trial-switches.mjs')).href);   // the tree's own tool: it reads the tree's own list
  const list = loadList(readFileSync(join(dir, LIST_FILE), 'utf8'));
  if (list.problems.length) throw new Error(list.problems.join('; '));
  for (const line of applyRows(dir, choose(list.rows, 'beam_trial'))) console.log(`${name}: ${line}`);
  if (TEMPLATE) {
    const ep = join(dir, 'export_presets.cfg'), t = readFileSync(ep, 'utf8');
    if (!t.includes('custom_template/release=""')) throw new Error('the preset already names a release template');
    writeFileSync(ep, t.replace('custom_template/release=""', 'custom_template/release="' + resolve(TEMPLATE).split('\\').join('/') + '"'));
  }
  writeFileSync(join(dir, 'LOOKCOST_REV.txt'), `${full}\nvariant ${variant}\nbeam_trial on\n${v.patches.map((p, i) => `${p} (blob ${sha[i]})`).join('\n')}\n`);
  console.log(`${name}: prepared as ${variant}`);
}
