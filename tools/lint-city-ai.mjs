// The city-AI lint (Tools, 2026-12-18; ADR 0014 and Game Design's rulings-2026-12-18.md section 1.1): with the switch plain_fight on (data/director/plain_fight.json, DirPlainFight.on()), nothing in sim/director may
// read a fighter's care, role or meters, the lived-in count near a town, or DirLocation; the computer's input may not read a building, a swing's places or the shown list; and SimForms.wrecked takes no fill from a wreck.
// This is the static half of that gate, a ratchet like the Pile-On default lint.
//
//   node tools/lint-city-ai.mjs            the check (CI, the data job): a read of one of the kinds below that is not on the switch's off path or annotated, and is over the baseline, fails
//   node tools/lint-city-ai.mjs --list     every read by kind, file and owner, with the lines
//   node tools/lint-city-ai.mjs --write    rewrites the baseline (tools/city-ai.json "known") to today's counts; only to take reads OUT of it (a fixed file) or to start it
//   node tools/lint-city-ai.mjs --json     the reads as JSON
//
// What it reads: every tracked sim/director/**/*.gd outside tools/ and test/, comments cut out (the JS files are the parity oracle and are not read), and the function wrecked of sim/core/forms.gd. The kinds: care,
//   role (.role, get("role"), _persOf, "hero", "villain", "rival"),
//   meters (menace, anguish), towns (popHist, DirLocation, livedNear, livedMass), and in the computer's input only (ai.gd, and every function named ai*, _ai* or aiInput) backdrop (a swing's places, the shown list)
//   and buildings (S.buildings, WorldStructures, DirWalk, wall(, _read(), and wreck (every line of SimForms.wrecked: Witness's fill from a wreck). docs/tools/city-ai-lint.md has the table.
// A read is allowed by one of three things. (0) The switch plain_fight (DirPlainFight.on()): a read only its OFF path reaches (if not sw:, the else of if sw:, after a guard clause if sw: return, a ternary) is the old path. (1) The comment `# city-ai: <why>` on its line or the line above, for a read that is the same for every fighter (a neutral term) or off for a reason (0) cannot say. (2) The baseline "known" of tools/city-ai.json: today's count of unannotated reads in each file and kind (the ratchet). A count over the baseline fails;
// a count under it only warns (take it out with --write). The switch does not exist yet; when Encounter lands it, each old path carries the comment or leaves the baseline, and the list only gets shorter.
// It proves only that no NEW read creeps in and that every read that is left is named; the switch-on behaviour itself is Encounter's rows (a launch, a throw and a swing score the same whichever
// fighter attacks) and QA's duel read. Node built-ins and git only.
import { execFileSync } from 'node:child_process';
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { ownerMap, stripComments } from './lint-horde-default.mjs';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const CFG = join(ROOT, 'tools', 'city-ai.json');

