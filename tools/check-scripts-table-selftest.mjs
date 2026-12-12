// Self-test of tools/check-scripts-table.mjs (A-CODE-04): the classification of check scripts into CI, gate, not run and unreviewed, and the ratchet. Pure; node only. CI runs it.
//   node tools/check-scripts-table-selftest.mjs
import { classify, markdown, namedByCiGlobs, namedByRunner, namedInGate, namedInWorkflows, namedInWorldList, problems, PATTERN } from './check-scripts-table.mjs';

let ran = 0, failed = 0;
const check = (name, ok, extra) => { ran++; if (!ok) { failed++; console.log(`  FAIL ${name}${extra ? ': ' + extra : ''}`); } };

const scripts = ['sim/core/tools/parity.gd', 'sim/world/tools/a_check.gd', 'sim/world/tools/b_check.gd', 'sim/input/test/hub_test.gd', 'sim/input/test/pad_test.gd', 'audio/tools/mix_check.gd', 'ui/tools/hud_check.gd', 'render/tools/soak_check.gd'];
check('the file pattern takes _check, check and _test scripts and nothing else', PATTERN.test('a/b_check.gd') && PATTERN.test('a/cuecheck.gd') && PATTERN.test('a/x_test.gd') && !PATTERN.test('a/x_check.mjs') && !PATTERN.test('a/checker.gd') && !PATTERN.test('a/testing.gd'));
const ci = new Set([...namedInWorkflows(['run: godot --script res://sim/core/tools/parity.gd', 'x: node tools/foo.mjs'], scripts), ...namedInWorldList({ run: ['a_check', 'not_there'] }, scripts)]);
check('a workflow naming the script by its res:// path puts it in CI; the world run list names scripts without folder or extension', ci.has('sim/core/tools/parity.gd') && ci.has('sim/world/tools/a_check.gd') && !ci.has('sim/world/tools/b_check.gd') && ci.size === 2);
check('a name in a world list matches only a script of sim/world/tools', !namedInWorldList({ run: ['hud_check'] }, scripts).has('ui/tools/hud_check.gd'));
const gate = namedInGate('for t in sim/input/test/*_test.gd; do echo $t; done\n"$G" --script res://ui/tools/hud_check.gd\nfor c in soak_checkX other; do :; done', scripts);
check('the gate names a script by its path or by a folder glob', gate.has('ui/tools/hud_check.gd') && gate.has('sim/input/test/hub_test.gd') && gate.has('sim/input/test/pad_test.gd') && !gate.has('render/tools/soak_check.gd'));
// two folders with a script of the same name: the gate must name the one it runs
const pair = ['render/tools/lane_check.gd', 'sim/world/tools/lane_check.gd'];
const inGate = (text) => [...namedInGate(text, pair)].map((s) => s.split('/')[0]).join(' ');
check('a path names its own folder only, and a bare word names nothing', inGate('"$G" --script res://render/tools/lane_check.gd; echo "lane_check $?"') === 'render' && inGate('echo lane_check') === '');
check("a loop's list fills the folder template inside that loop only", inGate('for c in a_check lane_check ; do "$G" --script res://sim/world/tools/$c.gd > "$O/$c.log"; done\nfor c in other; do "$G" --script res://render/tools/$c.gd; done') === 'sim');
check('a loop over several lines, each item a name and its options', inGate('for c in "lane_check -- --seeds=1" "x -- --y"; do\n  set -- $c; n=$1\n  "$G" --script res://sim/world/tools/${n}.gd "$@"\ndone') === 'sim');
check("a shell function's template takes the names it is called with, also in brackets and after a variable", ['( run a; run lane_check -- --x )', 'TAG=_s run lane_check', 'tl 600 lane_check -- --slow'].every((c) => inGate('run(){ n=$1; "$G" --script res://render/tools/$n.gd; }\ntl(){ s=$1; n=$2; "$G" --script res://render/tools/$n.gd; }\n' + c) === 'render'));
check('a gate comment names nothing', inGate('# res://render/tools/lane_check.gd') === '');
check('a folder glob does not reach another folder', !namedInGate('sim/input/test/*_test.gd', ['ui/tools/hub_test.gd']).has('ui/tools/hub_test.gd'));
const t = classify(scripts, { ci, gate, reasons: { 'render/tools/soak_check.gd': 'a soak, run by hand' } });
check('classify: CI first, then gate, then a reason, else unreviewed', t.rows.find((r) => r.path === 'sim/core/tools/parity.gd').status === 'CI' && t.rows.find((r) => r.path === 'ui/tools/hud_check.gd').status === 'GATE' && t.rows.find((r) => r.path === 'render/tools/soak_check.gd').status === 'NOT RUN' && t.rows.find((r) => r.path === 'audio/tools/mix_check.gd').status === 'UNREVIEWED' && t.rows.find((r) => r.path === 'sim/world/tools/b_check.gd').status === 'UNREVIEWED');
check('the counts add up', t.total === 8 && t.ci + t.gate + t.notRun + t.unreviewed === 8 && t.ci === 2 && t.gate === 3 && t.notRun === 1 && t.unreviewed === 2, JSON.stringify([t.ci, t.gate, t.notRun, t.unreviewed]));
check('the ratchet: at the number, no problem', problems(t, { unreviewedMax: 2 }, { 'render/tools/soak_check.gd': 'x' }).length === 0);
check('the ratchet: one more unreviewed script than allowed fails, and says what to do', problems(t, { unreviewedMax: 1 }, {}).some((p) => /ratchet allows 1/.test(p)));
check('the ratchet only goes down: fewer unreviewed than the number says is a problem until it is lowered', problems(t, { unreviewedMax: 5 }, {}).some((p) => /lower unreviewedMax to 2/.test(p)));
check('a reason for a script that does not exist, or that IS run, is a problem', problems(t, { unreviewedMax: 2 }, { 'gone.gd': 'x' }).some((p) => /not a tracked/.test(p)) && problems(t, { unreviewedMax: 2 }, { 'sim/core/tools/parity.gd': 'x' }).some((p) => /IS run/.test(p)));
check('no ratchet number is a problem', problems(t, {}, {}).some((p) => /no unreviewedMax/.test(p)));
const md = markdown(t, '2026-11-14');
check('the markdown table has the counts, a row a folder and a row a script', /8 scripts/.test(md) && /\| sim\/world\/tools \| 2 \| 1 \| 0 \| 0 \| 1 \|/.test(md) && /\| render\/tools\/soak_check.gd \| NOT RUN \| a soak, run by hand \|/.test(md), md.slice(0, 600));

