// Self-test of tools/trial-switches.mjs: the list's rules, choosing, flipping a scratch tree, and the read-back from a made-up program with an embedded pack.   node tools/trial-switches-selftest.mjs
import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { applyRows, choose, embeddedPack, fits, loadList, readBack, readList, FIXED, netProblems, NET_TRIAL } from './trial-switches.mjs';

const HERE = dirname(fileURLToPath(import.meta.url));
let ran = 0, failed = 0;
const check = (name, ok, extra) => { ran++; if (!ok) { failed++; console.log(`FAIL ${name}${extra ? ': ' + extra : ''}`); } };
const row = (o = {}) => ({ id: 'a_switch', what: 'w', owner: 'o', file: 'data/x.json', path: ['on'], from: false, to: true, ...o });
const L = (...rows) => loadList(JSON.stringify({ rows }));

const real = readList();
check('the list in the tree has no problem and every row fits the tree', real.problems.length === 0 && fits(join(HERE, '..'), real.rows).problems.length === 0, [...real.problems, ...fits(join(HERE, '..'), real.rows).problems].join('; '));
check('a good row passes; no id, a double id, no owner, a file outside data, no from and to, and the same from and to are named', L(row()).problems.length === 0 && [[row({ id: 'A B' })], [row(), row()], [row({ owner: '' })], [row({ file: 'project.godot' })], [row({ file: 'data/../tools/x.json' })], [row({ from: undefined, to: undefined })], [row({ to: false })]].every((r) => L(...r).problems.length >= 1));
check('a row may name a data file of data/, ui/data/ or audio/data/ (Audio\'s music), and nothing beside them', ['data/x.json', 'ui/data/x.json', 'audio/data/music.json'].every((f) => L(row({ file: f })).problems.length === 0) && ['audio/x.json', 'audio/tools/x.json', 'sim/data/x.json', 'audio/data/../x.json', 'audio/data/x.gd'].every((f) => L(row({ file: f })).problems.length >= 1));
check('the developer keys are not in the list and cannot be put back: they never land', !real.rows.some((r) => r.id === 'dev_keys' || JSON.stringify(r).includes('"dev_keys"]')) && FIXED.includes('dev_keys') && L(row({ id: 'dev_keys', file: 'ui/data/features.json', path: ['features', 'dev_keys'] })).problems.some((p) => /fixed switch/.test(p)));
check('the fixed switches are never rows', FIXED.every((f) => L(row({ file: 'ui/data/features.json', path: ['features', f] })).problems.some((p) => /fixed switch/.test(p))));
const two = L(row(), row({ id: 'b_switch', path: ['b'], needs: ['a_switch'] })).rows;
const throws = (fn, re) => { try { fn(); return false; } catch (e) { return re.test(e.message); } };
const wall = (needs) => row({ id: 'walls', file: 'data/combat/depth.json', path: ['walls'], needs });
const others = [row({ id: 'see_through', path: ['b'] }), row({ id: 'near_houses', path: ['c'] })];
check('a row that makes walls solid must need the see-through and near houses, under any id', L(wall(['see_through', 'near_houses']), ...others).problems.length === 0 && L(wall(['see_through']), ...others).problems.some((p) => /must name "near_houses"/.test(p)) && L({ ...wall(), id: 'solid_city' }, ...others).problems.filter((p) => /must name/.test(p)).length === 2);
check('the struck fall must need the collapse and the opening houses, and so does a row that turns it in "more"', L(row({ id: 'struck', file: 'data/vfx/collapse.json', path: ['plan', 'hit_first'] })).problems.filter((p) => /must name/.test(p)).length === 2 && L(row({ more: [{ file: 'data/vfx/collapse.json', path: ['plan', 'hit_first'], from: false, to: true }] })).problems.filter((p) => /must name/.test(p)).length === 2);
check('the houses\' own opening must need the see-through', L(row({ id: 'opening', file: 'data/render/see-through.json', path: ['ownOpening'] })).problems.some((p) => /must name "see_through"/.test(p)));
check('walls\' need for the near houses is met because they are on in main, and without that record the same list is refused', !(real.rows.find((r) => r.id === 'walls').needs || []).includes('near_houses') && loadList(JSON.stringify({ ...JSON.parse(readFileSync(new URL('./trial-switches.json', import.meta.url), 'utf8')), onInMain: [] })).problems.some((p) => /row walls: needs "near_houses"/.test(p)));
check('choose: all, one, a list; an unknown name, an empty ask and a missing need are refused', choose(two, 'all').length === 2 && choose(two, 'a_switch').length === 1 && choose(two, 'b_switch,a_switch').map((r) => r.id).join() === 'a_switch,b_switch' && throws(() => choose(two, 'zz'), /not a trial switch/) && throws(() => choose(two, ''), /no trial switch/) && throws(() => choose(two, 'b_switch'), /needs "a_switch"/));

