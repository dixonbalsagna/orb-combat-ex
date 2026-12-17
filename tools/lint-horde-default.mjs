// The Pile-On default lint (Tools, 2026-12-17; the EP's brief after the trap bit five times): in Orb's state data/fight/horde.json is enabled, so a match whose setup does not name "horde" is a
// Pile-On (sim/core/sim.gd _mSetupsA: setup.get("horde", SimHorde.enabled())). It caught effects_check, b_no_beam_layouts, eleven camera checks, the split sweep and the VFX picture runs, each
// found only after a red run.
//
//   node tools/lint-horde-default.mjs            the check (CI, the data job): a check or test script that starts a match without naming horde, and is not in the baseline, fails
//   node tools/lint-horde-default.mjs --list     every such script by owner (a * marks one a CI job of Orb's state runs: where the trap bites)
//   node tools/lint-horde-default.mjs --write    rewrites the baseline (tools/horde-default.json "known") to today's list; only to take scripts OUT of it after they were fixed
//   node tools/lint-horde-default.mjs --json     the list as JSON
//
// What it reads: the check and test scripts of tools/check-scripts-table.mjs (every tracked *_check.gd, *check.gd, *_test.gd outside docs/), with comments cut out.
//   starts a match  the code calls newMatch(, new_match(, start_match(, SimReplay.recorder( (it starts the match it records) or MatchJob, or uses one of the helper classes listed in tools/horde-default.json "helpers" (the net helpers start a match for the caller)
//   names horde     the code (not a comment) has the word horde anywhere: a "horde" key in the setup, SimHorde, HordeKit, a data read of horde.json. It does not prove the key is in THIS match's setup; it
//                   catches the scripts that never thought of it, which are all five of the misses so far
//   opt-out         a comment line `# horde-default: <why>` (a reason of at least 3 characters) says the script means to follow the data's default: a Pile-On in Orb's state, a duel on main
// The ratchet is the list "known" of tools/horde-default.json: the scripts that miss today. A script that misses and is not in it fails; a listed script that is clean now only warns (take it out with
// --write). A new check is written with "horde" in its setup, or with the opt-out comment. Node built-ins and git only.
import { execFileSync } from 'node:child_process';
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { listScripts, namedInWorkflows, namedByRunner } from './check-scripts-table.mjs';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const CFG = join(ROOT, 'tools', 'horde-default.json');
const START = /\bnewMatch\s*\(|\bnew_match\s*\(|\bstart_match\s*\(|\bMatchJob\b|\bSimReplay\.recorder\s*\(/;
const OPT_OUT = /^[ \t]*#[ \t]*horde-default:[ \t]*\S.{2,}$/m;

/** A GDScript source without its comments (a # outside a string cuts the rest of the line). Pure. */
export function stripComments(text) {
  return text.split('\n').map((line) => {
    let q = '';
    for (let i = 0; i < line.length; i++) {
      const c = line[i];
      if (q) { if (c === '\\') i++; else if (c === q) q = ''; } else if (c === '"' || c === "'") q = c; else if (c === '#') return line.slice(0, i);
    }
    return line;
  }).join('\n');
}

/** Whether the script starts a match, itself or through a listed helper class. Pure. */
export function startsMatch(code, helpers = []) {
  return START.test(code) || helpers.some((h) => new RegExp(`\\b${h}\\b`).test(code));
}

/** The scripts that start a match without naming horde and without the opt-out, from { path: text }. Pure. */
export function findMisses(files, helpers = []) {
  const out = [];
  for (const [path, text] of Object.entries(files)) {
    const code = stripComments(text);
    if (!startsMatch(code, helpers)) continue;
    if (/horde/i.test(code)) continue;
    if (OPT_OUT.test(text)) continue;
    out.push(path);
  }
  return out.sort();
}

/** The ratchet: { fresh: misses not in the baseline (fail), stale: baseline entries that are clean or gone (warn) }. Pure. */
export function ratchet(misses, known) {
  const k = new Set(known);
  const m = new Set(misses);
  return { fresh: misses.filter((p) => !k.has(p)), stale: [...k].filter((p) => !m.has(p)).sort() };
}

/** The owner of each path from DIRECTORS.md's `owns:` lists (longest prefix wins) and the fallbacks of the config. Pure. */
export function ownerMap(directorsText, fallbacks = {}) {
  const rows = [];
  for (const l of directorsText.split('\n')) {
    const m = /session: `Meridian - ([^`]*)`.*?owns: ([^|]*)\|/.exec(l);
    if (!m) continue;
    for (const p of m[2].match(/[A-Za-z0-9_.-]+(?:\/[A-Za-z0-9_.-]*)*\//g) || []) rows.push([p, m[1].trim()]);
  }
  for (const [p, o] of Object.entries(fallbacks)) rows.push([p, o]);
  rows.sort((a, b) => b[0].length - a[0].length);
  return (path) => (rows.find(([p]) => path.startsWith(p)) || [null, 'nobody listed'])[1];
}

/** The scripts a CI job of Orb's state (a job key starting orb-state) runs: named outside comments, or taken through Encounter's runner (its list is `runnerList`). Pure. */
export function inOrbState(ciText, scripts, runnerList = null) {
  const jobs = {};
  let cur = null;
  let inJobs = false;
  for (const l of ciText.split('\n')) {
    if (/^jobs:\s*$/.test(l)) { inJobs = true; continue; }
    if (!inJobs) continue;
    const m = /^  ([A-Za-z0-9_-]+):\s*$/.exec(l);
    if (m) { cur = m[1]; jobs[cur] = []; } else if (cur) jobs[cur].push(l);
  }
  const texts = Object.entries(jobs).filter(([k]) => k.startsWith('orb-state')).map(([, v]) => v.join('\n'));
  const named = namedInWorkflows(texts, scripts);
  for (const p of namedByRunner(texts, runnerList, scripts)) named.add(p);
  return named;
}

function run(argv) {
  const cfg = JSON.parse(readFileSync(CFG, 'utf8'));
  const scripts = listScripts(ROOT);
  const files = Object.fromEntries(scripts.map((p) => [p, readFileSync(join(ROOT, p), 'utf8')]));
  const misses = findMisses(files, cfg.helpers);
  const { fresh, stale } = ratchet(misses, cfg.known);
  const owner = ownerMap(readFileSync(join(ROOT, 'DIRECTORS.md'), 'utf8'), cfg.ownerFallbacks);
  const ciText = readdirCi().map((f) => readFileSync(f, 'utf8')).join('\n');
  const runnerPath = join(ROOT, 'docs', 'director', 'tools', 'director-checks.json');
  const orb = inOrbState(ciText, misses, existsSync(runnerPath) ? JSON.parse(readFileSync(runnerPath, 'utf8')) : null);
  if (argv.includes('--json')) {
    console.log(JSON.stringify(misses.map((p) => ({ path: p, owner: owner(p), orbState: orb.has(p) })), null, 1));
    return 0;
  }
  if (argv.includes('--list')) {
    const by = {};
    for (const p of misses) (by[owner(p)] ||= []).push(p);
    for (const o of Object.keys(by).sort()) {
      console.log(`${o} (${by[o].length}, ${by[o].filter((p) => orb.has(p)).length} in Orb's state)`);
      for (const p of by[o]) console.log(`  ${orb.has(p) ? '*' : ' '} ${p}`);
    }
    console.log(`${misses.length} of ${scripts.length} scripts start a match without naming horde (${[...orb].length} of them run in a CI job of Orb's state); ${fresh.length} not in the baseline`);
    return 0;
  }
  if (argv.includes('--write')) {
    cfg.known = misses;
    writeFileSync(CFG, JSON.stringify(cfg, null, 2) + '\n');
    console.log(`baseline written: ${misses.length} scripts`);
    return 0;
  }
  for (const p of stale) console.log(`note  ${p} names horde now (or is gone or no longer starts a match): take it out of tools/horde-default.json (node tools/lint-horde-default.mjs --write)`);
  if (fresh.length) {
    for (const p of fresh) console.log(`FAIL  ${p}: starts a match and never names horde. In Orb's state data/fight/horde.json is on, so this match is a Pile-On unless its setup says "horde": false (or true). Put "horde" in its setup, or add the comment "# horde-default: <why it follows the data>"`);
    console.log(`horde-default lint FAILED: ${fresh.length} new script(s)`);
    return 1;
  }
  console.log(`horde-default lint ok: ${misses.length} of ${scripts.length} scripts miss, all in the baseline (${cfg.known.length}); ${stale.length} baseline entries are clean now`);
  return 0;
}

function readdirCi() {
  const out = execFileSync('git', ['ls-files', '.github/workflows'], { cwd: ROOT, encoding: 'utf8' }).split('\n').filter((p) => /\.ya?ml$/.test(p));
  return out.map((p) => join(ROOT, p)).filter((p) => existsSync(p));
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) process.exit(run(process.argv.slice(2)));
