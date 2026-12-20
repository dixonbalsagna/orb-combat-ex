#!/usr/bin/env node
// Scratch clean-up (Tools, 2026-12-15; the EP's brief; Orb's standing rule of 2026-12-14: no space taken that does not serve development).
// docs/tools/scratch-clean.md has the plain-words page. Sessions keep whole-repo scratch trees and run-data folders in their scratchpad and never deleted them; this deletes them, safely.
//
//   node tools/machine/scratch-clean.mjs --mine [--scratch <your scratchpad>] [--hours 12] [--keep name[,name...]]... [--dry-run]
//       The calling session's own scratch: every child of its scratchpad, and the run-data folders its game runs made (%TEMP%/orb-run-data/<session>/fresh-*), that nothing has touched
//       for --hours (default 12, least 1). Never the --keep names, never a name with a `<name>.keep` file beside it, never a folder a running process names in its command line
//       or has written to inside the hours. --keep may be given any number of times, each with one name or a comma list: every name counts. A name, not a path. An argument it does not know, or a
//       flag with no value, stops it before anything is deleted (a misspelt --keep must not turn into a delete).
//   node tools/machine/scratch-clean.mjs --all --days 3 [--dry-run]       (the EP only)
//       Every session's scratch and run-data folders (the whole <session> folder of orb-run-data) untouched for the days. --days has no default.
//   node tools/machine/scratch-clean.mjs --self-test                      a fake root, no Godot, no browser
//
// --dry-run prints what would go and how much, and deletes nothing. The scratchpad is found from --scratch, else ORB_SCRATCH, else CLAUDE_CODE_SESSION_ID (the same id godot-run.sh uses).
//
// What it will delete, and nothing else: exactly <tmp>/claude/<project>/<session>/scratchpad/<child> (a session id, then `scratchpad`, then ONE name), exactly
// <tmp>/orb-run-data/<session>/fresh-<name> (--all: the <session> folder), checked after the real path of its parent is resolved (a link in the way refuses it). A child that is itself a link, or holds
// one anywhere inside, is left alone and reported (remove it by hand): a junction followed by a recursive delete is how a tool takes a real folder with it. Deletion is node's fs.rmSync only, never a shell.
import { spawnSync } from 'node:child_process';
import { existsSync, linkSync, lstatSync, mkdirSync, mkdtempSync, readdirSync, realpathSync, rmSync, symlinkSync, utimesSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, isAbsolute, join, relative, resolve, sep } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const WIN = process.platform === 'win32';
const HOUR = 3600 * 1000;

/** The two roots: <tmp>/claude (the sessions' scratchpads) and <tmp>/orb-run-data (godot-run.sh's run data). */
export function layout(tmp = tmpdir()) {
  return { tmp, claude: join(tmp, 'claude'), run: join(tmp, 'orb-run-data') };
}

const fold = (s) => (WIN ? s.toLowerCase() : s);   // Windows names have no case: --keep G1 keeps g1
const same = (a, b) => fold(a) === fold(b);

function segs(root, p) {
  if (typeof p !== 'string' || !isAbsolute(p) || resolve(p) !== p) return null;   // absolute and already normal: no `..`, no doubled separators
  const rel = relative(root, p);
  if (rel === '' || rel.startsWith('..') || isAbsolute(rel)) return null;
  const s = rel.split(sep);
  return s.some((x) => x === '' || x === '.' || x === '..') ? null : s;
}

/** The parent's real path is where the path says it is (no junction in the way), so a name inside it is a name in the scratchpad. */
function parentIsReal(root, s, p) {
  try {
    const want = join(realpathSync.native(root), ...s.slice(0, -1));
    return same(realpathSync.native(dirname(p)), want);
  } catch { return false; }
}

/** Exactly <claude>/<project>/<session>/scratchpad/<child>. */
export function scratchChildOk(p, L) {
  const s = segs(L.claude, p);
  return !!s && s.length === 4 && UUID.test(s[1]) && s[2] === 'scratchpad' && parentIsReal(L.claude, s, p);
}