const gl = [{ glob: 'sim/input/test/*_test.gd', except: ['sim/input/test/slow_test.gd'] }];
const gs = ['sim/input/test/a_test.gd', 'sim/input/test/slow_test.gd', 'ui/tools/a_test.gd', 'sim/input/test/mash_probe.gd'];
check('a folder glob written in a workflow names its own folder\'s scripts, minus the exceptions', (() => { const r = namedByCiGlobs(['xargs ... sim/input/test/*_test.gd'], gs, gl); return r.size === 1 && r.has('sim/input/test/a_test.gd'); })());
check('a glob that no workflow writes names nothing', namedByCiGlobs(['nothing here'], gs, gl).size === 0);
check('no ciGlobs names nothing', namedByCiGlobs(['x'], gs, undefined).size === 0);
check('a script a workflow only mentions in a comment is not in CI', namedInWorkflows(['      # later: render/tools/soak_check.gd\n      run: x.mjs'], scripts).size === 0);
// Encounter's runner: what a step's --plan or --only takes from director-checks.json is in CI
const rl = { checks: [{ check: 'k_check', plan: 'keep' }, { check: 'b_check', plan: 'beam' }, { check: 'o_check', plan: 'off' }, { check: 'long_check', plan: 'gate', limit: 1800 }] };
const rs = ['sim/director/tools/k_check.gd', 'sim/director/tools/b_check.gd', 'sim/director/tools/o_check.gd', 'sim/director/tools/long_check.gd', 'sim/core/tools/k_check.gd'];
const byRunner = (text) => [...namedByRunner([text], rl, rs)].map((s) => s.slice('sim/director/tools/'.length, -3)).join(' ');
const RUN = 'node docs/director/tools/run-checks.mjs --tree=. --work="$RUNNER_TEMP/director"';
check('the runner with --plan takes the checks of those plans, in sim/director/tools only', byRunner(`  run: '${RUN} --plan=keep,beam --jobs=3'`) === 'k_check b_check', byRunner(`  run: '${RUN} --plan=keep,beam --jobs=3'`));
check('a plan at the end of a quoted line is read without its quote', byRunner(`  run: '${RUN} --plan=off'`) === 'o_check');
check('--only wins over --plan', byRunner(`run: ${RUN} --plan=keep --only=o_check`) === 'o_check');
check('with neither, every check with no time limit of its own; --all takes those too', byRunner(`run: ${RUN}`) === 'k_check b_check o_check' && byRunner(`run: ${RUN} --all`) === 'k_check b_check o_check long_check');
check('a command carried on to the next line is read whole', byRunner(`run: |\n  ${RUN} \\\n    --plan=beam`) === 'b_check');
check('a comment, --list, --table and --self-test run nothing, and no runner step names nothing', ['# ' + RUN, `run: ${RUN} --list`, `run: ${RUN} --table`, 'run: node docs/director/tools/run-checks.mjs --self-test', 'run: node tools/x.mjs'].every((t) => byRunner(t) === ''));

console.log(failed ? `check-scripts self-test: ${failed} of ${ran} FAILED` : `check-scripts self-test ok: ${ran} checks`);
process.exit(failed ? 1 : 0);
