// The narration tripwire (Tools, 2026-12-18; the EP's brief, Accessibility's suggestion for Legal RL-410 condition (d)).
//
// The rule: narration on the setup page must speak the flashing notice in full first, and hold "I understand, start" until it finishes (Legal RL-410 (d); Accessibility's note). Nothing in the game speaks
// or names anything for a screen reader today, so the rule has nothing to hold. This check is the tripwire that makes the day someone adds speech or accessibility names to the game a deliberate one:
// it fails if `tts_speak`, or any `accessibility_*` call or property (accessibility_name, accessibility_description, accessibility_live, accessibility_role, set_accessibility_name and the like), appears in
// ui/, render/ or audio/. Accessibility searched at 2db78dae0 and found none.
//
//   node tools/lint-narration.mjs            the check (CI, the data job): any hit outside the allow list of tools/narration-tripwire.json fails
//   node tools/lint-narration.mjs --list     every hit (path:line text), allowed or not
//   node tools/lint-narration.mjs --json     the hits as JSON
//
// What it reads: the text files of ui/, render/ and audio/ (.gd, .tscn, .tres, .cfg, .json, .gdshader, .gdshaderinc), tracked or not yet tracked, with GDScript comments cut out (a # outside a string cuts the
// rest of the line; a line of a .tscn, .tres or .cfg starting with ; is a comment). A hit in a string still counts: set("accessibility_name", ...) is a call.
// When narration is meant to land, its owner puts the file in "allow" of tools/narration-tripwire.json, with a reason that says how the setup page meets the rule, on the EP's word. Node built-ins and git only.
import { execFileSync } from 'node:child_process';
import { existsSync, readFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const CFG = join(ROOT, 'tools', 'narration-tripwire.json');
export const DIRS = ['ui/', 'render/', 'audio/'];
export const EXTS = ['.gd', '.tscn', '.tres', '.cfg', '.json', '.gdshader', '.gdshaderinc'];
const HIT = /tts_speak|accessibility_[a-z_]+/g;
export const RULE = 'Narration on the setup page must speak the flashing notice in full first and hold "I understand, start" until it finishes (Legal RL-410 (d); Accessibility\'s note).';

/** A source without its comments: GDScript # (outside a string), and ; at the start of a .tscn, .tres or .cfg line. Pure. */
export function stripComments(text, path = 'x.gd') {
  const semi = /\.(tscn|tres|cfg)$/.test(path);
  const hash = /\.(gd|gdshader|gdshaderinc)$/.test(path);
  return text.split('\n').map((line) => {
    if (semi && /^\s*;/.test(line)) return '';
    if (!hash) return line;
    let q = '';
    for (let i = 0; i < line.length; i++) {
      const c = line[i];
      if (q) { if (c === '\\') i++; else if (c === q) q = ''; } else if (c === '"' || c === "'") q = c; else if (c === '#') return line.slice(0, i);
    }
    return line;
  }).join('\n');
}

/** Whether a path is one this check reads: under ui/, render/ or audio/ and a text extension. Pure. */
export function inScope(path) {
  return DIRS.some((d) => path.startsWith(d)) && EXTS.some((e) => path.endsWith(e));
}

/** Every hit as { path, line, text, word }, from { path: text }. Pure. */
export function findHits(files) {
  const out = [];
  for (const path of Object.keys(files).sort()) {
    if (!inScope(path)) continue;
    stripComments(files[path], path).split('\n').forEach((line, i) => {
      for (const m of line.matchAll(HIT)) out.push({ path, line: i + 1, text: line.trim().slice(0, 120), word: m[0] });
    });
  }
  return out;
}

/** The allow list: the entries ({ path, reason }) that are well formed (a path and a reason of at least 3 characters), and the problems with the rest. Pure. */
export function readAllow(cfg) {
  const ok = new Set();
  const problems = [];
  for (const e of (cfg && cfg.allow) || []) {
    if (!e || typeof e.path !== 'string' || !e.path) problems.push('an allow entry has no path');
    else if (typeof e.reason !== 'string' || e.reason.trim().length < 3) problems.push(`${e.path}: the allow entry needs a reason (how the setup page meets the rule)`);
    else ok.add(e.path);
  }
  return { ok, problems };
}

/** { fresh: hits not allowed (fail), unused: allowed paths with no hit (warn), problems } . Pure. */
export function judge(hits, cfg) {
  const { ok, problems } = readAllow(cfg);
  const hitPaths = new Set(hits.map((h) => h.path));
  return { fresh: hits.filter((h) => !ok.has(h.path)), unused: [...ok].filter((p) => !hitPaths.has(p)).sort(), problems };
}

function readTree() {
  const names = execFileSync('git', ['ls-files', '-co', '--exclude-standard', '--', ...DIRS], { cwd: ROOT, encoding: 'utf8', maxBuffer: 1 << 26 }).split('\n').filter(Boolean);
  const files = {};
  for (const p of [...new Set(names)]) if (inScope(p) && existsSync(join(ROOT, p))) files[p] = readFileSync(join(ROOT, p), 'utf8');
  return files;
}

export function run(argv) {
  const files = readTree();
  const cfg = existsSync(CFG) ? JSON.parse(readFileSync(CFG, 'utf8')) : {};
  const hits = findHits(files);
  const { fresh, unused, problems } = judge(hits, cfg);
  if (argv.includes('--json')) { console.log(JSON.stringify(hits, null, 1)); return 0; }
  if (argv.includes('--list')) {
    for (const h of hits) console.log(`${h.path}:${h.line}  ${h.word}  ${h.text}`);
    console.log(`${hits.length} hit(s) in ${Object.keys(files).length} files of ui/, render/, audio/; ${fresh.length} not allowed`);
    return 0;
  }
  for (const p of unused) console.log(`note  ${p} is in the allow list of tools/narration-tripwire.json but has no hit now: take it out`);
  for (const p of problems) console.log(`FAIL  tools/narration-tripwire.json: ${p}`);
  for (const h of fresh) console.log(`FAIL  ${h.path}:${h.line}: ${h.word} (${h.text})`);
  if (fresh.length || problems.length) {
    console.log(`narration tripwire FAILED: ${fresh.length} hit(s) of tts_speak or accessibility_* in ui/, render/ or audio/.`);
    console.log(`The rule: ${RULE} If narration is meant to land, its owner adds the file to "allow" in tools/narration-tripwire.json with the reason the setup page meets the rule, on the EP's word (docs/tools/narration-tripwire.md).`);
    return 1;
  }
  console.log(`narration tripwire ok: no tts_speak or accessibility_* in ${Object.keys(files).length} files of ui/, render/, audio/ (${hits.length} hit(s), all allowed)`);
  return 0;
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) process.exit(run(process.argv.slice(2)));
