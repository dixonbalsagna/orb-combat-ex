// Self-test of tools/horde-split.mjs and of the three CI jobs that use it (Tools, 2026-12-20): the parts of horde_check in Orb's state leave no section out and put none twice.
//   node tools/horde-split-selftest.mjs
import { readFileSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { A_LAST, B_LAST, partOf, sectionsOf } from './horde-split.mjs';

const HERE = dirname(fileURLToPath(import.meta.url)), ROOT = join(HERE, '..');
let ran = 0, failed = 0;
const check = (name, ok, extra) => { ran++; if (!ok) { failed++; console.log(`FAIL ${name}${extra ? ': ' + extra : ''}`); } };
const all = sectionsOf(readFileSync(join(ROOT, 'sim', 'director', 'tools', 'horde_check.gd'), 'utf8'));
check("the check's own list of sections is read", Array.isArray(all) && all.length > 40 && all.includes('t1') && all.includes('t47'), String(all && all.length));
const [a, b, c] = ['a', 'b', 'c'].map((p) => partOf(all, p));
check('the three parts together are every section, each in exactly one part, in the check\'s own order', [...a, ...b, ...c].length === all.length && new Set([...a, ...b, ...c]).size === all.length && all.every((s) => [a, b, c].filter((p) => p.includes(s)).length === 1));
check('no part is empty, and the boundaries are the EP\'s: t1 to t13, t14 to t22, t23 and up', a.length && b.length && c.length && A_LAST === 13 && B_LAST === 22 && a.every((s) => Number(s.slice(1)) <= 13) && b.every((s) => Number(s.slice(1)) >= 14 && Number(s.slice(1)) <= 22) && c.every((s) => Number(s.slice(1)) >= 23) && a.includes('t13') && b.includes('t14') && b.includes('t22') && c.includes('t23'));
check('a section that does not exist yet lands in part c by itself, whether it is t48 or a name that is not t<number>', partOf([...all, 't48', 'pile_x'], 'c').includes('t48') && partOf([...all, 't48', 'pile_x'], 'c').includes('pile_x') && !partOf([...all, 't48', 'pile_x'], 'a').includes('t48'));
check('a source without the list gives none, and one with it is read in order', sectionsOf('nothing here') === null && JSON.stringify(sectionsOf('const SECTIONS: Array = ["t1", "t2", "x_y"]')) === '["t1","t2","x_y"]');
const run = (...x) => spawnSync(process.execPath, [join(HERE, 'horde-split.mjs'), ...x], { encoding: 'utf8' });
check('the command prints a part\'s sections as one comma list and exits 0; an unknown part prints nothing and exits 1', run('a').stdout === a.join(',') && run('c').stdout === c.join(',') && run('a').status === 0 && run('d').status === 1 && run('d').stdout === '' && run().status === 1);
const ci = readFileSync(join(ROOT, '.github', 'workflows', 'ci.yml'), 'utf8');
const job = (id) => { const i = ci.indexOf(`\n  ${id}:\n`); return i < 0 ? '' : ci.slice(i, ci.indexOf('\n  # ', i + 5) > 0 ? Math.min(ci.indexOf('\n\n  ', i + 5) > 0 ? ci.indexOf('\n\n  ', i + 5) : ci.length, ci.length) : ci.length); };
const jobs = [['orb-state', 'a'], ['orb-state-horde-b', 'b'], ['orb-state-horde-c', 'c']];
check('CI has one job a part, each passes exactly its own part to the check, in Orb\'s state, with the time limit', jobs.every(([id, p]) => { const j = job(id); return j.includes(`node tools/horde-split.mjs ${p})"`) && j.includes('--trial "--only=$rows"') && j.includes('node tools/orb-state.mjs .') && /timeout-minutes: 45/.test(j) && (j.match(/horde-split\.mjs [abc]\)/g) || []).length === 1; }), jobs.map(([id]) => job(id).length).join());
const needs = /\n    needs: \[([^\]]*)\]/.exec(ci.slice(ci.indexOf('\n  deploy:')));
check('all three jobs gate the deploy, and each has a written budget within two thirds of its limit', needs && jobs.every(([id]) => needs[1].split(',').map((x) => x.trim()).includes(id)) && (() => { const B = JSON.parse(readFileSync(join(ROOT, 'tools', 'ci-budgets.json'), 'utf8')); const t = B.jobs || B; return jobs.every(([id]) => t[id] && t[id].limitMin === 45 && t[id].budgetMin === 30); })());
console.log(failed ? `horde split self-test FAILED: ${failed} of ${ran}` : `horde split self-test ok: ${ran} checks`);
process.exit(failed ? 1 : 0);
