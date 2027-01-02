// Orb's full state (Tools, 2026-12-12; the EP's brief): the data of a checkout put in the state of Orb's Pile-On build, so CI can run the Pile-On checks the way the build plays them.
// The state is every row of tools/trial-switches.json (what `desktop-local-build --trial` turns on) plus what `--lan` adds (its LAN_ROWS): both lists are read from the build tool's own
// modules, so a new trial row is covered with nobody remembering it.
//   node tools/orb-state.mjs <tree>            set the state in <tree>'s data files, then read every key back; exit 1 if one is wrong
//   node tools/orb-state.mjs <tree> --check    read only: exit 1 unless every key already holds its `to`
//   node tools/orb-state.mjs --self-test       the script's own checks, on a scratch copy (no tree needed)
// It EDITS data files. For a throwaway tree only: a CI checkout or a scratch copy. It refuses this repo's own folder unless a CI run says so (GITHUB_ACTIONS), so a stray
// `node tools/orb-state.mjs .` on Orb's PC edits nothing. Node built-ins only.
import { cpSync, existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { tmpdir } from 'node:os';
import { fileURLToPath } from 'node:url';
import { applyRows, choose, LIST_FILE, loadList } from './trial-switches.mjs';
import { LAN_ROWS, lanFeature } from './desktop-local-build.mjs';

const REPO = resolve(dirname(fileURLToPath(import.meta.url)), '..');

/** The rows of Orb's full state for the tree: its trial list (all rows), then --lan's three. { rows, problems }. */
export function stateRows(tree) {
  const listPath = join(tree, LIST_FILE);
  if (!existsSync(listPath)) return { rows: [], problems: [`${LIST_FILE} is not in ${tree}`] };
  const { rows, problems } = loadList(readFileSync(listPath, 'utf8'));
  if (problems.length) return { rows: [], problems };
  let all;
  try { all = [...choose(rows, 'all'), ...LAN_ROWS]; } catch (e) { return { rows: [], problems: [e.message] }; }
  return { rows: all, problems: [] };
}

/** Every key of every row (a row's `more` keys too) as { id, file, path, to }. */
export function keysOf(rows) {
  const out = [];
  for (const r of rows) for (const k of [r, ...(r.more || [])]) out.push({ id: r.id, file: k.file || r.file, path: k.path, to: k.to });
  return out;
}

/** Reads the tree's data back: the keys that do not hold their `to`, as lines. Pure of side effects. */
export function wrongKeys(tree, rows) {
  const wrong = [];
  for (const k of keysOf(rows)) {
    let v;
    try { v = k.path.reduce((o, key) => (o === undefined || o === null ? undefined : o[key]), JSON.parse(readFileSync(join(tree, k.file), 'utf8'))); } catch (e) { v = `unreadable (${e.message})`; }
    if (JSON.stringify(v) !== JSON.stringify(k.to)) wrong.push(`${k.id}: ${k.file} ${k.path.join('.')} is ${JSON.stringify(v)}, want ${JSON.stringify(k.to)}`);
  }
  return wrong;
}

/** The copy's own state: the ids a text file names (one a line, # comments and blank lines) and --lan's three; every other row off. { rows, off, problems }. */
export function copyRows(tree, text) {
  const all = stateRows(tree);
  const none = (problem) => ({ rows: [], off: [], problems: [problem] });
  if (all.problems.length) return { ...all, off: [] };
  const ids = text.split('\n').map((l) => l.replace(/#.*/, '').trim()).filter(Boolean);
  if (!ids.length) return none('the copy\'s list names no switch');
  let rows;
  try { rows = choose(all.rows, [...new Set([...ids, ...LAN_ROWS.map((r) => r.id)])].join(',')); } catch (e) { return none(e.message); }
  return { rows, off: all.rows.filter((r) => !rows.includes(r)), problems: [] };
}

/** Keys of rows the copy's list does not name that stand on all the same, as lines. A key a named row also sets is not one. */
export function strayKeys(tree, off, rows) {
  const at = (k) => `${k.file} ${k.path.join('.')}`;
  const held = new Set(keysOf(rows).map(at));
  return keysOf(off).filter((k) => !held.has(at(k)) && !wrongKeys(tree, [k]).length).map((k) => `${k.id}: ${at(k)} is ${JSON.stringify(k.to)}, and the copy's list does not name it`);
}

/** Sets the state in the tree (a scratch copy or a CI checkout) and reads it back. { log, wrong, keys }. Throws when a key is missing or holds neither value (applyRows). */
export function setState(tree, state = stateRows(tree)) {
  const { rows, problems, off = [] } = state;
  if (problems.length) throw new Error(problems.join('; '));
  const log = [];
  for (const row of rows) {
    if (row.id === 'lan_play') { const f = join(tree, row.file); const r = lanFeature(readFileSync(f, 'utf8')); writeFileSync(f, r.text); log.push(`${row.id}: ${row.file} ${row.path.join('.')} ${r.did}`); } else log.push(...applyRows(tree, [row]));
  }
  return { log, wrong: [...wrongKeys(tree, rows), ...strayKeys(tree, off, rows)], keys: keysOf(rows).length };
}

function usage() { console.error('usage: node tools/orb-state.mjs <tree> [--check] [--as-copy=<file>]   |   node tools/orb-state.mjs --self-test'); process.exit(2); }

function main(argv, env) {
  if (argv.includes('--self-test')) return selfTest();
  const tree = argv.find((a) => !a.startsWith('--'));
  if (!tree) usage();
  const root = resolve(tree);
  const check = argv.includes('--check');
  if (!check && root === REPO && !(env.GITHUB_ACTIONS || env.CI)) { console.error('orb-state: refusing to edit this repo\'s own data on a PC; point it at a scratch copy'); return 2; }
  const list = argv.find((a) => a.startsWith('--as-copy='));
  if (list && !existsSync(list.slice(10))) { console.error(`orb-state: the copy's list is not there: ${list.slice(10)}`); return 1; }
  const state = list ? copyRows(root, readFileSync(list.slice(10), 'utf8')) : stateRows(root);
  const { rows, problems, off = [] } = state;
  const said = () => { if (list) console.log(`orb-state: as the copy: ${rows.length - LAN_ROWS.length} on, ${off.length} of the list's rows off`); };
  if (problems.length) { console.error(`orb-state: ${problems.join('; ')}`); return 1; }
  if (check) {
    const wrong = [...wrongKeys(root, rows), ...strayKeys(root, off, rows)];
    for (const w of wrong) console.log(`WRONG ${w}`);
    console.log(`orb-state: ${keysOf(rows).length} keys of ${rows.length} rows (${rows.filter((r) => r.id.startsWith('lan_')).length} from --lan), ${wrong.length} not on`);
    said();
    return wrong.length || !keysOf(rows).length ? 1 : 0;
  }
  const r = setState(root, state);
  for (const l of r.log) console.log(l);
  for (const w of r.wrong) console.log(`WRONG ${w}`);
  console.log(`orb-state: set and read back ${r.keys} keys of ${rows.length} rows, ${r.wrong.length} wrong`);
  said();
  return r.wrong.length || !r.keys ? 1 : 0;
}

// ---- the self-test ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
function selfTest() {
  let fails = 0, n = 0;
  const say = console.log;
  const sayErr = console.error;
  const quiet = (f) => { console.log = () => {}; console.error = () => {}; try { return f(); } finally { console.log = say; console.error = sayErr; } };
  const ok = (c, w) => { n += 1; if (!c) { fails += 1; console.log(`FAIL  ${w}`); } };
  const scratch = mkdtempSync(join(tmpdir(), 'orb-state-'));
  try {
    const tree = join(scratch, 'tree');
    const { rows, problems } = stateRows(REPO);
    ok(problems.length === 0 && rows.length > 0, `the repo's lists read (${problems.join('; ')})`);
    ok(LAN_ROWS.every((l) => rows.some((r) => r.id === l.id)), 'every --lan row is in the state');
    const list = loadList(readFileSync(join(REPO, LIST_FILE), 'utf8')).rows;
    ok(list.every((l) => rows.some((r) => r.id === l.id)), 'every row of the trial list is in the state, whatever it is called');
    // a scratch tree with just the files the keys name, as main has them
    const files = new Set([LIST_FILE, ...keysOf(rows).map((k) => k.file)]);
    for (const f of files) { if (!existsSync(join(REPO, f))) continue; mkdirSync(dirname(join(tree, f)), { recursive: true }); cpSync(join(REPO, f), join(tree, f)); }
    const before = wrongKeys(tree, rows);
    ok(before.length > 0, 'a copy of the repo\'s data is not in the state yet (the check has something to find)');
    ok(quiet(() => main([tree, '--check'], {})) === 1, '--check fails on a tree that is not in the state');
    const r = quiet(() => setState(tree));
    ok(r.wrong.length === 0 && r.keys >= rows.length, `set and read back: ${r.keys} keys, ${r.wrong.length} wrong`);
    ok(quiet(() => main([tree, '--check'], {})) === 0, '--check passes once the state is set');
    ok(quiet(() => main([tree], {})) === 0, 'setting it again changes nothing and passes');
    // one key turned back off must be caught, and a named row at random
    const k = keysOf(rows).find((x) => x.path.length === 1 && typeof x.to === 'boolean' && x.file.endsWith('.json'));
    if (k) {
      const f = join(tree, k.file); const doc = JSON.parse(readFileSync(f, 'utf8')); doc[k.path[0]] = !k.to; writeFileSync(f, JSON.stringify(doc, null, 2));
      ok(wrongKeys(tree, rows).length === 1, `one key turned back (${k.id}) is found, and only it`);
      ok(quiet(() => main([tree, '--check'], {})) === 1, '--check fails with one key off');
    } else ok(false, 'no plain boolean key to turn back');
    const copy = join(scratch, 'copy');
    for (const f of files) { if (!existsSync(join(REPO, f))) continue; mkdirSync(dirname(join(copy, f)), { recursive: true }); cpSync(join(REPO, f), join(copy, f)); }
    const one = list.find((x) => !(x.needs || []).length);
    const needy = list.find((x) => (x.needs || []).length);
    const file = join(scratch, 'list.txt');
    const run = (text, ...more) => { writeFileSync(file, text); return quiet(() => main([copy, `--as-copy=${file}`, ...more], {})); };
    ok(run(`# invented\n\n${one.id}  # one row\n`) === 0 && run(one.id, '--check') === 0, `--as-copy sets ${one.id} alone and checks it`);
    ok(copyRows(copy, one.id).rows.length === 1 + LAN_ROWS.length && !strayKeys(copy, copyRows(copy, one.id).off, copyRows(copy, one.id).rows).length, 'no other row is on');
    ok(run('no_such_switch', '--check') === 1, 'an unknown id is an error');
    ok(!!needy && copyRows(copy, needy.id).problems.join().includes(`"${needy.needs[0]}"`), 'a missing need is an error that names it');
    quiet(() => setState(copy));
    ok(run(one.id, '--check') === 1, '--check with the list fails on the full state');
    ok(quiet(() => main([REPO], {})) === 2, 'this repo\'s own folder is refused outside CI');
  } finally { try { rmSync(scratch, { recursive: true, force: true }); } catch { /* left for the OS */ } }
  console.log(fails ? `orb-state self-test FAILED: ${fails} of ${n}` : `orb-state self-test ok: ${n} checks`);
  return fails ? 1 : 0;
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) process.exit(main(process.argv.slice(2), process.env));
