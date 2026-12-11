#!/usr/bin/env node
// Checks the shell-scan patch on a scratch copy of HEAD (Performance and Platform, 2026-12-10): VFX's effects_check without and with it, and shell_same.gd with it.
//   node docs/perf/tools/pileon-chase/checks.mjs --out <NEW scratch folder> --patch docs/perf/pending/pileon-chase/shell-scan.patch
import { spawnSync } from 'node:child_process';
import { copyFileSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const repo = resolve(here, '..', '..', '..', '..');
const argv = process.argv.slice(2);
const opt = (n) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : ''; };
const out = resolve(opt('--out')), patch = resolve(opt('--patch'));
const fwd = (p) => p.split('\\').join('/');
const godot = (tree, args) => spawnSync('bash', ['tools/godot-run.sh', '--path', '.', ...args], { cwd: tree, env: { ...process.env, ORB_RUN_DATA: fwd(join(out, 'data-' + tree.split(/[\\/]/).pop())) }, encoding: 'utf8', maxBuffer: 1 << 26, timeout: 900000 });
for (const name of ['before', 'after']) {
  const tree = join(out, name);
  mkdirSync(tree, { recursive: true });
  const a = spawnSync(`git -C "${repo}" -c core.autocrlf=false archive HEAD | tar -x`, { cwd: tree, shell: true, encoding: 'utf8' });
  if (a.status) throw new Error(a.stderr);
  if (name === 'after') {
    copyFileSync(join(tree, 'render', 'vfx', 'stages.gd'), join(tree, 'stages_old.gd'));
    writeFileSync(join(tree, 'stages_old.gd'), readFileSync(join(tree, 'stages_old.gd'), 'utf8').replace(/^class_name VfxStages\r?\n/m, ''));
    const r = spawnSync('git', ['-c', 'core.autocrlf=false', 'apply', patch], { cwd: tree, encoding: 'utf8' });
    if (r.status) throw new Error('patch: ' + r.stderr);
    copyFileSync(join(here, 'shell_same.gd'), join(tree, 'shell_same.gd'));
  }
  godot(tree, ['--import']);
  const c = godot(tree, ['--script', 'res://render/vfx/tools/effects_check.gd']);
  writeFileSync(join(out, `${name}-effects.log`), (c.stdout || '') + (c.stderr || ''));
  const lines = (c.stdout || '').split('\n');
  console.log(`${name}: effects_check exit ${c.status}; ${lines.filter((l) => /FAIL/.test(l)).length} FAIL line(s); last: ${lines.filter(Boolean).slice(-1)[0]}`);
  if (name === 'after') {
    const s = godot(tree, ['--script', 'res://shell_same.gd']);
    writeFileSync(join(out, 'same.log'), (s.stdout || '') + (s.stderr || ''));
    console.log((s.stdout || '').split('\n').filter((l) => /^buildings|^scan|^step/.test(l)).join('\n') + (/SCRIPT ERROR|Parse Error/.test(s.stderr + s.stdout) ? '\nSCRIPT ERROR: see same.log' : ''));
  }
}
