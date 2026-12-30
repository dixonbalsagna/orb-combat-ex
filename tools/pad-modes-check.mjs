// The same buttons in every mode (the EP, 2026-12-26, alpha brief point G): a scripted pad presses every button and chord
// in each fight mode, close and far (tools/input/pad_modes.gd), and this judges the words that came back against
// tools/pad-modes.json. It fails on
//   - a press that does something different from the mode it should be like, and the difference is not declared;
//   - a declared difference that is no longer one, or now does something else;
//   - a press that does nothing and gives no reason, unless data says it is meant to (and one declared so that now acts);
//   - a refusal with no reason code, or a press the pad hears no answer to (unless data lists it as a known fault; a
//     listed fault that is gone fails too).
// Each run carries its own control: one press is swallowed before it reaches the pad, and the judge must catch it.
// Run it on a tree in Orb's state (the pad as Orb plays it):  node tools/orb-state.mjs <copy>, then
//   node <copy>/tools/pad-modes-check.mjs [--godot <exe>] [--print] [--limit <seconds>]
//   node tools/pad-modes-check.mjs --self-test     the judge alone, on made-up results; no engine
// Exit 0: passed. 1: a problem. 2: could not run (no engine, not Orb's state, a run that read nothing).
import { spawn } from 'node:child_process';
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { userdataEnv } from './lib/userdata.mjs';
import { holdPlace } from './machine/turnstile.mjs';
import { copyRows, stateRows, strayKeys, wrongKeys } from './orb-state.mjs';

const HERE = dirname(fileURLToPath(import.meta.url));
const ROOT = resolve(HERE, '..');
export const DISTANCES = ['near', 'far'];
// the groups each engine process plays: the one-on-one ones are quick, each Pile-On one is slow
export const PROCESSES = [
  ['one_on_one:near', 'one_on_one:far', 'two_players:near', 'two_players:far'],
  ['pile_on:near', 'pile_on_p2:near'],
  ['pile_on:far', 'pile_on_p2:far'],
];

const same = (a, b) => a.length === b.length && a.every((w, i) => w === b[i]);
const words = (list) => [...list].sort();
// what two modes are compared on: the pad's "no answer" is a fault with its own list, so mending one changes no difference
const compared = (list) => words(list).filter((w) => w !== 'refused:no_answer');
const say = (list) => (list.length ? list.join(' ') : 'nothing');

/** The one declared entry for this press, mode and distance, or null. */
function entryFor(entries, press, mode, at) {
  return entries.find((e) => e.presses.includes(press) && e.modes.includes(mode) && e.at.includes(at)) || null;
}

/** What is wrong with the data itself. Pure. => [text] */
export function dataProblems(spec) {
  const out = [];
  const presses = new Set(spec.rows.map((r) => r.press));
  if (presses.size !== spec.rows.length) out.push('two rows have the same press name');
  for (const [name, m] of Object.entries(spec.modes)) if (m.like && !spec.modes[m.like]) out.push(`mode ${name}: like names no mode (${m.like})`);
  for (const [list, entries] of [['differs', spec.differs], ['silent', spec.silent], ['faults', spec.faults]]) {
    const seen = new Set();
    for (const [i, e] of entries.entries()) {
      const who = `${list}[${i}]`;
      if (!e.why) out.push(`${who}: no "why"`);
      if (list === 'differs' && !Array.isArray(e.does)) out.push(`${who}: no "does" list`);
      for (const p of e.presses) if (!presses.has(p)) out.push(`${who}: no press called "${p}"`);
      for (const m of e.modes) {
        if (!spec.modes[m]) out.push(`${who}: no mode called "${m}"`);
        else if (list === 'differs' && !spec.modes[m].like) out.push(`${who}: ${m} is compared with no other mode`);
      }
      for (const a of e.at) if (!DISTANCES.includes(a)) out.push(`${who}: no distance called "${a}"`);
      for (const p of e.presses) for (const m of e.modes) for (const a of e.at) {
        const k = `${p}|${m}|${a}`;
        if (seen.has(k)) out.push(`${who}: ${p}, ${m}, ${a} is declared twice`);
        seen.add(k);
      }
    }
  }
  return out;
}