/** Exactly <run>/<session>/fresh-<name>, or with whole: <run>/<session> (the session id, or `shell`). */
export function runDataOk(p, L, whole = false) {
  const s = segs(L.run, p);
  if (!s || !(UUID.test(s[0]) || s[0] === 'shell')) return false;
  if (whole) return s.length === 1 && parentIsReal(L.run, s, p);
  return s.length === 2 && s[1].startsWith('fresh-') && s[1].length > 6 && parentIsReal(L.run, s, p);
}

/** The path as a process command line can spell it: lower case, forward slashes, `c:/` as `/c/` (Git Bash). */
export function norm(s) {
  return String(s).toLowerCase().replace(/\\/g, '/').replace(/\b([a-z]):\//g, '/$1/');
}

/** Command lines of every running process (not this one), or [] when they cannot be read. */
export function processLines() {
  try {
    if (WIN) {
      const r = spawnSync('powershell', ['-NoProfile', '-Command', "Get-CimInstance Win32_Process | Where-Object { $_.ProcessId -ne $PID -and $_.CommandLine } | ForEach-Object { $_.ProcessId.ToString() + ' ' + $_.CommandLine }"], { encoding: 'utf8', timeout: 60000, maxBuffer: 1 << 26 });
      return (r.stdout || '').split(/\r?\n/).filter(Boolean).filter((l) => !l.startsWith(process.pid + ' '));
    }
    const r = spawnSync('ps', ['-eo', 'pid,args'], { encoding: 'utf8', timeout: 60000, maxBuffer: 1 << 26 });
    return (r.stdout || '').split('\n').filter(Boolean).filter((l) => !l.trim().startsWith(process.pid + ' '));
  } catch { return []; }
}

/** What a tree holds: bytes (of files with one link only), files, how many of them have other hard links, whether anything in it is newer than the cutoff, and whether it holds a link. Never follows a link. */
export function walk(p, cutoff, { stopOnRecent = false } = {}) {
  const out = { bytes: 0, files: 0, linked: 0, recent: false, link: false, newest: 0 };
  const stack = [p];
  while (stack.length) {
    const cur = stack.pop();
    let st;
    try { st = lstatSync(cur); } catch { continue; }
    if (st.isSymbolicLink()) { out.link = true; continue; }
    if (st.mtimeMs > out.newest) out.newest = st.mtimeMs;
    if (st.mtimeMs >= cutoff) { out.recent = true; if (stopOnRecent) return out; }
    if (st.isDirectory()) {
      let names = [];
      try { names = readdirSync(cur); } catch { continue; }
      for (const n of names) stack.push(join(cur, n));
    } else {   // a file with other hard links (the export templates godot-run.sh links into every run folder) frees nothing until its last link goes: counted apart, never in the bytes
      out.files++;
      if (st.nlink > 1) out.linked++; else out.bytes += st.size;
    }
  }
  return out;
}

const fmtBytes = (n) => (n >= 1 << 30 ? (n / (1 << 30)).toFixed(2) + ' GB' : n >= 1 << 20 ? (n / (1 << 20)).toFixed(1) + ' MB' : n >= 1024 ? Math.round(n / 1024) + ' KB' : n + ' B');
const fmtAge = (ms) => (ms >= 48 * HOUR ? (ms / (24 * HOUR)).toFixed(1) + ' days' : (ms / HOUR).toFixed(1) + ' h');

/** Children of every scratchpad under the claude root (all: each project's each session; else only the one given), as {path, session, keepNames}. */
function scratchItems(L, only) {
  const out = [];
  const pads = [];
  if (only) pads.push(only);
  else if (existsSync(L.claude)) {
    for (const proj of readdirSync(L.claude)) {
      const pj = join(L.claude, proj);
      let ok = false;
      try { ok = lstatSync(pj).isDirectory(); } catch { /* gone */ }
      if (!ok) continue;
      for (const ses of readdirSync(pj)) if (UUID.test(ses)) pads.push(join(pj, ses, 'scratchpad'));
    }
  }
  for (const pad of pads) {
    let names = [];
    try { names = readdirSync(pad); } catch { continue; }
    const keeps = new Set(names.map(fold).filter((n) => n.endsWith('.keep')));
    for (const n of names) out.push({ path: join(pad, n), name: n, kind: 'scratch', dotKeep: keeps.has(fold(n) + '.keep') || fold(n).endsWith('.keep') });
  }
  return out;
}

function runItems(L, session, whole) {
  const out = [];
  if (!existsSync(L.run)) return out;
  for (const ses of readdirSync(L.run)) {
    if (session && ses !== session) continue;
    if (!(UUID.test(ses) || ses === 'shell')) continue;
    const dir = join(L.run, ses);
    if (whole) { out.push({ path: dir, name: ses, kind: 'run-data (whole session)', whole: true }); continue; }
    let names = [];
    try { names = readdirSync(dir); } catch { continue; }
    for (const n of names) if (n.startsWith('fresh-')) out.push({ path: join(dir, n), name: n, kind: 'run-data (fresh)' });
  }
  return out;
}

/**
 * Plans (and, unless dry, does) a clean-up. opts: {mode: 'mine'|'all', scratch, hours, days, keep: [names], dry, tmp, now, procs, log}. Returns {code, freed, deleted, kept, errors, lines}.
 * `procs` (command lines) is injectable for the self-test; by default the running processes are read once.
 */
export function clean(opts) {
  const L = layout(opts.tmp);
  const lines = [];
  const log = (s) => { lines.push(s); (opts.log ?? console.log)(s); };
  const now = opts.now ?? Date.now();
  const mine = opts.mode === 'mine';
  const ageMs = mine ? opts.hours * HOUR : opts.days * 24 * HOUR;
  const cutoff = now - ageMs;
  const keep = new Set((opts.keep ?? []).map(fold));
  let items;
  let session = '';
  if (mine) {
    const pad = resolve(opts.scratch);
    const s = segs(L.claude, pad);
    if (!s || s.length !== 3 || !UUID.test(s[1]) || s[2] !== 'scratchpad') { log(`scratch-clean: ${pad} is not <tmp>/claude/<project>/<session>/scratchpad; nothing done`); return { code: 2, lines }; }
    session = s[1];
    items = [...scratchItems(L, pad), ...runItems(L, session, false)];
    const have = new Set(items.filter((it) => it.kind === 'scratch').map((it) => fold(it.name)));
    for (const k of opts.keep ?? []) if (!have.has(fold(k))) log(`note   --keep ${k}: nothing in the scratchpad has that name`);
  } else {
    items = [...scratchItems(L, null), ...runItems(L, null, true)];
  }
  const procs = (opts.procs ?? processLines()).map(norm);
  const res = { code: 0, freed: 0, deleted: 0, linked: 0, kept: 0, errors: 0, lines };
  const reasons = {};
  const keepWhy = (why) => { res.kept++; reasons[why] = (reasons[why] || 0) + 1; };
  for (const it of items) {
    const ok = it.kind === 'scratch' ? scratchChildOk(it.path, L) : runDataOk(it.path, L, !!it.whole);
    if (!ok) { keepWhy('not a path this tool deletes'); continue; }
    if (it.kind === 'scratch' && (keep.has(fold(it.name)) || it.dotKeep)) { keepWhy('kept by name or a .keep file'); continue; }
    let st;
    try { st = lstatSync(it.path); } catch { continue; }
    if (st.isSymbolicLink()) { log(`left   ${it.path}: it is a link; remove it by hand`); keepWhy('a link'); continue; }
    const w = walk(it.path, cutoff, { stopOnRecent: true });
    if (w.recent) { keepWhy(`touched in the last ${mine ? opts.hours + ' h' : opts.days + ' days'}`); continue; }
    const needle = norm(it.path);
    if (procs.some((l) => l.includes(needle))) { log(`left   ${it.path}: a running process names it`); keepWhy('a running process names it'); continue; }
    const full = w;   // not recent, so the walk above ran to the end: its sizes and its link answer are the whole tree's
    if (full.link) { log(`left   ${it.path}: it holds a link (a junction or a symlink); remove it by hand`); keepWhy('holds a link'); continue; }
    const line = `${opts.dry ? 'would delete' : 'delete'} ${it.path}  ${fmtBytes(full.bytes)}, ${full.files} files${full.linked ? ` (${full.linked} with other hard links: not counted)` : ''}, untouched ${fmtAge(now - full.newest)}`;
    if (opts.dry) { log(line); res.freed += full.bytes; res.linked += full.linked; res.deleted++; continue; }
    try {
      rmSync(it.path, { recursive: true, force: true, maxRetries: 3, retryDelay: 200 });
      log(line);
      res.freed += full.bytes;
      res.linked += full.linked;
      res.deleted++;
    } catch (e) { log(`ERROR  ${it.path}: ${e.code || e.message}`); res.errors++; res.code = 1; }
  }
  const why = Object.entries(reasons).map(([k, v]) => `${v} ${k}`).join('; ');
  log(`scratch-clean: ${opts.dry ? 'would free' : 'freed'} ${fmtBytes(res.freed)} in ${res.deleted} item(s)${res.linked ? `, plus ${res.linked} hard-linked file(s) ${opts.dry ? 'to remove' : 'removed'} (their space is freed only as the last link goes: not counted)` : ''}; kept ${res.kept}${why ? ' (' + why + ')' : ''}; ${res.errors} error(s)`);
  return res;
}

function usage() {
  console.error('usage: node tools/machine/scratch-clean.mjs --mine [--scratch <scratchpad>] [--hours 12] [--keep a,b] [--keep c] [--dry-run]\n       node tools/machine/scratch-clean.mjs --all --days 3 [--dry-run]\n       node tools/machine/scratch-clean.mjs --self-test');
  return 2;
}

/** The scratchpad of the calling session: --scratch, else ORB_SCRATCH, else the one named for CLAUDE_CODE_SESSION_ID under <tmp>/claude. */
function findScratch(arg, env, L) {
  if (arg) return arg;
  if (env.ORB_SCRATCH) return env.ORB_SCRATCH;
  const sid = env.CLAUDE_CODE_SESSION_ID;
  if (sid && UUID.test(sid) && existsSync(L.claude)) {
    for (const proj of readdirSync(L.claude)) {
      const p = join(L.claude, proj, sid, 'scratchpad');
      if (existsSync(p)) return p;
    }
  }
  return '';
}

/** The command line, strictly: {flags, values, keep, problem}. Every --keep counts; an unknown argument or a flag with no value is a problem. Pure. */
export function parseArgs(argv) {
  const flags = new Set();
  const values = {};
  const keep = [];
  const out = (problem = '') => ({ flags, values, keep, problem });
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (a === '--mine' || a === '--all' || a === '--dry-run') { flags.add(a); continue; }
    const eq = a.indexOf('=');
    const name = eq < 0 ? a : a.slice(0, eq);
    if (!['--scratch', '--hours', '--days', '--keep', '--tmp'].includes(name)) return out(`unknown argument ${a}`);
    const v = eq < 0 ? argv[++i] : a.slice(eq + 1);
    if (v === undefined || v === '' || v.startsWith('--')) return out(`${name} needs a value`);
    if (name !== '--keep') {
      if (name in values) return out(`${name} is given twice`);
      values[name] = v;
      continue;
    }
    const names = v.split(',').map((s) => s.trim().replace(/[\\/]+$/, '')).filter(Boolean);
    if (!names.length) return out('--keep needs a name');
    const path = names.find((s) => /[\\/]/.test(s));
    if (path) return out(`--keep takes a name in the scratchpad, not a path: ${path}`);
    keep.push(...names);
  }
  return out();
}

