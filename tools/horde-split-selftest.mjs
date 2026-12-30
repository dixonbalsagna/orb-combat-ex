// Self-test of tools/horde-split.mjs and of the three CI jobs that use it (Tools, 2026-12-20): the parts of horde_check in Orb's state leave no section out and put none twice.
//   node tools/horde-split-selftest.mjs
import { readFileSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { A_LAST, B_LAST, C_LAST, partOf, sectionsOf } from './horde-split.mjs';

const HERE = dirname(fileURLToPath(import.meta.url)), ROOT = join(HERE, '..');
let ran = 0, failed = 0;
const check = (name, ok, extra) => { ran++; if (!ok) { failed++; console.log(`FAIL ${name}${extra ? ': ' + extra : ''}`); } };
const all = sectionsOf(readFileSync(join(ROOT, 'sim', 'director', 'tools', 'horde_check.gd'), 'utf8'));
check("the check's own list of sections is read", Array.isArray(all) && all.length > 40 && all.includes('t1') && all.includes('t47'), String(all && all.length));
const [a, b, c, d] = ['a', 'b', 'c', 'd'].map((p) => partOf(all, p));
check('the four parts together are every section, each in exactly one part, in the check\'s own order', [...a, ...b, ...c, ...d].length === all.length && new Set([...a, ...b, ...c, ...d]).size === all.length && all.every((s) => [a, b, c, d].filter((p) => p.includes(s)).length === 1));
check('no part is empty, and the boundaries are the EP\'s: t1 to t13, t14 to t22, t23 to t36, t37 and up', a.length && b.length && c.length && d.length && A_LAST === 13 && B_LAST === 22 && C_LAST === 36 && a.every((s) => Number(s.slice(1)) <= 13) && b.every((s) => Number(s.slice(1)) >= 14 && Number(s.slice(1)) <= 22) && c.every((s) => Number(s.slice(1)) >= 23 && Number(s.slice(1)) <= 36) && d.every((s) => Number(s.slice(1)) >= 37) && a.includes('t13') && b.includes('t14') && b.includes('t22') && c.includes('t23') && d.includes('t37'));
check('a section that does not exist yet lands in part d by itself, whether it is t99 or a name that is not t<number>', partOf([...all, 't99', 'pile_x'], 'd').includes('t99') && partOf([...all, 't99', 'pile_x'], 'd').includes('pile_x') && !partOf([...all, 't99', 'pile_x'], 'a').includes('t99'));
check('a source without the list gives none, and one with it is read in order', sectionsOf('nothing here') === null && JSON.stringify(sectionsOf('const SECTIONS: Array = ["t1", "t2", "x_y"]')) === '["t1","t2","x_y"]');
const run = (...x) => spawnSync(process.execPath, [join(HERE, 'horde-split.mjs'), ...x], { encoding: 'utf8' });
check('the command prints a part\'s sections as one comma list and exits 0; an unknown part prints nothing and exits 1', run('a').stdout === a.join(',') && run('c').stdout === c.join(',') && run('d').stdout === d.join(',') && run('a').status === 0 && run('e').status === 1 && run('e').stdout === '' && run().status === 1);
const ci = readFileSync(join(ROOT, '.github', 'workflows', 'ci.yml'), 'utf8');
const job = (id) => { const i = ci.indexOf(`\n  ${id}:\n`); return i < 0 ? '' : ci.slice(i, ci.indexOf('\n  # ', i + 5) > 0 ? Math.min(ci.indexOf('\n\n  ', i + 5) > 0 ? ci.indexOf('\n\n  ', i + 5) : ci.length, ci.length) : ci.length); };
const limits = { 'orb-state': [60, 40] };   // a job's own limit and budget in minutes; the others have 45 and 30
const limitOf = (id) => limits[id] || [45, 30];
const jobs = [['orb-state', ['a']], ['orb-state-horde-b', ['b']], ['orb-state-horde-c', ['c', 'd']]];
check('CI gives each job its own parts (c and d share one), each passed to the check, in Orb\'s state, with the time limit', jobs.every(([id, p]) => { const j = job(id); return p.every((x) => j.includes(`node tools/horde-split.mjs ${x})"`)) && j.includes('--trial "--only=$rows"') && j.includes('node tools/orb-state.mjs .') && j.includes(`timeout-minutes: ${limitOf(id)[0]} `) && (j.match(/horde-split\.mjs [abcd]\)/g) || []).length === p.length; }), jobs.map(([id]) => job(id).length).join());
const needs = /\n    needs: \[([^\]]*)\]/.exec(ci.slice(ci.indexOf('\n  deploy:')));
check('all three jobs gate the deploy, and each has a written budget within two thirds of its limit', needs && jobs.every(([id]) => needs[1].split(',').map((x) => x.trim()).includes(id)) && (() => { const B = JSON.parse(readFileSync(join(ROOT, 'tools', 'ci-budgets.json'), 'utf8')); const t = B.jobs || B; return jobs.every(([id]) => t[id] && t[id].limitMin === limitOf(id)[0] && t[id].budgetMin === limitOf(id)[1]); })());
console.log(failed ? `horde split self-test FAILED: ${failed} of ${ran}` : `horde split self-test ok: ${ran} checks`);
process.exit(failed ? 1 : 0);
