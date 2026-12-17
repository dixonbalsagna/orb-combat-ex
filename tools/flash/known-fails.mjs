// The Pile-On clips that are known to fail, and a new fail caught (Tools, 2026-12-17; the EP's brief after Rendering found the normal-mode Pile-On clips FAIL on HEAD with nothing in CI to see it).
//
//   node tools/flash/known-fails.mjs <folder with the run-pixels summary.json files, or one summary.json> [--partial] [--json]    judge a reading of the Pile-On clips against the list
//   node tools/flash/known-fails.mjs --check                                                                                     the list itself is whole (CI, the data job)
//
// tools/flash/sources.json `pileonClips` says, for each clip and each mode, what it reads: `expect` ("pass" or "fail"), for a failing one its `owner`, and `read`, the worst reading's primary count when it was marked
// (the reduced mode's on the clip itself, the normal mode's in its `normal` object). A clip over the line is FAIL whatever this says (the release pass and the gate never read it); this file says only whose a
// failure is and whether it is NEW. The GB-025 way: a failure is known when the list names it and its owner.
//   pass expected, pass read    ok
//   fail expected, fail read    KNOWN: named with its owner, and not worse than `read` (a rise of more than 0.5 is WORSE and fails)
//   pass expected, fail read    NEW FAIL: fails the run
//   fail expected, pass read    GOOD NEWS: the list is out of date; take the mark off (a note, not a failure)
//   not in the folder           NOT READ (fails the run unless --partial: a clip that was not read is never a pass)
// Exit 0 ok / known / good news only, 1 a new fail or a worse one, 2 a clip not read or the list not whole. Node built-ins only.
import { existsSync, readFileSync, readdirSync, statSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { requiredClips } from './clips.mjs';

const here = dirname(fileURLToPath(import.meta.url));
export const WORSE_BY = 0.5;   // a known failure may read this much more than when it was marked before it counts as worse

/** The Pile-On clips of the set with what the list says of each: [{ id, reduced, expect ('pass' by default), owner, read }]. Pure given `sources`. */
export function listOf(sources) {
  const src = sources || JSON.parse(readFileSync(join(here, 'sources.json'), 'utf8'));
  const out = [];
  for (const pc of src.pileonClips || []) for (const reduced of [false, true]) {
    const m = reduced ? pc : pc.normal || {};
    out.push({ id: `${pc.id}-${reduced ? 'reduced' : 'normal'}`, reduced, expect: m.expect || 'pass', owner: m.owner || null, read: typeof m.read === 'number' ? m.read : null, marked: !!m.expect });
  }
  return out;
}

/** Problems with the list itself: every clip has both modes marked, a failing one names its owner and the number it read, a passing one names neither. Pure. */
export function listProblems(sources) {
  const out = [];
  for (const c of listOf(sources)) {
    if (!c.marked) out.push(`${c.id}: no expect (pass or fail) for this mode`);
    else if (c.expect !== 'pass' && c.expect !== 'fail') out.push(`${c.id}: expect must be "pass" or "fail", not "${c.expect}"`);
    else if (c.expect === 'fail' && !c.owner) out.push(`${c.id}: expected to fail and no owner named`);
    else if (c.expect === 'fail' && c.read === null) out.push(`${c.id}: expected to fail and no \`read\` (the primary count when it was marked)`);
    else if (c.expect === 'pass' && (c.owner || c.read !== null)) out.push(`${c.id}: expected to pass, so no owner and no \`read\``);
  }
  return out;
}

/** The judgement of a summary's rows ({ id, error?, result }) against the list. { code, lines, notes, rows }. Pure. */
export function judge(rows, list, { partial = false } = {}) {
  const by = new Map((rows || []).map((r) => [r && r.id, r]));
  const out = { code: 0, lines: [], notes: [], rows: [] };
  const worse = [], fresh = [], unread = [];
  for (const c of list) {
    const row = by.get(c.id);
    if (!row) { if (!partial) unread.push(`${c.id}: no row in the summary`); continue; }
    const cb = row.result && row.result.combined;
    if (row.error || !cb || typeof cb.primary !== 'number') { unread.push(`${c.id}: ${row.error ? String(row.error).slice(0, 120) : 'the row holds no reading'}`); continue; }
    const got = cb.verdict === 'PASS' ? 'pass' : 'fail';
    const line = { id: c.id, expect: c.expect, got, primary: cb.primary, owner: c.owner, read: c.read };
    out.rows.push(line);
    if (c.expect === 'pass' && got === 'fail') fresh.push(`NEW FAIL  ${c.id}: expected to pass and reads ${cb.primary} (${cb.verdict})`);
    else if (c.expect === 'fail' && got === 'fail') {
      if (c.read !== null && cb.primary > c.read + WORSE_BY + 1e-9) worse.push(`WORSE  ${c.id}: known failure (${c.owner}) read ${c.read} when marked, reads ${cb.primary} now`);
      else out.notes.push(`known  ${c.id}: ${cb.primary} (${c.owner}; marked at ${c.read})`);
    } else if (c.expect === 'fail' && got === 'pass') out.notes.push(`good news  ${c.id}: expected to fail (${c.owner}) and reads ${cb.primary} (${cb.verdict}): take the mark off in tools/flash/sources.json`);
  }
  out.lines.push(...fresh, ...worse, ...unread.map((u) => `NOT READ  ${u}`));
  out.code = fresh.length || worse.length ? 1 : unread.length ? 2 : 0;
  if (fresh.length && unread.length) out.code = 1;
  return out;
}

/** The rows of a folder of summary.json files (or one file). */
export function readSummaries(where) {
  const files = [];
  const walk = (p) => {
    if (!existsSync(p)) return;
    if (statSync(p).isFile()) { if (/summary\.json$/.test(p)) files.push(p); return; }
    for (const f of readdirSync(p)) walk(join(p, f));
  };
  walk(resolve(where));
  const rows = [];
  for (const f of files) { try { const j = JSON.parse(readFileSync(f, 'utf8')); rows.push(...(Array.isArray(j) ? j : j.rows || j.clips || [])); } catch { /* an unreadable file reads no rows */ } }
  return rows;
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const argv = process.argv.slice(2);
  if (argv.includes('--check')) {
    const p = listProblems();
    const ids = requiredClips().filter((c) => c.pileOn).map((c) => c.id);
    const want = listOf().map((c) => c.id);
    if (ids.join() !== want.join()) p.push('the clip set and the list disagree on the Pile-On clips');
    for (const m of p) console.log(`FAIL  ${m}`);
    console.log(p.length ? `known-fails list FAILED: ${p.length} problem(s)` : `known-fails list ok: ${want.length} Pile-On clips, ${listOf().filter((c) => c.expect === 'fail').length} expected to fail, each with its owner`);
    process.exit(p.length ? 2 : 0);
  }
  const where = argv.find((a) => !a.startsWith('--'));
  if (!where) { console.error('usage: node tools/flash/known-fails.mjs <folder with summary.json files> [--partial] [--json] | --check'); process.exit(2); }
  const j = judge(readSummaries(where), listOf(), { partial: argv.includes('--partial') });
  if (argv.includes('--json')) console.log(JSON.stringify(j, null, 1));
  else { for (const l of [...j.lines, ...j.notes]) console.log(l); console.log(j.code === 0 ? `known-fails ok: ${j.rows.length} Pile-On clips read, ${j.notes.filter((n) => n.startsWith('known')).length} known failures` : `known-fails: exit ${j.code}`); }
  process.exit(j.code);
}
