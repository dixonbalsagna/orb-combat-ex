// Self-test of tools/world-checks.mjs --shard (Tools, 2026-11-22): the world job runs several shards, and a check lost between them would never run. Node built-ins only; no Godot.
//   node tools/world-checks-selftest.mjs
import { spawnSync } from 'node:child_process';
import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { shardOf, timesOf } from './world-checks.mjs';

const here = dirname(fileURLToPath(import.meta.url));
let n = 0, bad = 0;
const check = (name, ok, why = '') => { n++; if (!ok) { bad++; console.log(`  FAIL ${name}${why ? ': ' + why : ''}`); } };
const list = JSON.parse(readFileSync(join(here, 'world-checks.json'), 'utf8')).run;

for (const N of [1, 2, 3, 4, 7]) {
  const parts = Array.from({ length: N }, (_, i) => shardOf(list, i + 1, N));
  const all = parts.flat();
  check(`${N} shard(s) together run every listed check exactly once`, all.length === list.length && new Set(all).size === list.length && list.every((c) => all.includes(c)), `${all.length} of ${list.length}`);
  check(`${N} shard(s) are within one check of each other in size`, Math.max(...parts.map((p) => p.length)) - Math.min(...parts.map((p) => p.length)) <= 1);
}
check('shard 1 of 1 is the whole list, in order', JSON.stringify(shardOf(list, 1, 1)) === JSON.stringify(list));
check('a shard outside 1..N is refused (null)', shardOf(list, 0, 3) === null && shardOf(list, 4, 3) === null && shardOf(list, 1, 0) === null && shardOf(list, 1.5, 3) === null);
check('a small list: two checks in three shards leave the third empty, nothing lost', JSON.stringify([1, 2, 3].map((k) => shardOf(['a', 'b'], k, 3))) === JSON.stringify([['a'], ['b'], []]));
// balanced by measured time (2026-12-12: the world shards ran 13 to 26 minutes with the list dealt round)
const skew = ['long', 'a', 'b', 'c', 'd', 'e'], secs = { long: 100, a: 20, b: 20, c: 20, d: 20, e: 20 };
check('one long check gets a shard to itself and the rest share the other (dealt round it would be 140 against 60)', JSON.stringify([1, 2].map((k) => shardOf(skew, k, 2, secs))) === JSON.stringify([['long'], ['a', 'b', 'c', 'd', 'e']]), JSON.stringify([1, 2].map((k) => shardOf(skew, k, 2, secs))));
check('a shard\'s time outside the list is counted', JSON.stringify(shardOf(['a', 'b', 'c'], 1, 2, { a: 10, b: 10, c: 10 }, { 2: 25 })) === JSON.stringify(['a', 'b', 'c']));
check('a check with no time counts as the middle one of those known', JSON.stringify(timesOf(['a', 'b', 'c', 'new'], { a: 5, b: 9, c: 30 })) === JSON.stringify([5, 9, 30, 9]) && JSON.stringify(timesOf(['a', 'b'])) === JSON.stringify([1, 1]));
{
  const real = JSON.parse(readFileSync(new URL('./world-checks.json', import.meta.url), 'utf8'));
  const t = timesOf(real.run, real.seconds), of = (c) => t[real.run.indexOf(c)];
  const sums = Array.from({ length: real.shards }, (_, i) => i + 1).map((k) => shardOf(real.run, k, real.shards, real.seconds, real.shardExtra).reduce((a, c) => a + of(c), Number(real.shardExtra[String(k)]) || 0));
  check('the CI shards of the real list are within a minute of each other by the measured times', Math.max(...sums) - Math.min(...sums) <= 60, sums.map(Math.round).join(' '));
}

const cli = (args) => spawnSync(process.execPath, [join(here, 'world-checks.mjs'), ...args], { encoding: 'utf8' });
const s1 = cli(['--list', '--shard', '1/3']), s2 = cli(['--list', '--shard', '2/3']), s3 = cli(['--list', '--shard', '3/3']);
const got = [s1, s2, s3].flatMap((r) => r.stdout.split('\n').filter(Boolean));
check('the command prints the three shards, which together are the list', [s1, s2, s3].every((r) => r.status === 0) && got.length === list.length && new Set(got).size === list.length);
check('the command refuses a bad shard (exit 2, a message)', cli(['--list', '--shard', '4/3']).status === 2 && cli(['--run', '--shard', 'x']).status === 2 && /K\/N/.test(cli(['--list', '--shard', '0/3']).stderr));
check('--list without --shard is still the whole list', cli(['--list']).stdout.split('\n').filter(Boolean).length === list.length);
// the workflow runs every shard it splits into: a matrix of 1..N and --shard K/N with the same N (a shard missing from the matrix is checks that never run)
const ci = readFileSync(new URL('../.github/workflows/ci.yml', import.meta.url), 'utf8').replace(/\r\n/g, '\n');
const job = ci.slice(ci.indexOf('\n  world:\n'), ci.indexOf('\n  site:\n'));
const matrix = (/shard: \[([\d, ]+)\]/.exec(job) || [])[1], of = (/--shard \$\{\{ matrix\.shard \}\}\/(\d+)/.exec(job) || [])[1];
check('the workflow\'s matrix runs every shard it splits into, as many as "shards" in the list', Boolean(matrix && of) && Number(of) === JSON.parse(readFileSync(new URL('./world-checks.json', import.meta.url), 'utf8')).shards && matrix.split(',').map(Number).join() === Array.from({ length: Number(of) }, (_, i) => i + 1).join(), `matrix [${matrix}], --shard K/${of}`);

// the planet build's statics registry (tools/world-statics.mjs; docs/world/thread-step-grants.md 2.8): a new static must be registered, a gone one dropped, and the kind must be one we know
{
  const st = await import('./world-statics.mjs');
  const reg = st.read();
  const src = (extra = '') => (m) => readFileSync(join(here, '..', 'sim', 'world', `${m}.gd`), 'utf8') + (m === 'plan' ? extra : '');
  check('the registry holds today\'s statics', st.problems(reg).length === 0, st.problems(reg).slice(0, 2).join('; '));
  check('control: a new static in a build module with no kind is named', st.problems(reg, src('\nstatic var _newThing: int = 0\n')).some((p) => /plan\.gd: static _newThing has no kind/.test(p)));
  const gone = JSON.parse(JSON.stringify(reg)); gone.modules.plan._ghost = 'memo';
  check('control: an entry whose static is gone is named', st.problems(gone).some((p) => /plan\._ghost/.test(p)));
  const odd = JSON.parse(JSON.stringify(reg)); odd.modules.plan._memo = 'maybe';
  check('control: an unknown kind is named', st.problems(odd).some((p) => /kind "maybe"/.test(p)));
  check('a static var on a line of its own is read, an indented or commented one is not', JSON.stringify(st.staticsOf('static var a := 1\n\tstatic var b\n# static var c\nstatic var _d: int = 2')) === JSON.stringify(['a', '_d']));
}

console.log(bad ? `world-checks self-test FAILED: ${bad} of ${n}` : `world-checks self-test ok: ${n} checks`);
process.exit(bad ? 1 : 0);