/** Judges every group's words against the declarations. Pure. results: {"mode:at": {press: [words]}} => [text] */
export function judge(spec, results) {
  const out = dataProblems(spec);
  for (const [mode, m] of Object.entries(spec.modes)) {
    for (const at of DISTANCES) {
      const got = results[`${mode}:${at}`];
      if (!got) { out.push(`${mode}, ${at}: not pressed (no result)`); continue; }
      for (const { press } of spec.rows) {
        const where = `${press}, ${mode}, ${at}`;
        if (!Array.isArray(got[press])) { out.push(`${where}: not pressed`); continue; }
        const did = words(got[press]);
        for (const w of did) if (/^refused:(<null>|null)?$/.test(w)) out.push(`${where}: refused with no reason`);
        const quiet = entryFor(spec.silent, press, mode, at);
        const fault = entryFor(spec.faults, press, mode, at);
        const unanswered = did.includes('refused:no_answer');   // the pad was told "no answer": nothing said why
        if (unanswered && !fault) out.push(`${where}: refused with no reason (the pad heard no answer)`);
        if (!unanswered && fault) out.push(`${where}: listed as a known fault, but it is gone: take it off the list`);
        if (!did.length && !quiet) out.push(`${where}: does nothing and gives no reason`);
        if (did.length && quiet) out.push(`${where}: declared to do nothing, but does: ${say(did)}`);
        if (!m.like) continue;
        const other = results[`${m.like}:${at}`];
        if (!other || !Array.isArray(other[press])) continue;
        const base = compared(other[press]);
        const does = compared(got[press]);
        const declared = entryFor(spec.differs, press, mode, at);
        if (!declared) {
          if (!same(does, base)) out.push(`${where}: does ${say(does)}; in ${m.like} it does ${say(base)} (not declared)`);
        } else if (same(does, base)) out.push(`${where}: declared as different from ${m.like}, but both do ${say(does)}`);
        else if (!same(does, compared(declared.does))) out.push(`${where}: declared to do ${say(compared(declared.does))}, does ${say(does)}`);
      }
    }
  }
  return out;
}

/** The run's own control: with one press swallowed, the judge must find something new about that press. Pure. => null or text */
export function controlProblem(spec, results) {
  const { group, press } = spec.control;
  const swallowed = results[group] && results[group]._control;
  if (!swallowed) return `the control was not run (${press}, ${group})`;
  const broken = { ...results, [group]: { ...results[group], [press]: swallowed } };
  const before = new Set(judge(spec, results));
  const [mode, at] = group.split(':');
  const caught = judge(spec, broken).filter((p) => !before.has(p) && p.startsWith(`${press}, ${mode}, ${at}:`));
  return caught.length ? null : `the control failed: ${press} swallowed in ${group} and the check did not notice`;
}

function table(spec, results) {
  const lines = [];
  for (const { press } of spec.rows) {
    for (const at of DISTANCES) {
      const by = Object.keys(spec.modes).map((m) => `${m}: ${say(words((results[`${m}:${at}`] || {})[press] || []))}`);
      lines.push(`${press} (${at}) | ${by.join(' | ')}`);
    }
  }
  return lines.join('\n');
}

function runProcess(godot, groups, outFile, dataDir, limitS) {
  return new Promise((done) => {
    mkdirSync(dataDir, { recursive: true });
    const args = ['--headless', '--path', ROOT, '--script', 'res://tools/input/pad_modes.gd', '--', `--groups=${groups.join(',')}`, `--out=${outFile}`];
    const child = spawn(godot, args, { env: userdataEnv(dataDir, process.env), stdio: ['ignore', 'pipe', 'pipe'], windowsHide: true });
    const at = Date.now();
    let log = '';
    child.stdout.on('data', (d) => { log += d; });
    child.stderr.on('data', (d) => { log += d; });
    let timedOut = false;
    const timer = setTimeout(() => { timedOut = true; try { child.kill(); } catch { /* gone */ } }, limitS * 1000);
    child.on('error', (e) => { clearTimeout(timer); done({ doc: null, log: String(e), timedOut }); });
    child.on('close', (code) => {
      clearTimeout(timer);
      let doc = null;
      try { doc = JSON.parse(readFileSync(outFile, 'utf8')); } catch { /* no result */ }
      done({ doc, log, timedOut, code, seconds: Math.round((Date.now() - at) / 1000) });
    });
  });
}