const dir = mkdtempSync(join(tmpdir(), 'trial-'));
try {
  mkdirSync(join(dir, 'data'), { recursive: true });
  const file = join(dir, 'data', 'x.json');
  const NL = String.fromCharCode(10);
  const before = '{' + NL + '  "note": "on is a word here",' + NL + '  "on": false,' + NL + '  "b": 2' + NL + '}' + NL;
  writeFileSync(file, before);
  applyRows(dir, [row()]);
  check('applying a row changes the one value and nothing else', readFileSync(file, 'utf8') === before.replace('"on": false', '"on": true'));
  check('applying again is harmless; a value that is neither is refused; a missing key and a missing file are refused', (() => { applyRows(dir, [row()]); writeFileSync(file, '{"on": 7}'); const a = throws(() => applyRows(dir, [row()]), /./); const b = throws(() => applyRows(dir, [row({ path: ['gone'] })]), /./); const c = throws(() => applyRows(dir, [row({ file: 'data/none.json' })]), /not in this commit/); return a && b && c; })());
  writeFileSync(file, '{"on": true}');
  check('a row that is on in the tree while what it needs is off is a problem', (() => { const was = readFileSync(file, 'utf8'); const a = row(), b = row({ id: 'b_switch', path: ['b'], needs: ['a_switch'] }); writeFileSync(file, '{"on": false, "b": true}'); const bad = fits(dir, [a, b]); writeFileSync(file, '{"on": true, "b": true}'); const good = fits(dir, [a, b]); writeFileSync(file, was); return bad.problems.some((p) => /b_switch is on in this tree and needs "a_switch"/.test(p)) && good.problems.length === 0; })());
  check('fits: already on is a note, not a problem; neither value and a missing key are problems', (() => { const a = fits(dir, [row()]); writeFileSync(file, '{"on": 7}'); const b = fits(dir, [row()]); const c = fits(dir, [row({ path: ['gone'] })]); return a.problems.length === 0 && a.notes.length === 1 && b.problems.length === 1 && c.problems.length === 1; })());
} finally { rmSync(dir, { recursive: true, force: true }); }