export const KINDS = {
  care: /\bcare\w*|\bCARE_\w+/g,
  role: /\.role\b|\.get\("role"|"hero"|"villain"|"rival"|\b_persOf\b/g,
  meters: /menace\w*|anguish\w*|\bhasMenace\b|\bhasAnguish\b/gi,
  towns: /\bpopHist\b|\bDirLocation\b|\blivedNear\b|\blivedMass\b/g,
  // the computer's input only:
  backdrop: /\bDirSwing\b|\bS\.swing\b|\bDirHorde\.shown\b|\bshown\s*\(|\bT_SHOWN\b|\bT_LENS\b|\bWorldLandmarks\b|\bnudgeList\b|\bleanPick\b/g,
  buildings: /\bS\.buildings\b|\bWorldStructures\b|\bWorldCollateral\b|\bWorldBrunt\b|\bDirWalk\b|\b_read\s*\(|\bwall\s*\(/g,
};
const INPUT_ONLY = new Set(['backdrop', 'buildings']);
// Files outside sim/director that the lint also reads, and what: { path: { fn: the one function read, kind } }. forms.gd's `wrecked` is where Witness takes its fill from a wreck (rulings 12-18 section 1.1).
export const EXTRA = { 'sim/core/forms.gd': { fn: 'wrecked', kind: 'wreck' } };
export const SWITCH = 'DirPlainFight.on';   // the city-AI switch (Encounter: data/director/plain_fight.json, read through DirPlainFight.on())
const ANNOTATION = /#[ \t]*city-ai:[ \t]*\S.{2,}$/;
const FUNC = /^(?:static\s+)?func\s+(\w+)/;
const AI_FUNC = /^(?:_?ai[A-Z_]\w*|_ai|aiInput)$/;

/** Whether a path is one the lint reads: a GDScript file under sim/director that is neither a tool nor a test, or one of EXTRA. Pure. */
export function inScope(path) {
  return (/^sim\/director\/.+\.gd$/.test(path) && !/\/(tools|test)\//.test(path)) || path in EXTRA;
}

const indentOf = (l) => /^[ \t]*/.exec(l)[0].length;
const blank = (l) => /^\s*$/.test(l);

/** The lines that are reachable only with the switch OFF (so a read there is the old path, allowed): inside `if not sw:` (also `if not sw and ...`), the `else` of a plain `if sw:`, the rest of a block after `if sw:` whose body
 *  returns, and the lines of a function after a guard clause. `names` are local names for the switch (`var plain := DirPlainFight.on()`). Returns a Set of 0-based line numbers. Pure. */
export function offLines(code, names = []) {
  const sw = `(?:${SWITCH.replace('.', '\\.')}\\s*\\(\\s*\\)${names.map((n) => `|\\b${n}\\b`).join('')})`;
  const NOT = new RegExp(`^\\s*(?:el)?if\\s+(?:not\\s+${sw}|\\(?\\s*not\\s+${sw}\\s*\\)?\\s+and\\s+.+|.+\\s+and\\s+not\\s+${sw})\\s*:\\s*(.*)$`);
  const FIRST = new RegExp(`^\\s*(?:el)?if\\s+\\(?\\s*not\\s+${sw}\\s*\\)?\\s+and\\s`);   // `not sw and X`: X is read only with the switch off
  const PLAIN = new RegExp(`^\\s*(?:el)?if\\s+${sw}\\s*:\\s*(.*)$`);
  const off = new Set();
  const bodyEnd = (i) => { const ind = indentOf(code[i]); let j = i + 1, last = i; for (; j < code.length; j++) { if (blank(code[j])) continue; if (indentOf(code[j]) <= ind) break; last = j; } return last; };
  const markBody = (i) => { const e = bodyEnd(i); for (let j = i + 1; j <= e; j++) off.add(j); return e; };
  for (let i = 0; i < code.length; i++) {
    const l = code[i];
    let m = NOT.exec(l);
    if (m) { if (m[1].trim() || FIRST.test(l)) off.add(i); markBody(i); continue; }
    m = PLAIN.exec(l);
    if (!m) continue;
    const ind = indentOf(l);
    // the else of a plain `if sw:` is the old path
    const e = bodyEnd(i);
    let k = e + 1; while (k < code.length && blank(code[k])) k++;
    if (k < code.length && indentOf(code[k]) === ind && /^\s*else\s*:/.test(code[k])) { off.add(k); markBody(k); }
    // a body that returns leaves the rest of the block to the old path
    let returns = /^\s*return\b/.test(m[1]);
    for (let j = i + 1; j <= e && !returns; j++) if (!blank(code[j]) && indentOf(code[j]) === indentOf(code[i + 1] || '') && /^\s*return\b/.test(code[j])) returns = true;
    if (returns) for (let j = e + 1; j < code.length; j++) { if (!blank(code[j]) && indentOf(code[j]) < ind) break; off.add(j); }
  }
  return off;
}

/** A line split at a ternary on the switch: [{ text, off }] (`a if not sw else b`: a is the old path; `a if sw else b`: b is). The whole line when there is none. Pure. */
export function segments(line, names = []) {
  const sw = `(?:${SWITCH.replace('.', '\\.')}\\s*\\(\\s*\\)${names.map((n) => `|\\b${n}\\b`).join('')})`;
  const m = new RegExp(`^(\\s*(?!(?:el)?if\\b).*?)\\s+if\\s+(not\\s+)?${sw}\\s+else\\s+(.*)$`).exec(line);
  if (!m) return [{ text: line, off: false }];
  return m[2] ? [{ text: m[1], off: true }, { text: m[3], off: false }] : [{ text: m[1], off: false }, { text: m[3], off: true }];
}

/** The reads of one file: [{ kind, line, fn, text, annotated, off }], in order. `off` is a read only the switch's off path reaches; `annotated` has the `# city-ai:` comment. Pure. */
export function readsOf(path, text) {
  const raw = text.split('\n');
  const code = stripComments(text).split('\n');
  const names = [...new Set([...text.matchAll(/^\s*(?:var\s+)?(\w+)\s*(?::\s*\w+\s*)?:?=\s*DirPlainFight\.on\s*\(/gm)].map((m) => m[1]))];
  const offs = offLines(code, names);
  const extra = EXTRA[path];
  const out = [];
  let fn = '';
  for (let i = 0; i < code.length; i++) {
    const f = FUNC.exec(code[i]);
    if (f) fn = f[1];
    const input = /(^|\/)ai\.gd$/.test(path) || AI_FUNC.test(fn);
    const annotated = ANNOTATION.test(raw[i]) || (i > 0 && ANNOTATION.test(raw[i - 1]) && /^\s*#/.test(raw[i - 1]));
    const segs = segments(code[i], names);
    if (extra) {
      if (fn === extra.fn && !f && !blank(code[i])) out.push({ kind: extra.kind, line: i + 1, fn, text: raw[i].trim().slice(0, 140), annotated, off: offs.has(i) });
      continue;
    }
    for (const [kind, re] of Object.entries(KINDS)) {
      if (INPUT_ONLY.has(kind) && !input) continue;
      for (const s of segs) {
        re.lastIndex = 0;
        if (re.test(s.text)) { out.push({ kind, line: i + 1, fn, text: raw[i].trim().slice(0, 140), annotated, off: s.off || offs.has(i) }); break; }
      }
    }
  }
  return out;
}

/** The counts of reads that are neither annotated nor on the switch's off path, { file: { kind: n } }, from { path: text }. Pure. */
export function counts(files) {
  const out = {};
  for (const [path, text] of Object.entries(files)) {
    if (!inScope(path)) continue;
    for (const r of readsOf(path, text)) if (!r.annotated && !r.off) { out[path] ||= {}; out[path][r.kind] = (out[path][r.kind] || 0) + 1; }
  }
  return out;
}

/** The ratchet: { fresh: [{ file, kind, now, known }] over the baseline (fail), stale: under it (warn) }. Pure. */
export function ratchet(now, known) {
  const fresh = [], stale = [];
  const files = new Set([...Object.keys(now), ...Object.keys(known || {})]);
  for (const file of [...files].sort()) {
    const kinds = new Set([...Object.keys(now[file] || {}), ...Object.keys((known || {})[file] || {})]);
    for (const kind of [...kinds].sort()) {
      const n = (now[file] || {})[kind] || 0, k = ((known || {})[file] || {})[kind] || 0;
      if (n > k) fresh.push({ file, kind, now: n, known: k });
      else if (n < k) stale.push({ file, kind, now: n, known: k });
    }
  }
  return { fresh, stale };
}

function trackedFiles() {
  return execFileSync('git', ['ls-files', 'sim/director', ...Object.keys(EXTRA)], { cwd: ROOT, encoding: 'utf8' }).split('\n').filter(inScope);
}

function run(argv) {
  const cfg = existsSync(CFG) ? JSON.parse(readFileSync(CFG, 'utf8')) : { known: {} };
  const paths = trackedFiles();
  const files = Object.fromEntries(paths.map((p) => [p, readFileSync(join(ROOT, p), 'utf8')]));
  const now = counts(files);
  const owner = ownerMap(readFileSync(join(ROOT, 'DIRECTORS.md'), 'utf8'), cfg.ownerFallbacks || {});
  if (argv.includes('--json')) {
    console.log(JSON.stringify(paths.flatMap((p) => readsOf(p, files[p]).map((r) => ({ path: p, owner: owner(p), ...r }))), null, 1));
    return 0;
  }
  if (argv.includes('--list')) {
    const by = {};
    for (const p of paths) for (const r of readsOf(p, files[p])) ((by[owner(p)] ||= {})[p] ||= []).push(r);
    let total = 0, ann = 0;
    for (const o of Object.keys(by).sort()) {
      console.log(o);
      for (const p of Object.keys(by[o]).sort()) {
        const rs = by[o][p];
        const k = {};
        for (const r of rs) { total++; if (r.annotated || r.off) ann++; else k[r.kind] = (k[r.kind] || 0) + 1; }
        console.log(`  ${p}: ${Object.entries(k).map(([a, b]) => `${a} ${b}`).join(', ') || 'all annotated'}`);
        for (const r of rs) console.log(`      ${r.off ? 'off' : r.annotated ? 'ok ' : '   '} ${String(r.line).padStart(5)} ${r.kind.padEnd(8)} ${r.fn}: ${r.text}`);
      }
    }
    console.log(`${total} reads in ${paths.length} files, ${ann} annotated, ${total - ann} counted against the baseline`);
    return 0;
  }
  if (argv.includes('--write')) {
    cfg.known = now;
    writeFileSync(CFG, JSON.stringify(cfg, null, 2) + '\n');
    console.log(`baseline written: ${Object.keys(now).length} files, ${Object.values(now).reduce((a, k) => a + Object.values(k).reduce((x, y) => x + y, 0), 0)} reads`);
    return 0;
  }
  const { fresh, stale } = ratchet(now, cfg.known);
  for (const s of stale) console.log(`note  ${s.file}: ${s.kind} reads fell from ${s.known} to ${s.now}: take them out of tools/city-ai.json (node tools/lint-city-ai.mjs --write)`);
  if (fresh.length) {
    for (const f of fresh) console.log(`FAIL  ${f.file}: ${f.now} unannotated ${f.kind} read(s), the baseline allows ${f.known}. ADR 0014: no fighter's choice reads towns, care, a role or the meters, and the computer's input reads no swing target or shown list. Take the read out, or (if it is the old path behind the switch, or the same for everyone) add the comment "# city-ai: <why>" on its line or the line above. See node tools/lint-city-ai.mjs --list`);
    console.log(`city-ai lint FAILED: ${fresh.length} file/kind(s) over the baseline`);
    return 1;
  }
  const total = Object.values(now).reduce((a, k) => a + Object.values(k).reduce((x, y) => x + y, 0), 0);
  console.log(`city-ai lint ok: ${total} unannotated reads in ${Object.keys(now).length} of ${paths.length} files, none over the baseline; ${stale.length} below it`);
  return 0;
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) process.exit(run(process.argv.slice(2)));
