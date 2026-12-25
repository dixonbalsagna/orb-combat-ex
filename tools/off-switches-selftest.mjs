// Self-test of tools/off-switches.mjs: each way a switch is told is found, content flags are not, a key with a trial row is not listed, and the tree's own list is not empty.   node tools/off-switches-selftest.mjs
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { offIn, offSwitches } from './off-switches.mjs';
import { readList } from './trial-switches.mjs';

let ran = 0, failed = 0;
const check = (name, ok, extra) => { ran++; if (!ok) { failed++; console.log(`  FAIL ${name}${extra ? ': ' + extra : ''}`); } };
const rows = new Set(['data/a.json play.fast', 'data/a.json walls']);
const data = { walls: false, top: false, on_: true, a: { enabled: false, on: false, deep: false }, features: { x: false }, camera: { pieces: { y: false } }, play: { fast: false, slow: false }, cfg: { _noted: 'why', noted: false }, lines: [{ exempt: false }], _draft: { enabled: false } };
const got = offIn('data/a.json', data, rows).sort().join();
check('enabled, on, a top-level key, features, pieces, a sibling of a row and a key with its own note are found', got === ['a.enabled', 'a.on', 'camera.pieces.y', 'cfg.noted', 'features.x', 'play.slow', 'top'].join(), got);
check('a key with a trial row is not listed, a flag deep in content is not a switch, and a note block is not read', !/walls|play\.fast|a\.deep|exempt|_draft/.test(got), got);
check('a top-level row does not make every top-level key its sibling twice over', offIn('data/b.json', { deep: { flag: false } }, rows).length === 0);

const dir = mkdtempSync(join(tmpdir(), 'off-'));
try {
  mkdirSync(join(dir, 'data', 'sub'), { recursive: true });
  writeFileSync(join(dir, 'data', 'sub', 'c.json'), '{"enabled": false}');
  writeFileSync(join(dir, 'data', 'd.json'), '{ not json');
  const r = offSwitches(dir, []);
  check('the tree is walked, sub-folders too, and a file that is not JSON is named', r.count === 1 && r.lines.includes('data/sub/c.json: enabled') && r.lines.includes('data/d.json: NOT READ (not JSON)'), r.lines.join(' | '));
} finally { rmSync(dir, { recursive: true, force: true }); }

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const real = offSwitches(root, readList(root).rows);
check('the tree\'s own: some are found, every file is read, and a switch with a trial row is not among them', real.count > 0 && !real.lines.some((l) => /NOT READ/.test(l)) && !real.lines.some((l) => /see-through\.json|collapse\.json: enabled/.test(l)), `${real.count}`);
console.log(failed ? `off-switches self-test FAILED: ${failed} of ${ran}` : `off-switches self-test ok: ${ran} checks`);
process.exit(failed ? 1 : 0);