function findEngine(argv) {
  const i = argv.indexOf('--godot');
  if (i >= 0 && argv[i + 1]) return argv[i + 1];
  for (const e of [process.env.ORB_GODOT_EXE, process.env.GODOT]) if (e && !e.toLowerCase().endsWith('godot-run.sh')) return e;
  const usual = process.env.LOCALAPPDATA && join(process.env.LOCALAPPDATA, 'Programs', 'Godot', '4.7.2', 'Godot_v4.7.2-stable_win64_console.exe');
  return usual && existsSync(usual) ? usual : null;
}

function selfTest() {
  let checks = 0;
  const ok = (v, what) => { checks++; if (!v) { console.error(`pad-modes self-test: ${what}`); process.exit(1); } };
  const spec = {
    modes: { a: {}, b: { like: 'a' } },
    rows: [{ press: 'X' }, { press: 'Y' }],
    differs: [],
    silent: [],
    faults: [],
    control: { group: 'b:near', press: 'X', swallow: 'west' },
  };
  const fine = () => Object.fromEntries(['a:near', 'a:far', 'b:near', 'b:far'].map((g) => [g, { X: ['quick'], Y: ['medium'] }]));
  const found = (s, r, re) => judge(s, r).some((p) => re.test(p));
  ok(judge(spec, fine()).length === 0, 'two modes that agree pass');
  let r = fine(); r['b:near'].X = ['big'];
  ok(found(spec, r, /^X, b, near: does big; in a it does quick/), 'an undeclared difference fails');
  const d = { ...spec, differs: [{ presses: ['X'], modes: ['b'], at: ['near'], does: ['big'], why: 'w' }] };
  ok(judge(d, r).length === 0, 'the same difference declared passes');
  ok(found(d, fine(), /declared as different/), 'a declared difference that is gone fails');
  r = fine(); r['b:near'].X = ['charge'];
  ok(found(d, r, /declared to do big, does charge/), 'a declared difference that changed fails');
  r = fine(); r['a:near'].Y = []; r['b:near'].Y = [];
  ok(found(spec, r, /^Y, a, near: does nothing/) && found(spec, r, /^Y, b, near: does nothing/), 'a silent press fails in each mode, the same in both or not');
  const q = { ...spec, silent: [{ presses: ['Y'], modes: ['a', 'b'], at: ['near'], why: 'w' }] };
  ok(judge(q, r).length === 0, 'a declared silent press passes');
  ok(found(q, fine(), /declared to do nothing, but does/), 'a declared silent press that acts fails');
  r = fine(); r['a:near'].X = ['refused:']; r['b:near'].X = ['refused:'];
  ok(found(spec, r, /refused with no reason/), 'a refusal with an empty code fails');
  r = fine(); r['a:near'].X = ['refused:no_answer']; r['b:near'].X = ['refused:no_answer'];
  ok(found(spec, r, /refused with no reason/), 'a press the pad heard no answer to fails');
  const f = { ...spec, faults: [{ presses: ['X'], modes: ['a', 'b'], at: ['near'], why: 'w' }] };
  ok(judge(f, r).length === 0, 'a known fault passes');
  ok(found(f, fine(), /known fault, but it is gone/), 'a known fault that is mended must leave the list');
  const g = { ...f, differs: [{ presses: ['X'], modes: ['b'], at: ['near'], does: ['big'], why: 'w' }] };
  r = fine(); r['a:near'].X = ['quick']; r['b:near'].X = ['big', 'refused:no_answer'];
  ok(judge({ ...g, faults: [{ presses: ['X'], modes: ['b'], at: ['near'], why: 'w' }] }, r).length === 0, 'a known fault beside a declared difference passes');
  r['b:near'].X = ['big'];
  ok(judge({ ...g, faults: [] }, r).length === 0, 'mending it needs only the fault line gone');
  r = fine(); delete r['b:far'];
  ok(found(spec, r, /^b, far: not pressed/), 'a mode that was not pressed fails');
  ok(dataProblems({ ...spec, differs: [{ presses: ['Z'], modes: ['a'], at: ['mid'], does: [] }] }).length >= 4, 'bad declarations are named: no why, no press, no mode to compare, no distance');
  r = fine(); r['b:near']._control = [];
  ok(controlProblem(spec, r) === null, 'the control is caught');
  r['b:near']._control = ['quick'];
  ok(/did not notice/.test(controlProblem(spec, r)), 'a control that changes nothing is a failure');
  ok(/not run/.test(controlProblem(spec, fine())), 'a run with no control is a failure');
  console.log(`pad-modes self-test ok: ${checks} checks`);
}