// a made-up program: junk, then a version-2 pack holding data/x.json, then the pack's size and the magic
function pack(path, text) {
  const body = Buffer.from(text, 'utf8');
  const name = Buffer.from(path, 'utf8');
  const head = Buffer.alloc(32 + 16 * 4);
  head.write('GDPC', 0, 'latin1'); head.writeUInt32LE(2, 4); head.writeUInt32LE(4, 8); head.writeUInt32LE(7, 12); head.writeUInt32LE(0, 16);
  const entry = Buffer.alloc(4 + 4 + name.length + 8 + 8 + 16 + 4);
  const dirLen = 4 + entry.length - 4;
  const base = head.length + dirLen;
  entry.writeUInt32LE(1, 0); entry.writeUInt32LE(name.length, 4); name.copy(entry, 8);
  entry.writeBigUInt64LE(BigInt(base), 8 + name.length); entry.writeBigUInt64LE(BigInt(body.length), 16 + name.length);
  return Buffer.concat([head, entry, body]);
}
const program = (p) => { const size = Buffer.alloc(8); size.writeBigUInt64LE(BigInt(p.length)); return Buffer.concat([Buffer.alloc(500, 1), p, size, Buffer.from('GDPC', 'latin1')]); };
const on = program(pack('res://data/x.json', '{"on": true}')), off = program(pack('res://data/x.json', '{"on": false}'));
check('the embedded pack is found by its size, and bytes without one are refused', embeddedPack(on).toString('latin1', 0, 4) === 'GDPC' && throws(() => embeddedPack(Buffer.alloc(200)), /no embedded pack/));
check('read-back: asked on and holding on passes; asked on but off, and off but on, are named', readBack(on, [row()], [row()]).ok && !readBack(off, [row()], [row()]).ok && !readBack(on, [row()], []).ok && readBack(off, [row()], []).ok, JSON.stringify(readBack(on, [row()], [row()])));
check('read-back: a row whose file the program does not hold proves nothing and fails', !readBack(on, [row({ file: 'data/other.json' })], [row({ file: 'data/other.json' })]).ok);
// Netcode's trial setup must know every row (net/tools/trial.gd), read as its apply() decides
{
  const gd = [
    'const SETUP: Dictionary = {"flee": true, "intro": false}   # a comment naming "ghost_row"',
    'const PER_MATCH: Dictionary = {"flee_rules": "flee", "late_row": "intro"}',
    'const NOT_SIM: Array = ["look", "music",   # "commented_out"',
    '\t"globe"]',
    'const PILE_ON_ONLY: Array = ["kept"]',
    'static func apply(on):',
    '\t\tmatch id:',
    '\t\t\t"beam", "grab":',
    '\t\t\t\tDir.set("not_an_arm")',
    '\t\t\t"shots":',
    '\t\t\t\tpass',
    '\t\t\t_:',
    '\t\t\t\tpass',
  ].join('\n');
  const ids = (...a) => a.map((id) => ({ id }));
  const P = (...a) => netProblems(ids(...a), gd);
  check('a row with a match arm, in PER_MATCH with its setup key on, in NOT_SIM (over two lines) or in PILE_ON_ONLY is known', P('beam', 'grab', 'shots', 'flee_rules', 'look', 'music', 'globe', 'kept').length === 0, P('beam', 'grab', 'shots', 'flee_rules', 'look', 'music', 'globe', 'kept').join('; '));
  check('a row nobody listed is named, and a name only in a comment or inside an arm\'s body does not count', ['new_row', 'ghost_row', 'commented_out', 'not_an_arm'].every((id) => P(id).length === 1 && P(id)[0].startsWith(id + ':') && /does not know it/.test(P(id)[0])));
  check('a PER_MATCH row whose setup key is not on is named', /SETUP does not turn "intro" on/.test(P('late_row').join()));
  check('lists that cannot be read, or no file, are a problem and never a pass', /could not read NOT_SIM/.test(netProblems(ids('look'), gd.replace('const NOT_SIM', 'const OTHER')).join()) && /match id/.test(netProblems(ids('look'), gd.replace('match id:', 'match x:')).join()) && /not in the tree/.test(netProblems(ids('look'), null).join()));
  const realGd = readFileSync(join(HERE, '..', NET_TRIAL), 'utf8');
  check('the tree\'s own net/tools/trial.gd can be read: a made-up row is the only one it does not know', netProblems(ids('beam_trial', 'flee_rules', 'kept_target', 'house_footing', 'no_such_row'), realGd).map((p) => p.split(':')[0]).join() === 'no_such_row', netProblems(ids('beam_trial', 'flee_rules', 'kept_target', 'house_footing', 'no_such_row'), realGd).join('; '));
}
console.log(failed ? `trial switches self-test FAILED: ${failed} of ${ran}` : `trial switches self-test ok: ${ran} checks`);
process.exit(failed ? 1 : 0);
