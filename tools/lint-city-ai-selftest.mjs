// Self-test of tools/lint-city-ai.mjs (Tools, 2026-12-18): planted reads of each kind are found, an annotation or a baseline count allows one, a new read over the baseline fails, and the computer's
// input is the only place the backdrop kind is read. No Godot, no Chrome. Run: node tools/lint-city-ai-selftest.mjs
import { counts, inScope, ratchet, readsOf } from './lint-city-ai.mjs';

let n = 0, fails = 0;
const ok = (c, what) => { n++; if (!c) { fails++; console.log('FAIL  ' + what); } };
const kinds = (p, t) => readsOf(p, t).filter((r) => !r.annotated).map((r) => r.kind).sort().join(',');

ok(inScope('sim/director/launch.gd') && !inScope('sim/director/tools/x_check.gd') && !inScope('sim/director/test/x.gd') && !inScope('sim/director/launch.js') && !inScope('sim/core/x.gd'), 'the scan set: director GDScript, no tools, no tests, no JS, nothing outside sim/director');
ok(kinds('sim/director/a.gd', 'func f(A):\n\tk.s += (-A.care) * 3.0\n') === 'care', 'a fighter\'s care is read');
ok(kinds('sim/director/a.gd', 'const CARE_W: float = 34.0\n') === 'care', 'a constant named for care is read');
ok(kinds('sim/director/a.gd', 'func f(f):\n\tvar r = String(dd.get("role", ""))\n') === 'role', 'a role read through get("role") is read');
ok(kinds('sim/director/a.gd', 'func f(f):\n\tpers = "villain" if x else ""\n') === 'role', 'the word villain is a role');
ok(kinds('sim/director/a.gd', 'func f(f):\n\treturn {"role": "catcher"}\n') === '', 'a dictionary key "role" that is the grapple\'s catcher is not a fighter role');
ok(kinds('sim/director/a.gd', 'func f(f):\n\tx = f.menace + A.anguish\n') === 'meters', 'the meters are read');
ok(kinds('sim/director/a.gd', 'func f(S):\n\tvar h = S.popHist\n\tDirLocation.roam(S, f)\n') === 'towns,towns', 'popHist and DirLocation are town reads');
ok(kinds('sim/director/a.gd', 'func f(S):\n\treturn WorldStructures.livedNear(S, x, 5.0)\n') === 'towns', 'livedNear is a town read until it is annotated');
ok(kinds('sim/director/a.gd', 'func f(S):\n\t# care is not read here, it is a comment about care\n\tx = 1   # popHist in a comment\n') === '', 'a comment reads nothing');
ok(kinds('sim/director/a.gd', 'func f(S):\n\tx = "care# not a comment"\n') === 'care', 'a # inside a string does not cut the line');
// the computer's input
ok(kinds('sim/director/a.gd', 'func aiInput(S, f):\n\tvar t = DirSwing.places(S, 1, {}, 5.0)\n') === 'backdrop', 'the computer\'s input reading a swing\'s places is a backdrop read');
ok(kinds('sim/director/a.gd', 'static func _aiNudge(S, f):\n\tif DirHorde.shown(S, 3):\n\t\tpass\n') === 'backdrop', 'a function named _ai* reading the shown list is a backdrop read');
ok(kinds('sim/director/walk.gd', 'static func aiLean(S, f, o, i):\n\tvar w = wall(S, o, 1.0)\n') === '', 'the wall lean reading a standing building is allowed');
ok(kinds('sim/director/a.gd', 'func exchangeStep(S):\n\tvar t = DirSwing.places(S, 1, {}, 5.0)\n') === '', 'a function that is not the computer\'s input may read a swing');
ok(kinds('sim/director/ai.gd', 'func whatever(S):\n\tvar t = S.swing.active\n') === 'backdrop', 'everything in ai.gd is the computer\'s input');
ok(kinds('sim/director/a.gd', 'func aiInput(S, f):\n\treturn aiNameless(S)\n') === '', 'a call to a function named ai* is not a read');
// annotations
ok(readsOf('sim/director/a.gd', 'func f(A):\n\tk.s += (-A.care) * 3.0   # city-ai: the old path, off with the switch\n').every((r) => r.annotated), 'a same-line annotation allows the read');
ok(readsOf('sim/director/a.gd', 'func f(A):\n\t# city-ai: same for everyone, the open-ground gate\n\tvar p = WorldStructures.livedNear(S, x, 5.0)\n').every((r) => r.annotated), 'an annotation on the line above allows the read');
ok(!readsOf('sim/director/a.gd', 'func f(A):\n\tk.s += (-A.care) * 3.0   # city-ai:\n').every((r) => r.annotated), 'an annotation with no reason allows nothing');
ok(!readsOf('sim/director/a.gd', 'func f(A):\n\t# city-ai: old path\n\tx = 1\n\tk.s += (-A.care) * 3.0\n').every((r) => r.annotated), 'an annotation two lines up allows nothing');
// the ratchet
const files = { 'sim/director/a.gd': 'func f(A):\n\tx = A.care\n\ty = A.care\n', 'sim/director/b.gd': 'func f(S):\n\tx = S.popHist\n', 'sim/director/tools/c_check.gd': 'func f(A):\n\tx = A.care\n' };
const now = counts(files);
ok(JSON.stringify(now) === JSON.stringify({ 'sim/director/a.gd': { care: 2 }, 'sim/director/b.gd': { towns: 1 } }), 'the counts are by file and kind, tools left out: ' + JSON.stringify(now));
ok(ratchet(now, now).fresh.length === 0 && ratchet(now, now).stale.length === 0, 'today\'s counts all in the baseline: nothing fresh');
const planted = ratchet({ ...now, 'sim/director/a.gd': { care: 3 } }, now);
ok(planted.fresh.length === 1 && planted.fresh[0].file === 'sim/director/a.gd' && planted.fresh[0].kind === 'care', 'a new read over the baseline fails');
ok(ratchet({ ...now, 'sim/director/b.gd': { towns: 1, meters: 1 } }, now).fresh.length === 1, 'a read of another kind in a listed file fails');
ok(ratchet({ ...now, 'sim/director/new.gd': { role: 1 } }, now).fresh.length === 1, 'a read in a file not in the baseline fails');
ok(ratchet({ 'sim/director/a.gd': { care: 1 } }, now).stale.length === 2 && ratchet({ 'sim/director/a.gd': { care: 1 } }, now).fresh.length === 0, 'fewer reads than the baseline only warn');

console.log(fails ? `city-ai lint self-test FAILED: ${fails} of ${n}` : `city-ai lint self-test ok: ${n} checks`);
process.exit(fails ? 1 : 0);