async function main(argv) {
  if (argv.includes('--self-test')) { selfTest(); return 0; }
  const spec = JSON.parse(readFileSync(join(HERE, 'pad-modes.json'), 'utf8'));
  const godot = findEngine(argv);
  if (!godot) { console.error('pad-modes: no engine (--godot <exe> or the GODOT variable)'); return 2; }
  const list = argv.find((a) => a.startsWith('--as-copy='));   // the next copy's own rows (orb-state.mjs --as-copy)
  if (list && !existsSync(list.slice(10))) { console.error(`pad-modes: the copy's list is not there: ${list.slice(10)}`); return 2; }
  const state = list ? copyRows(ROOT, readFileSync(list.slice(10), 'utf8')) : stateRows(ROOT);
  const off = state.problems.length ? state.problems : [...wrongKeys(ROOT, state.rows), ...strayKeys(ROOT, state.off || [], state.rows)];
  if (list && !off.length) console.log(`pad-modes: as the copy: ${state.rows.filter((r) => !r.id.startsWith('lan_')).length} rows on, ${state.off.length} of the list's rows left out`);
  if (off.length) {
    console.error(`pad-modes: this tree is not in Orb's state (${off.length} keys off, first: ${off[0]}). Make a copy, run "node tools/orb-state.mjs <copy>", import it, and run the copy's own tools/pad-modes-check.mjs.`);
    return 2;
  }
  const i = argv.indexOf('--limit');
  const limitS = i >= 0 ? Number(argv[i + 1]) : 600;
  const scratch = mkdtempSync(join(tmpdir(), 'pad-modes-'));
  try {
    holdPlace();   // the turnstile (tools/machine/turnstile.mjs)
    const started = Date.now();   // the run's own time, not the wait for a place
    const runs = await Promise.all(PROCESSES.map((groups, n) => runProcess(godot, groups, join(scratch, `${n}.json`), join(scratch, `data${n}`), limitS)));
    const results = {};
    for (const [n, r] of runs.entries()) {
      if (r.doc && r.code === 0 && !r.timedOut && !/SCRIPT ERROR/.test(r.log)) { Object.assign(results, r.doc); continue; }
      console.error(`pad-modes: the run of ${PROCESSES[n].join(', ')} did not finish cleanly (exit ${r.code}${r.timedOut ? ', stopped at the time limit' : ''}).`);
      console.error(r.log.split('\n').filter((l) => /ERROR|pad_modes/.test(l)).slice(0, 12).join('\n'));
      return 2;
    }
    if (argv.includes('--print')) {
      console.log(table(spec, results));
      for (const r of runs) console.log(`${r.seconds} s for one engine:\n${r.log.split('\n').filter((l) => l.startsWith('pad_modes:')).join('\n')}`);   // each group's warm-up and press times
    }
    const problems = judge(spec, results);
    const control = controlProblem(spec, results);
    if (control) problems.push(control);
    for (const e of spec.faults) console.log(`KNOWN FAULT ${e.presses.join(', ')} (${e.modes.join(', ')}): ${e.why}`);
    for (const p of problems) console.error(`FAIL ${p}`);
    const n = spec.rows.length * Object.keys(spec.modes).length * DISTANCES.length;
    console.log(`pad-modes: ${n} presses (${spec.rows.length} buttons and chords, ${Object.keys(spec.modes).length} modes, close and far), ${problems.length} problems, ${Math.round((Date.now() - started) / 1000)} s${control ? '' : '; the control was caught'}`);
    return problems.length ? 1 : 0;
  } finally {
    rmSync(scratch, { recursive: true, force: true });
  }
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) process.exit(await main(process.argv.slice(2)));
