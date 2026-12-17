// Self-test of tools/lint-horde-default.mjs (Tools, 2026-12-17): the lint finds a planted miss, lets a script that names horde, an opt-out with a reason and a script that starts no match pass, counts a
// comment as naming nothing, sees a match started through a helper class, and the ratchet fails a new miss and only warns about a clean baseline entry. Node only, no files read except by the ownership and
// Orb's-state parts on small strings.
import { findMisses, inOrbState, ownerMap, ratchet, startsMatch, stripComments } from './lint-horde-default.mjs';

let fails = 0;
let n = 0;
const ok = (c, what) => { n++; if (!c) { fails++; console.log('FAIL  ' + what); } };

const files = {
  'a/planted_check.gd': 'func _run():\n\tSimCore.newMatch(S, 4, {}, {"intro": false})\n',
  'a/names_check.gd': 'func _run():\n\tSimCore.newMatch(S, 4, {}, {"intro": false, "horde": false})\n',
  'a/comment_check.gd': '# horde is off here? no: just a comment about horde\nfunc _run():\n\tSimCore.newMatch(S, 4)   # the horde default\n',
  'a/optout_check.gd': '# horde-default: follows the data on purpose, a Pile-On in Orb\'s state\nfunc _run():\n\tSimCore.newMatch(S, 4)\n',
  'a/optout_noreason_check.gd': '# horde-default:\nfunc _run():\n\tSimCore.newMatch(S, 4)\n',
  'a/nomatch_check.gd': 'func _run():\n\tvar x = SimHorde.enabled()\n\tprint("no match started")\n',
  'a/string_hash_check.gd': 'func _run():\n\tSimCore.newMatch(S, 4, {}, {"tag": "a#b", "horde": true})\n',
  'a/host_check.gd': 'func _run():\n\tmain.start_match(4)\n',
  'a/helper_check.gd': 'func _run():\n\tvar l = NetLoopback.new()\n\tl.start({})\n',
  'a/recorder_check.gd': 'func _run():\n\tvar rec := SimReplay.recorder(S, 21, {"p1": false}, {"intro": false})\n',
  'a/recorder_named_check.gd': 'func _run():\n\tvar rec := SimReplay.recorder(S, 21, {"p1": false}, {"horde": false})\n',
  'a/helper_named_check.gd': 'func _run():\n\tvar l = NetLoopback.new()\n\tl.start({"horde": false})\n',
};
const miss = findMisses(files, ['NetLoopback']);
ok(JSON.stringify(miss) === JSON.stringify(['a/comment_check.gd', 'a/helper_check.gd', 'a/host_check.gd', 'a/optout_noreason_check.gd', 'a/planted_check.gd', 'a/recorder_check.gd']), 'the planted misses, and only they, are found: ' + miss.join(', '));
ok(!miss.includes('a/names_check.gd'), 'a setup that names horde passes');
ok(!miss.includes('a/optout_check.gd'), 'an opt-out comment with a reason passes');
ok(miss.includes('a/optout_noreason_check.gd'), 'an opt-out comment with no reason does not');
ok(miss.includes('a/comment_check.gd'), 'the word horde in a comment names nothing');
ok(!miss.includes('a/string_hash_check.gd'), 'a # inside a string does not cut the line, so the horde key after it is seen');
ok(!miss.includes('a/nomatch_check.gd'), 'a script that starts no match is not a miss');
ok(miss.includes('a/helper_check.gd') && !miss.includes('a/helper_named_check.gd'), 'a match started through a listed helper class counts');
ok(miss.includes('a/recorder_check.gd') && !miss.includes('a/recorder_named_check.gd'), 'a match started by SimReplay.recorder( counts, and passes when its setup names horde');
ok(!startsMatch(stripComments('# SimReplay.recorder(S, 1)\n')), 'a recorder call in a comment starts nothing');
ok(!startsMatch(stripComments('var x = MySimReplay.recorderless(S)\n')), 'a name that only contains the word starts nothing');
ok(!startsMatch(stripComments('# SimCore.newMatch(S, 1)\n')), 'a call in a comment starts nothing');

const base = ['a/planted_check.gd', 'a/gone_check.gd'];
const r = ratchet(miss, base);
ok(r.fresh.includes('a/host_check.gd') && !r.fresh.includes('a/planted_check.gd'), 'the ratchet fails a miss that is not in the baseline, and allows one that is');
ok(JSON.stringify(r.stale) === JSON.stringify(['a/gone_check.gd']), 'a baseline entry that is clean or gone is only stale');
ok(ratchet(['a/planted_check.gd'], base).fresh.length === 0, 'today\'s misses all in the baseline: nothing fresh');

const owner = ownerMap('x | session: `Meridian - Camera & Cinematography` | model: `opus`  |  owns: `render/camera/, docs/camera/`  |  reports\n', { 'render/': 'Rendering', 'render/anim/': 'Animation' });
ok(owner('render/camera/tests/x_check.gd') === 'Camera & Cinematography', 'the owner comes from DIRECTORS.md');
ok(owner('render/anim/tools/y_check.gd') === 'Animation' && owner('render/tools/z_check.gd') === 'Rendering', 'the longest prefix of the fallbacks wins');
ok(owner('zzz/q.gd') === 'nobody listed', 'a path nobody owns is said so');

const ci = 'name: x\njobs:\n  orb-state:\n    steps:\n      - run: godot --script res://a/planted_check.gd\n  godot-sim:\n    steps:\n      - run: godot --script res://a/host_check.gd\n';
const orb = inOrbState(ci, ['a/planted_check.gd', 'a/host_check.gd']);
ok(orb.has('a/planted_check.gd') && !orb.has('a/host_check.gd'), 'a script a CI job of Orb\'s state runs is marked');

console.log(fails ? `horde-default lint self-test FAILED: ${fails} of ${n}` : `horde-default lint self-test ok: ${n} checks`);
process.exit(fails ? 1 : 0);