export function main(argv, env = process.env) {
  if (argv.includes('--self-test')) return selfTest();
  const args = parseArgs(argv);
  if (args.problem) { console.error(`scratch-clean: ${args.problem}; nothing done`); return usage(); }
  const val = (k) => args.values[k];
  const dry = args.flags.has('--dry-run');
  const tmp = val('--tmp') ?? undefined;   // a test's own root; the shape rules above hold under it just the same
  const L = layout(tmp);
  const mine = args.flags.has('--mine');
  const all = args.flags.has('--all');
  if (mine === all) return usage();
  if (mine) {
    const hours = val('--hours') === undefined ? 12 : Number(val('--hours'));
    if (!(hours >= 1)) { console.error('scratch-clean: --hours is at least 1'); return 2; }
    const scratch = findScratch(val('--scratch'), env, L);
    if (!scratch) { console.error('scratch-clean: say which scratchpad is yours: --scratch <path>, or ORB_SCRATCH'); return 2; }
    return clean({ mode: 'mine', scratch, hours, keep: args.keep, dry, tmp }).code;
  }
  const days = Number(val('--days'));
  if (!(days >= 0.5)) { console.error('scratch-clean: --all needs --days (at least 0.5), with no default'); return 2; }
  return clean({ mode: 'all', days, dry, tmp }).code;
}

