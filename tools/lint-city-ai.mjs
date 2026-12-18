// The city-AI lint (Tools, 2026-12-18; ADR 0014 and Game Design's rulings-2026-12-18.md section 1.1): with the city-AI switch on, nothing in sim/director may read a fighter's care, role or meters,
// the lived-in count near a town, or DirLocation, and the computer's input may not read a swing's places or the shown list. This is the static half of that gate, a ratchet like the Pile-On default lint.
//
//   node tools/lint-city-ai.mjs            the check (CI, the data job): a read of one of the five kinds below that is not annotated and is over the baseline fails
//   node tools/lint-city-ai.mjs --list     every read by kind, file and owner, with the lines
//   node tools/lint-city-ai.mjs --write    rewrites the baseline (tools/city-ai.json "known") to today's counts; only to take reads OUT of it (a fixed file) or to start it
//   node tools/lint-city-ai.mjs --json     the reads as JSON
//
// What it reads: every tracked sim/director/**/*.gd outside tools/ and test/, comments cut out (the JS files are the parity oracle and are not read). The five kinds:
//   care       the word care and what is built on it (care, careW, CARE_W, CARE_R): a fighter's `care` and the data keys named for it
//   role       .role, .get("role"), "hero", "villain", "rival": a fighter's role as a word. (The exchange's "A" and "D" are not roles in this sense and are not read)
//   meters     menace and anguish: the meters (zeroed since Orb's decision 6; their code goes after Alpha)
//   towns      popHist, DirLocation, livedNear, livedMass: how lived-in the ground near a place is. livedNear stays allowed in a score the same for everyone (the open-ground gate, the visit)
//   backdrop   (the computer's input only: ai.gd, and every function named ai*, _ai* or aiInput in any file) DirSwing, S.swing, DirHorde.shown, T_SHOWN, T_LENS, WorldLandmarks, nudgeList, leanPick:
//              a swing's places and the shown list are a backdrop, never an input
// A read is allowed by one of two things. (1) The comment `# city-ai: <why>` on its line or the line above, for a read that is reachable only with the switch OFF (the old path, deleted after Alpha) or one
// that is the same for every fighter (a neutral term). (2) The baseline "known" of tools/city-ai.json: today's count of unannotated reads in each file and kind (the ratchet). A count over the baseline fails;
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
  role: /\.role\b|\.get\("role"|"hero"|"villain"|"rival"/g,
  meters: /menace\w*|anguish\w*|\bhasMenace\b|\bhasAnguish\b/gi,
  towns: /\bpopHist\b|\bDirLocation\b|\blivedNear\b|\blivedMass\b/g,
  backdrop: /\bDirSwing\b|\bS\.swing\b|\bDirHorde\.shown\b|\bshown\s*\(|\bT_SHOWN\b|\bT_LENS\b|\bWorldLandmarks\b|\bnudgeList\b|\bleanPick\b/g,
};
const ANNOTATION = /#[ \t]*city-ai:[ \t]*\S.{2,}$/;
const FUNC = /^(?:static\s+)?func\s+(\w+)/;
const AI_FUNC = /^(?:_?ai[A-Z_]\w*|_ai|aiInput)$/;

/** Whether a path is one the lint reads: a GDScript file under sim/director that is neither a tool nor a test. Pure. */
export function inScope(path) {
  return /^sim\/director\/.+\.gd$/.test(path) && !/\/(tools|test)\//.test(path);
}

/** The reads of one file: [{ kind, line, text, annotated }], in order. `inInput` says which lines are the computer's input (the whole file for ai.gd, else the functions named ai*). Pure. */
export function readsOf(path, text) {
  const raw = text.split('\n');
  const code = stripComments(text).split('\n');
  const out = [];
  let fn = '';
  for (let i = 0; i < code.length; i++) {
    const f = FUNC.exec(code[i]);
    if (f) fn = f[1];
    const input = /(^|\/)ai\.gd$/.test(path) || AI_FUNC.test(fn);
    const annotated = ANNOTATION.test(raw[i]) || (i > 0 && ANNOTATION.test(raw[i - 1]) && /^\s*#/.test(raw[i - 1]));
    for (const [kind, re] of Object.entries(KINDS)) {
      if (kind === 'backdrop' && !input) continue;
      re.lastIndex = 0;
      if (re.test(code[i])) out.push({ kind, line: i + 1, fn, text: raw[i].trim().slice(0, 140), annotated });
    }
  }
  return out;
}

/** The counts of unannotated reads, { file: { kind: n } }, from { path: text }. Pure. */
export function counts(files) {
  const out = {};
  for (const [path, text] of Object.entries(files)) {
    if (!inScope(path)) continue;
    for (const r of readsOf(path, text)) if (!r.annotated) { out[path] ||= {}; out[path][r.kind] = (out[path][r.kind] || 0) + 1; }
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
  return execFileSync('git', ['ls-files', 'sim/director'], { cwd: ROOT, encoding: 'utf8' }).split('\n').filter(inScope);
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
        for (const r of rs) { total++; if (r.annotated) ann++; else k[r.kind] = (k[r.kind] || 0) + 1; }
        console.log(`  ${p}: ${Object.entries(k).map(([a, b]) => `${a} ${b}`).join(', ') || 'all annotated'}`);
        for (const r of rs) console.log(`      ${r.annotated ? 'ok ' : '   '} ${String(r.line).padStart(5)} ${r.kind.padEnd(8)} ${r.fn}: ${r.text}`);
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
