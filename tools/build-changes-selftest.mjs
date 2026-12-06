// Self-test of tools/build-changes.mjs: reading a record's switch list, the difference, the words from the tables, a missing line, and finding the previous record.   node tools/build-changes-selftest.mjs
import { mkdirSync, mkdtempSync, rmSync, utimesSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { RECORD_FILE, changeList, diffSets, findPrevious, switchSetOf, tableLines } from './build-changes.mjs';

let ran = 0, failed = 0;
const check = (name, ok, extra) => { ran++; if (!ok) { failed++; console.log(`FAIL ${name}${extra ? ': ' + extra : ''}`); } };

const SHA_A = '8da9da50' + '0'.repeat(32), SHA_B = '4d920283' + '0'.repeat(32);
const record = (sha, info) => ['Owner-private desktop build (tools/desktop-local-build.mjs), windows', `commit ${sha} (2026-12-04); on main`, 'ok   something', `ok   build_info.json names the switches changed: ${JSON.stringify(info)}`, 'file x.zip'].join('\n');
const A = switchSetOf(record(SHA_A, { features: { dev_keys: true }, trial: ['brawl_hits', 'split_line_choice', 'dev_keys_row_is_not_here'] }));
const B = switchSetOf(record(SHA_B, { features: { dev_keys: true }, trial: ['brawl_hits', 'well', 'fast_settle'] }));
check('a record gives its commit, its trial switches and its feature switches', A && A.sha === SHA_A && A.trial.length === 3 && A.features.dev_keys === true);
check('a record with no switch line, or with a broken one, gives null (older builds)', switchSetOf('commit ' + SHA_A + '\nok   nothing') === null && switchSetOf('build_info.json names the switches changed: {nope') === null && switchSetOf('') === null);

const d = diffSets(A, B);
check('the difference: on now, off now; the developer keys, on in both (a trial row once, a feature now), are not named', d.added.join() === 'well,fast_settle' && d.removed.join() === 'split_line_choice,dev_keys_row_is_not_here' && d.same === 2, JSON.stringify(d));
check('a feature switch that came on or went off is named, either way', diffSets({ sha: 'a', trial: [], features: {} }, { sha: 'b', trial: [], features: { dev_keys: true } }).added.join() === 'dev_keys' && diffSets({ sha: 'a', trial: [], features: { dev_keys: true } }, { sha: 'b', trial: [], features: {} }).removed.join() === 'dev_keys' && diffSets({ sha: 'a', trial: [], features: { dev_keys: false } }, { sha: 'b', trial: [], features: {} }).added.length === 0);

const table = (rows, fl) => tableLines(JSON.stringify({ rows: rows.map(([id, what]) => ({ id, what })), featureLines: fl || {} }));
const nowT = table([['brawl_hits', 'new hit sounds'], ['well', 'the gravity well: you drift toward each other'], ['fast_settle', 'a full flick strikes on that tick']], { dev_keys: 'extra keys' });
const beforeT = table([['brawl_hits', 'new hit sounds'], ['split_line_choice', 'a choice of split line'], ['dev_keys_row_is_not_here', 'old row']]);
const r = changeList(A, B, nowT, beforeT);
check('the list names the gravity well and the quicker flick, with their lines, and nothing is missing', r.missing.length === 0 && r.lines.some((l) => /^\+ well: .*gravity well/.test(l)) && r.lines.some((l) => /^\+ fast_settle: .*full flick/.test(l)), r.lines.join(' | '));
check('a switch that left the table is read from the previous commit\'s table and said so', r.lines.some((l) => /^- split_line_choice: .*no longer switched on here.*choice of split line/.test(l)));
check('the ones on in both builds are counted, not listed', r.same === 2 && !r.lines.some((l) => l.includes('brawl_hits')));

const miss = changeList(A, B, table([['well', 'w']]), beforeT);
check('a changed switch with no line is missing, never left out silently', miss.missing.join() === 'fast_settle', miss.missing.join());
check('a blank line counts as no line', changeList(A, B, table([['well', '   '], ['fast_settle', 'f']]), beforeT).missing.join() === 'well');
const fe = changeList({ sha: SHA_A, trial: [], features: {} }, { sha: SHA_B, trial: [], features: { dev_keys: true } }, nowT, beforeT);
check('a feature switch is worded from featureLines; with none, it is missing', fe.lines.length === 1 && /^\+ dev_keys: now ON.*extra keys/.test(fe.lines[0]) && changeList({ sha: SHA_A, trial: [], features: {} }, { sha: SHA_B, trial: [], features: { dev_keys: true } }, table([]), table([])).missing.join() === 'dev_keys');
check('nothing changed gives an empty list, nothing missing', changeList(B, B, nowT, nowT).lines.length === 0 && changeList(B, B, nowT, nowT).missing.length === 0);
check('a table that is not JSON gives no lines', Object.keys(tableLines('{nope').rows).length === 0 && Object.keys(tableLines('{nope').featureLines).length === 0);

const dir = mkdtempSync(join(tmpdir(), 'bchg-'));
try {
  const put = (name, text, ageSec) => { mkdirSync(join(dir, name), { recursive: true }); const f = join(dir, name, RECORD_FILE); writeFileSync(f, text); const t = new Date(Date.now() - ageSec * 1000); utimesSync(f, t, t); };
  put('old', record('1111111100000000000000000000000000000000', { features: {}, trial: ['x'] }), 300);
  put('mid', record(SHA_A, { features: {}, trial: ['y'] }), 200);
  put('older-format', 'commit ' + SHA_A + '\nno switch line here', 100);
  put('this', record(SHA_B, { features: {}, trial: ['z'] }), 10);
  const p = findPrevious(dir, SHA_B.slice(0, 8));
  check('the previous record is the newest other one that holds a switch list (not this commit\'s, not an older format)', p && p.set.sha === SHA_A && p.folder.endsWith('mid'), p && p.folder);
  check('with nothing else beside it there is no previous', findPrevious(join(dir, 'nowhere'), SHA_B) === null);
} finally { rmSync(dir, { recursive: true, force: true }); }

console.log(`build-changes self-test: ${ran - failed} of ${ran} checks passed`);
process.exit(failed ? 1 : 0);
