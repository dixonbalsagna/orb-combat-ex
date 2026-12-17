// Self-test of tools/flash/known-fails.mjs (Tools, 2026-12-17): a new fail is caught, a known one is only named, a worse one fails, a clip not read is never a pass, good news is a note, and the list itself is held whole.
import { judge, listOf, listProblems } from './known-fails.mjs';

let fails = 0, n = 0;
const ok = (c, what) => { n++; if (!c) { fails++; console.log('FAIL  ' + what); } };
const row = (id, primary, verdict) => ({ id, result: { combined: { primary, verdict } } });
const src = (extra = {}) => ({ pileonClips: [{ id: 'p-a', expect: 'pass', normal: { expect: 'fail', owner: 'Camera: x', read: 5 }, ...extra }, { id: 'p-b', expect: 'fail', owner: 'Camera: y', read: 3, normal: { expect: 'pass' } }] });
const list = listOf(src());
ok(list.map((c) => c.id).join() === 'p-a-normal,p-a-reduced,p-b-normal,p-b-reduced', 'both modes of every clip are listed, normal first');
ok(listProblems(src()).length === 0, 'a whole list has no problems: ' + listProblems(src()).join('; '));

const rows = (o) => [row('p-a-normal', o.an ?? 5, o.anv ?? 'FAIL'), row('p-a-reduced', o.ar ?? 2, o.arv ?? 'PASS'), row('p-b-normal', o.bn ?? 2, o.bnv ?? 'PASS'), row('p-b-reduced', o.br ?? 3, o.brv ?? 'FAIL')];
let j = judge(rows({}), list);
ok(j.code === 0 && j.notes.filter((x) => x.startsWith('known')).length === 2, 'two known failures: named, not failed');
j = judge(rows({ ar: 4, arv: 'FAIL' }), list);
ok(j.code === 1 && j.lines.some((l) => l.startsWith('NEW FAIL  p-a-reduced')), 'a clip expected to pass that fails is a NEW FAIL (the planted miss)');
j = judge(rows({ an: 5.5 }), list);
ok(j.code === 0, 'a known failure that reads half a count more is still known');
j = judge(rows({ an: 6 }), list);
ok(j.code === 1 && j.lines.some((l) => l.startsWith('WORSE  p-a-normal')), 'a known failure that reads worse than when it was marked fails the run');
j = judge(rows({ an: 2, anv: 'PASS' }), list);
ok(j.code === 0 && j.notes.some((x) => x.startsWith('good news  p-a-normal')), 'a known failure that now passes is good news, a note');
j = judge(rows({}).slice(0, 3), list);
ok(j.code === 2 && j.lines.some((l) => l.startsWith('NOT READ  p-b-reduced')), 'a clip that was not read fails the run (code 2)');
ok(judge(rows({}).slice(0, 3), list, { partial: true }).code === 0, '--partial lets a subset be judged');
j = judge([...rows({}).slice(0, 3), { id: 'p-b-reduced', error: 'starved' }], list);
ok(j.code === 2, 'an error row is not read');
j = judge([...rows({ ar: 4, arv: 'FAIL' }).slice(0, 2), ...rows({}).slice(2, 3)], list);
ok(j.code === 1, 'a new fail outranks a clip not read');

ok(listProblems({ pileonClips: [{ id: 'q', expect: 'fail', owner: 'Camera', read: 4, normal: { expect: 'fail', owner: 'Camera', read: 4 } }] }).length === 0, 'a failing clip with its owner and reading is whole');
ok(listProblems({ pileonClips: [{ id: 'q', expect: 'fail', read: 4, normal: { expect: 'pass' } }] }).some((p) => /no owner/.test(p)), 'a failing clip with no owner is a problem');
ok(listProblems({ pileonClips: [{ id: 'q', expect: 'fail', owner: 'C', normal: { expect: 'pass' } }] }).some((p) => /no `read`/.test(p)), 'a failing clip with no reading is a problem');
ok(listProblems({ pileonClips: [{ id: 'q', expect: 'pass' }] }).some((p) => /q-normal: no expect/.test(p)), 'a mode with no mark is a problem: the normal mode must be said');
ok(listProblems({ pileonClips: [{ id: 'q', expect: 'pass', owner: 'C', normal: { expect: 'pass' } }] }).some((p) => /so no owner/.test(p)), 'a passing clip names no owner');

console.log(fails ? `known-fails self-test FAILED: ${fails} of ${n}` : `known-fails self-test ok: ${n} checks`);
process.exit(fails ? 1 : 0);