// --- the self-test: a fake root, no Godot, no browser ------------------------------------------------------------------------------------------------------------------------------------------

function selfTest() {
  let failed = 0;
  let n = 0;
  const ok = (name, cond, detail = '') => { n++; if (!cond) failed++; console.log(`${cond ? 'ok  ' : 'FAIL'} ${name}${detail && !cond ? '  [' + detail + ']' : ''}`); };
  const base = mkdtempSync(join(tmpdir(), 'scratch-clean-selftest-'));
  const A = 'aaaaaaaa-1111-4111-8111-aaaaaaaaaaaa';   // the calling session
  const B = 'bbbbbbbb-2222-4222-8222-bbbbbbbbbbbb';   // another session
  const NOW = Date.now();
  const OLD = (NOW - 5 * 24 * HOUR) / 1000;
  const NEW = (NOW - 1 * HOUR) / 1000;
  const L = layout(base);
  const put = (p, text, age = OLD) => { mkdirSync(dirname(p), { recursive: true }); writeFileSync(p, text); utimesSync(p, age, age); };
  const settle = (p, age) => { // every file and folder under p at the age (a folder last, since a file inside changes its time)
    const st = lstatSync(p);
    if (st.isDirectory()) { for (const c of readdirSync(p)) settle(join(p, c), age); }
    utimesSync(p, age, age);
  };
  const padA = join(L.claude, 'projx', A, 'scratchpad');
  const padB = join(L.claude, 'projx', B, 'scratchpad');
  put(join(padA, 'old-tree', 'a', 'f.txt'), 'x'.repeat(5000));
  put(join(padA, 'old-tree', 'b.txt'), 'y');
  put(join(padA, 'new-tree', 'f.txt'), 'new', NEW);
  put(join(padA, 'old-file.log'), 'log');
  put(join(padA, 'kept-by-name', 'f.txt'), 'k');
  put(join(padA, 'kept-by-file', 'f.txt'), 'k');
  put(join(padA, 'kept-by-file.keep'), '');
  put(join(padA, 'in-use', 'f.txt'), 'u');
  put(join(padA, 'part-new', 'old.txt'), 'o');
  put(join(padA, 'part-new', 'deep', 'fresh.txt'), 'n', NEW);   // one new file deep inside an old tree
  put(join(L.run, A, 'fresh-20261201-aaa', 'tmpl.zip'), 'z'.repeat(100000));   // a template linked into a run folder
  put(join(base, 'templates', 'tmpl.zip'), 'z'.repeat(100000));
  rmSync(join(L.run, A, 'fresh-20261201-aaa', 'tmpl.zip'));
  linkSync(join(base, 'templates', 'tmpl.zip'), join(L.run, A, 'fresh-20261201-aaa', 'tmpl.zip'));
  put(join(padB, 'b-old', 'f.txt'), 'b');
  put(join(L.run, A, 'fresh-20261201-aaa', 'd.bin'), 'r');
  put(join(L.run, A, 'fresh-20261215-bbb', 'd.bin'), 'r', NEW);
  put(join(L.run, A, 'default-data', 'planet.bin'), 'p');   // the kept data folder of the session: not a `fresh-` one
  put(join(L.run, B, 'fresh-20261201-ccc', 'd.bin'), 'r');
  put(join(L.run, 'notes.txt'), 'n');
  for (const p of [join(padA, 'old-tree'), join(padA, 'kept-by-name'), join(padA, 'kept-by-file'), join(padA, 'in-use'), join(padB, 'b-old'), join(L.run, A, 'fresh-20261201-aaa'), join(L.run, A, 'default-data'), join(L.run, B, 'fresh-20261201-ccc')]) settle(p, OLD);
  settle(join(L.run, B), OLD);
  settle(join(padA, 'part-new', 'old.txt'), OLD);
  utimesSync(join(padA, 'part-new', 'deep'), NEW, NEW);
  utimesSync(join(padA, 'part-new'), OLD, OLD);
  const quiet = () => {};
  const base_opts = { mode: 'mine', scratch: padA, hours: 12, keep: ['kept-by-name'], tmp: base, now: NOW, procs: [`4242 C:\\tools\\godot.exe --path ${join(padA, 'in-use')} --headless`], log: quiet };

  // the shape rules
  ok('guard: a child of a scratchpad is allowed', scratchChildOk(join(padA, 'old-tree'), L));
  ok('guard: the scratchpad itself is refused', !scratchChildOk(padA, L));
  ok('guard: a grandchild is refused', !scratchChildOk(join(padA, 'old-tree', 'a'), L));
  ok('guard: a session folder is refused', !scratchChildOk(join(L.claude, 'projx', A), L));
  ok('guard: a path with .. is refused', !scratchChildOk(padA + sep + 'old-tree' + sep + '..' + sep + 'old-tree', L) && !scratchChildOk(join(padA, '..', 'x'), L));
  ok('guard: a session name that is not an id is refused', !scratchChildOk(join(L.claude, 'projx', 'notanid', 'scratchpad', 'x'), L));
  ok('guard: a folder outside the claude root is refused', !scratchChildOk(join(base, 'other', 'projx', A, 'scratchpad', 'x'), L) && !scratchChildOk(resolve(sep), L) && !scratchChildOk('relative/path', L));
  ok('guard: run data: only fresh-* of a session (or the whole session with all)', runDataOk(join(L.run, A, 'fresh-1'), L) && !runDataOk(join(L.run, A, 'default-data'), L) && !runDataOk(join(L.run, A), L) && runDataOk(join(L.run, A), L, true) && !runDataOk(join(L.run, A, 'fresh-1', 'x'), L) && !runDataOk(join(L.run, 'notes.txt'), L, true));
  ok('norm: the Windows and the Git Bash spellings meet', norm('C:\\Work\\X\\s').includes('/c/work/x/s') && norm('/c/Work/X/s') === norm('C:/work/x/s'));

  // a dry run deletes nothing and says what it would
  const lines = [];
  const dry = clean({ ...base_opts, dry: true, log: (s) => lines.push(s) });
  ok('dry run: nothing is deleted', existsSync(join(padA, 'old-tree')) && existsSync(join(L.run, A, 'fresh-20261201-aaa')) && dry.code === 0);
  ok('dry run: it names the old tree, the old file and the old fresh run data, with sizes', lines.some((l) => l.includes('old-tree') && l.includes('would delete')) && lines.some((l) => l.includes('old-file.log')) && lines.some((l) => l.includes('fresh-20261201-aaa')) && dry.deleted === 3 && dry.freed >= 5000, `${dry.deleted} items, ${dry.freed} bytes`);
  ok('dry run: a file with another hard link is counted apart: its 100,000 bytes are not in the total', dry.freed < 20000 && dry.linked === 1 && lines.some((l) => l.includes('1 with other hard links')) && lines.some((l) => /plus 1 hard-linked file\(s\) to remove/.test(l)), `${dry.freed} bytes, ${dry.linked} linked`);

  // the real run
  const run = clean(base_opts);
  ok('mine: the old tree, the old file and the old fresh folder are gone', !existsSync(join(padA, 'old-tree')) && !existsSync(join(padA, 'old-file.log')) && !existsSync(join(L.run, A, 'fresh-20261201-aaa')) && run.deleted === 3 && run.code === 0);
  ok('mine: a tree touched an hour ago stays, and so does an old tree with one new file deep inside', existsSync(join(padA, 'new-tree', 'f.txt')) && existsSync(join(padA, 'part-new', 'old.txt')));
  ok('mine: --keep by name, and a name with a .keep file beside it, stay', existsSync(join(padA, 'kept-by-name', 'f.txt')) && existsSync(join(padA, 'kept-by-file', 'f.txt')) && existsSync(join(padA, 'kept-by-file.keep')));
  ok('mine: a folder a running process names stays', existsSync(join(padA, 'in-use', 'f.txt')));
  ok('mine: the scratchpad itself, the session\'s kept data folder and a new fresh folder stay', existsSync(padA) && existsSync(join(L.run, A, 'default-data', 'planet.bin')) && existsSync(join(L.run, A, 'fresh-20261215-bbb', 'd.bin')));
  ok('mine: another session\'s scratch and run data are not touched', existsSync(join(padB, 'b-old', 'f.txt')) && existsSync(join(L.run, B, 'fresh-20261201-ccc', 'd.bin')) && existsSync(join(L.run, 'notes.txt')));
  const again = clean(base_opts);
  ok('mine: the linked template outside the run folder is still there after the run (only the link went)', existsSync(join(base, 'templates', 'tmpl.zip')) && run.linked === 1 && run.freed < 20000);
  ok('mine: a second run finds nothing more', again.deleted === 0 && again.code === 0);
  ok('mine: a scratchpad that is not under the root is refused and nothing is done', clean({ ...base_opts, scratch: join(base, 'elsewhere', 'scratchpad') }).code === 2 && clean({ ...base_opts, scratch: join(L.claude, 'projx', A) }).code === 2);

  // a link anywhere inside leaves the tree alone
  const target = join(base, 'precious');
  put(join(target, 'keep.txt'), 'precious', OLD);
  let linked = false;
  try {
    mkdirSync(join(padA, 'with-link', 'sub'), { recursive: true });
    symlinkSync(target, join(padA, 'with-link', 'sub', 'lnk'), 'junction');
    linked = true;
  } catch { /* no right to make links here: the rows below are skipped */ }
  if (linked) {
    settle(join(padA, 'with-link', 'sub'), OLD);
    const r = clean({ ...base_opts, procs: [] });
    ok('link: a tree holding a junction is left whole and its target is untouched', existsSync(join(padA, 'with-link', 'sub', 'lnk')) && existsSync(join(target, 'keep.txt')) && r.deleted >= 0);
    try { symlinkSync(target, join(padA, 'top-link'), 'junction'); } catch { /* ignore */ }
    clean({ ...base_opts, procs: [] });
    ok('link: a link as a child is left alone and its target is untouched', existsSync(join(target, 'keep.txt')));
  }

  // all: every session, and the whole run-data folder of a session
  const all = clean({ mode: 'all', days: 3, tmp: base, now: NOW, procs: [], log: quiet, dry: false });
  ok('all: the other session\'s old scratch and its run data go', !existsSync(join(padB, 'b-old')) && !existsSync(join(L.run, B)) && all.code === 0);
  ok('all: what is new stays; a file beside the run data is not touched', existsSync(join(padA, 'new-tree')) && existsSync(join(padA, 'part-new', 'deep', 'fresh.txt')) && existsSync(join(L.run, 'notes.txt')) && existsSync(join(L.run, A, 'fresh-20261215-bbb')));

  // the command line: --all without --days is refused, --hours below one is refused
  const me = fileURLToPath(import.meta.url);
  const sh = (args) => spawnSync(process.execPath, [me, ...args, '--tmp', base], { encoding: 'utf8' });
  ok('cli: --all with no --days is refused (exit 2)', sh(['--all']).status === 2);
  ok('cli: --hours 0 is refused (exit 2); neither --mine nor --all is refused', sh(['--mine', '--scratch', padA, '--hours', '0']).status === 2 && sh([]).status === 2);
  ok('cli: --mine --dry-run through the command line exits 0 and prints the summary', (() => { const r = sh(['--mine', '--scratch', padA, '--dry-run']); return r.status === 0 && /scratch-clean: would free/.test(r.stdout); })());

  // every --keep counts (the bug of 2026-12-19: only the first was read, and the other kept trees were deleted)
  const names = ['k1', 'k2', 'k3', 'k4', 'k5', 'k-gone'];
  for (const k of names) { put(join(padA, k, 'f.txt'), 'k'); settle(join(padA, k), OLD); }
  const mineCli = (more) => sh(['--mine', '--scratch', padA, ...more]);
  const bad = [['--keeps', 'k-gone'], ['--keep'], ['--keep', '--dry-run'], ['--keep', 'k1', '--keep'], ['--keep', 'sub/k1'], ['--keep', ','], ['k1'], ['--hours', '12', '--hours', '24']].map((a) => [a, mineCli(a)]);
  ok('cli: an unknown argument, a flag with no value, a path for a name or a repeated --hours is refused (exit 2) and nothing is deleted', bad.every(([, r]) => r.status === 2 && /nothing done/.test(r.stderr)) && names.every((k) => existsSync(join(padA, k, 'f.txt'))), bad.filter(([, r]) => r.status !== 2).map(([a]) => a.join(' ')).join(' | '));
  const many = mineCli(['--keep', 'k1', '--keep', 'k2,k3', '--keep=k4/', '--keep', WIN ? 'K5' : 'k5', '--keep', 'nosuch']);
  ok('cli: every repeated --keep counts (a name, a comma list, --keep=name, a trailing slash)', many.status === 0 && ['k1', 'k2', 'k3', 'k4', 'k5'].every((k) => existsSync(join(padA, k, 'f.txt'))), ['k1', 'k2', 'k3', 'k4', 'k5'].filter((k) => !existsSync(join(padA, k))).join(', ') + ' deleted');
  ok('cli: the tree no --keep names goes, and a --keep that names nothing is noted', !existsSync(join(padA, 'k-gone')) && /--keep nosuch: nothing in the scratchpad has that name/.test(many.stdout));
  ok('args: parseArgs gathers the names of every --keep', parseArgs(['--mine', '--keep', 'a', '--keep', 'b,c', '--keep=d']).keep.join() === 'a,b,c,d');

  rmSync(base, { recursive: true, force: true });   // the test's own fake root, under the system temp
  console.log(`scratch-clean self-test ${failed ? 'FAILED' : 'ok'}: ${n - failed} of ${n}`);
  return failed ? 1 : 0;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) process.exit(main(process.argv.slice(2)));
