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
//   node tools/machine/scratch-clean.mjs --mine --now name[,name...]      exactly these, at once: no walk, no age check (still the shape rules, .keep files and running programs)
//   node tools/machine/scratch-clean.mjs --copies [--scratch <pad>] [--note <file>]   says if the session holds too many whole copies of the repo; deletes nothing. godot-run.sh runs it behind a run, at most
//       every ten minutes, and says what it noted at each run
// Since 2026-12-27 a session's own folder on the second drive, E:/OrbCombat-dev/work/<first 8 of its id>/, is cleaned with its scratchpad, under the same rules; nothing else on that drive is read.
// ONE deleting run at a time for the whole team (~/.orb-clean-lock): a second one says who holds it and exits 75.
//   node tools/machine/scratch-clean.mjs --self-test                      a fake root, no Godot, no browser
//
// --dry-run prints what would go and how much, and deletes nothing. The scratchpad is found from --scratch, else ORB_SCRATCH, else CLAUDE_CODE_SESSION_ID (the same id godot-run.sh uses).
//
// What it will delete, and nothing else: exactly <tmp>/claude/<project>/<session>/scratchpad/<child> (a session id, then `scratchpad`, then ONE name), exactly
// <tmp>/orb-run-data/<session>/fresh-<name> (--all: the <session> folder), checked after the real path of its parent is resolved (a link in the way refuses it). A child that is itself a link, or holds
// one anywhere inside, is left alone and reported (remove it by hand): a junction followed by a recursive delete is how a tool takes a real folder with it. Deletion is node's fs.rmSync only, never a shell.
import { spawnSync } from 'node:child_process';
import { existsSync, linkSync, lstatSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, realpathSync, rmSync, symlinkSync, utimesSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, isAbsolute, join, parse, relative, resolve, sep } from 'node:path';
import { homedir, setPriority, constants as osConstants, userInfo } from 'node:os';
import { acquire, release } from './window-guard.mjs';
import { fileURLToPath, pathToFileURL } from 'node:url';

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const WIN = process.platform === 'win32';
const HOUR = 3600 * 1000;

/** Where the second drive's work folders are (the EP, 2026-12-27). A test's own --tmp keeps everything under itself. */
function workRoot(tmp, env = process.env) {
  if (env.ORB_WORK_ROOT) return resolve(env.ORB_WORK_ROOT);
  return WIN && tmp === tmpdir() ? resolve('E:/OrbCombat-dev/work') : join(tmp, 'orb-work');
}

/** The roots: <tmp>/claude (the sessions' scratchpads), <tmp>/orb-run-data (godot-run.sh's run data) and the work root (one folder per session code). */
export function layout(tmp = tmpdir()) {
  return { tmp, claude: join(tmp, 'claude'), run: join(tmp, 'orb-run-data'), work: workRoot(tmp) };
}

const CODE = /^[0-9a-f]{8}$/i;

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

/** Exactly <work>/<session code>/<child>. */
export function workChildOk(p, L) {
  const s = segs(L.work, p);
  return !!s && s.length === 2 && CODE.test(s[0]) && parentIsReal(L.work, s, p);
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

/** The Godot jobs among these command lines that may be reading `drive` ('c:'): every engine process but one whose --path names another drive (a relative or missing --path counts). */
export function godotOn(procs, drive) {
  return procs.filter((l) => {
    if (!/(^|[\\/"\s])godot[^\\/"]*\.exe"?(\s|$)/i.test(l)) return false;
    const m = /--path\s+"?([a-z]):/i.exec(l);
    return !m || (m[1] + ':').toLowerCase() === drive.toLowerCase();
  });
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

/** Whole copies of the repo piled up once to hundreds, about 400 GB (2026-12-27). A session holds at most this many in its scratchpad; scratch-clean and godot-run.sh say so when it holds more. */
export const COPY_LIMIT = 4;
const COPY_MARKS = ['project.godot', 'tools', 'docs', 'render'];   // a sparse checkout that leaves one of these out, or a small project of a session's own, is not a whole copy

/** The whole copies in a scratchpad, one or two folders down, by name. Folder names only are read; a link is never followed. */
export function wholeCopies(pad) {
  const is = (d) => COPY_MARKS.every((m) => existsSync(join(d, m)));
  const dirs = (d) => { try { return readdirSync(d, { withFileTypes: true }).filter((e) => e.isDirectory()).map((e) => e.name); } catch { return []; } };
  const out = [];
  for (const a of dirs(pad)) {
    const p = join(pad, a);
    if (is(p)) { out.push(a); continue; }
    for (const b of dirs(p)) if (is(join(p, b))) out.push(`${a}/${b}`);
  }
  return out.sort();
}

export const WORK_COPY_LIMIT = 2;

/** The line(s) a session with too many is told, or ''. */
export function copiesWarning(pad, work = '') {
  const say = (c, limit, where) => (c.length <= limit ? '' : `TOO MANY COPIES: ${where} holds ${c.length} whole copies of the repo (at most ${limit}): ${c.slice(0, 6).join(', ')}${c.length > 6 ? `, and ${c.length - 6} more` : ''}. Delete the finished ones before making another, and use git clone --shared or a sparse checkout where you can (docs/tools/scratch-clean.md).`);
  return [say(pad ? wholeCopies(pad) : [], COPY_LIMIT, "this session's scratchpad"), say(work ? wholeCopies(work) : [], WORK_COPY_LIMIT, `the session's work folder (${work.split(sep).join('/')})`)].filter(Boolean).join('\n');
}

/** godot-run.sh's note of the last count, so a run says it without counting. A clean-up of the session's own removes it, and the next run counts again. */
export const noteFile = (code, env = process.env) => join(env.ORB_TURNSTILE_DIR || join(userInfo().homedir || homedir(), '.orb-turnstile'), `copies-${code}.txt`);

const under = (p, root) => fold(p).startsWith(fold(root) + sep);

/** Who borrows git history from where (2026-12-27): every copy one or two folders down, in every scratchpad and work folder, whose `alternates` file (or a linked tree's `.git` file) names a store.
 *  Only those files are read. A copy lent from is not deleted while a borrower is there: deleting it breaks the borrower's history. */
export function borrowings(L) {
  const out = [];
  const dirs = (d) => { try { return readdirSync(d, { withFileTypes: true }).filter((e) => e.isDirectory()).map((e) => join(d, e.name)); } catch { return []; } };
  const text = (f) => { try { return readFileSync(f, 'utf8'); } catch { return ''; } };
  const look = (at) => {
    const store = join(at, '.git', 'objects');
    for (const line of text(join(store, 'info', 'alternates')).split('\n').map((x) => x.trim()).filter(Boolean)) out.push({ borrower: at, from: resolve(store, line) });
    const link = /^gitdir: (.+)$/m.exec(text(join(at, '.git')));
    if (link) out.push({ borrower: at, from: resolve(at, link[1].trim()) });
  };
  const roots = [];
  for (const proj of dirs(L.claude)) for (const ses of dirs(proj)) roots.push(join(ses, 'scratchpad'));
  roots.push(...dirs(L.work));
  for (const r of roots) for (const a of dirs(r)) { look(a); for (const b of dirs(a)) look(b); }
  return out;
}

/** The items with borrowers before their lenders. */
export function borrowersFirst(items, lent) {
  const out = [], seen = new Set();
  const visit = (it) => {
    if (seen.has(it)) return;
    seen.add(it);
    for (const l of lent) {
      if (!under(l.from, it.path) || under(l.borrower, it.path) || same(l.borrower, it.path)) continue;
      const holder = items.find((o) => same(l.borrower, o.path) || under(l.borrower, o.path));
      if (holder) visit(holder);
    }
    out.push(it);
  };
  items.forEach(visit);
  return out;
}

/** Removes one folder or file. On Windows a folder goes by the system's own rmdir, several times faster than node's: it removes a junction or a link without following it (the self-test proves it). */
export function removeTree(p) {
  if (WIN && !p.includes('%') && lstatSync(p).isDirectory()) {   // cmd expands %name% even inside quotes, so such a name goes node's way
    spawnSync('cmd.exe', ['/d', '/s', '/c', `"rmdir /s /q "${p}""`], { windowsVerbatimArguments: true, windowsHide: true, encoding: 'utf8' });
    if (!existsSync(p)) return;   // else something was held: node tries again, and says why
  }
  rmSync(p, { recursive: true, force: true, maxRetries: 3, retryDelay: 200 });
}

/** The team's one lock on deleting. */
export const cleanLockDir = (env = process.env) => env.ORB_CLEAN_LOCK_DIR || join(userInfo().homedir || homedir(), '.orb-clean-lock');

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

/** The children of the work folder of one session code, or (all: no code) of every code's. */
function workItems(L, code) {
  const out = [];
  let codes = code ? [code] : [];
  if (!code) { try { codes = readdirSync(L.work).filter((n) => CODE.test(n)); } catch { /* no second drive here */ } }
  for (const c of codes) {
    let names = [];
    try { names = readdirSync(join(L.work, c)); } catch { continue; }
    const keeps = new Set(names.map(fold).filter((n) => n.endsWith('.keep')));
    for (const n of names) out.push({ path: join(L.work, c, n), name: n, kind: 'work', dotKeep: keeps.has(fold(n) + '.keep') || fold(n).endsWith('.keep') });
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
    items = [...scratchItems(L, pad), ...workItems(L, session.slice(0, 8)), ...runItems(L, session, false)];
    const have = new Set(items.filter((it) => it.kind !== 'run-data (fresh)').map((it) => fold(it.name)));
    for (const k of opts.keep ?? []) if (!have.has(fold(k))) log(`note   --keep ${k}: nothing in the scratchpad or the work folder has that name`);
  } else {
    items = [...scratchItems(L, null), ...workItems(L, ''), ...runItems(L, null, true)];
  }
  const only = opts.now_names ?? [];
  if (only.length) {   // exactly these, at once
    for (const k of only) {
      const hits = items.filter((it) => it.kind !== 'run-data (fresh)' && same(it.name, k));
      if (hits.length !== 1) { log(`scratch-clean: --now ${k}: ${hits.length ? 'that name is in both the scratchpad and the work folder' : 'nothing has that name'}; nothing done`); return { code: 2, lines }; }
    }
    items = items.filter((it) => it.kind !== 'run-data (fresh)' && only.some((k) => same(it.name, k)));
  }
  const procs = (opts.procs ?? processLines()).map(norm);
  const res = { code: 0, freed: 0, deleted: 0, linked: 0, kept: 0, errors: 0, lines };
  const lock = opts.dry ? '' : opts.lockDir ?? cleanLockDir();
  const nonce = `${process.pid}-${Date.now()}`;
  if (lock) {
    const got = acquire(lock, { pid: process.pid, nonce, session: session || 'all sessions', startedMs: Date.now(), startedAt: new Date().toISOString(), limitS: 7 * 24 * 3600 });
    if (!got.ok) { log(got.holder ? `scratch-clean: another clean-up is deleting (session ${got.holder.session}, since ${got.holder.startedAt}): one at a time on this PC. Nothing done; try again when it is finished.` : `scratch-clean: ${got.error}; nothing done`); return { code: 75, lines }; }
  }
  try {
  const reasons = {};
  const keepWhy = (why) => { res.kept++; reasons[why] = (reasons[why] || 0) + 1; };
  const lent = borrowings(L);
  const gone = [];   // deleted, or in a dry run would be: a borrower in one of these no longer holds its lender
  const borrowersOf = (p) => [...new Set(lent.filter((l) => under(l.from, p) && !under(l.borrower, p) && !same(l.borrower, p) && existsSync(l.borrower) && !gone.some((g) => same(l.borrower, g) || under(l.borrower, g))).map((l) => l.borrower))];
  const lends = (it) => {
    const b = borrowersOf(it.path);
    if (!b.length) return false;
    log(`left   ${it.path}: it lends its git history to ${b.slice(0, 4).join(', ')}${b.length > 4 ? `, and ${b.length - 4} more` : ''}: delete the borrower first`);
    keepWhy('lends history to another copy');
    return true;
  };
  const gate = opts.gateGodot ?? (WIN && fold(resolve(opts.tmp ?? tmpdir())) === fold(resolve(tmpdir())));
  const sysDrive = parse(resolve(opts.tmp ?? tmpdir())).root.slice(0, 2);
  let toldBusy = false;
  // 2026-12-27: a delete beside running Godot jobs starves them (virus checking follows every file). Asked again before each delete, since a job may start during a clean.
  const testsRunning = (it) => {
    if (opts.dry || !gate || parse(it.path).root.slice(0, 2).toLowerCase() !== sysDrive.toLowerCase()) return false;
    const n = godotOn(opts.procs ?? processLines(), sysDrive).length;
    if (!n) return false;
    if (!toldBusy) { log(`left   what is on ${sysDrive}: a Godot job is running from it (${n} process${n > 1 ? 'es' : ''}); delete when the tests are done`); toldBusy = true; }
    keepWhy('a Godot job is running from this drive');
    return true;
  };
  for (const it of borrowersFirst(items, lent)) {
    const ok = it.kind === 'scratch' ? scratchChildOk(it.path, L) : it.kind === 'work' ? workChildOk(it.path, L) : runDataOk(it.path, L, !!it.whole);
    if (!ok) { keepWhy('not a path this tool deletes'); continue; }
    if ((it.kind === 'scratch' || it.kind === 'work') && (keep.has(fold(it.name)) || it.dotKeep)) { keepWhy('kept by name or a .keep file'); continue; }
    let st;
    try { st = lstatSync(it.path); } catch { continue; }
    if (st.isSymbolicLink()) { log(`left   ${it.path}: it is a link; remove it by hand`); keepWhy('a link'); continue; }
    if (only.length) {   // named: no walk, so no size and no age
      if (procs.some((l) => l.includes(norm(it.path)))) { log(`left   ${it.path}: a running process names it`); keepWhy('a running process names it'); continue; }
      if (lends(it)) continue;
      if (opts.dry) { log(`would delete ${it.path}`); res.deleted++; gone.push(it.path); continue; }
      if (testsRunning(it)) continue;
      const t0 = Date.now();
      try { removeTree(it.path); gone.push(it.path); log(`delete ${it.path}  in ${Math.round((Date.now() - t0) / 1000)} s`); res.deleted++; } catch (e) { log(`ERROR  ${it.path}: ${e.code || e.message}`); res.errors++; res.code = 1; }
      continue;
    }
    const w = walk(it.path, cutoff, { stopOnRecent: true });
    if (w.recent) { keepWhy(`touched in the last ${mine ? opts.hours + ' h' : opts.days + ' days'}`); continue; }
    const needle = norm(it.path);
    if (procs.some((l) => l.includes(needle))) { log(`left   ${it.path}: a running process names it`); keepWhy('a running process names it'); continue; }
    const full = w;   // not recent, so the walk above ran to the end: its sizes and its link answer are the whole tree's
    if (full.link) { log(`left   ${it.path}: it holds a link (a junction or a symlink); remove it by hand`); keepWhy('holds a link'); continue; }
    const line = `${opts.dry ? 'would delete' : 'delete'} ${it.path}  ${fmtBytes(full.bytes)}, ${full.files} files${full.linked ? ` (${full.linked} with other hard links: not counted)` : ''}, untouched ${fmtAge(now - full.newest)}`;
    if (lends(it)) continue;
    if (opts.dry) { gone.push(it.path); log(line); res.freed += full.bytes; res.linked += full.linked; res.deleted++; continue; }
    if (testsRunning(it)) continue;
    try {
      removeTree(it.path);
      gone.push(it.path);
      log(line);
      res.freed += full.bytes;
      res.linked += full.linked;
      res.deleted++;
    } catch (e) { log(`ERROR  ${it.path}: ${e.code || e.message}`); res.errors++; res.code = 1; }
  }
  const why = Object.entries(reasons).map(([k, v]) => `${v} ${k}`).join('; ');
  log(`scratch-clean: ${opts.dry ? 'would free' : 'freed'} ${fmtBytes(res.freed)} in ${res.deleted} item(s)${res.linked ? `, plus ${res.linked} hard-linked file(s) ${opts.dry ? 'to remove' : 'removed'} (their space is freed only as the last link goes: not counted)` : ''}; kept ${res.kept}${why ? ' (' + why + ')' : ''}; ${res.errors} error(s)`);
  if (mine) { const w = copiesWarning(resolve(opts.scratch), join(L.work, session.slice(0, 8))); if (w) log(w); }
  else {
    for (const pad of new Set(items.filter((it) => it.kind === 'scratch').map((it) => dirname(it.path)))) { const w = copiesWarning(pad); if (w) log(`${w} [session ${relative(L.claude, pad).split(sep)[1]}]`); }
    for (const d of new Set(items.filter((it) => it.kind === 'work').map((it) => dirname(it.path)))) { const w = copiesWarning('', d); if (w) log(w); }
  }
  return res;
  } finally { if (lock) release(lock, nonce); }
}

function usage() {
  console.error('usage: node tools/machine/scratch-clean.mjs --mine [--scratch <scratchpad>] [--hours 12] [--keep a,b] [--keep c] [--dry-run]\n       node tools/machine/scratch-clean.mjs --mine [--scratch <scratchpad>] --now name[,name] [--dry-run]\n       node tools/machine/scratch-clean.mjs --all --days 3 [--dry-run]\n       node tools/machine/scratch-clean.mjs --copies [--scratch <scratchpad>]\n       node tools/machine/scratch-clean.mjs --self-test');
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
  const now = [];
  const out = (problem = '') => ({ flags, values, keep, now, problem });
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (a === '--mine' || a === '--all' || a === '--dry-run' || a === '--copies') { flags.add(a); continue; }
    const eq = a.indexOf('=');
    const name = eq < 0 ? a : a.slice(0, eq);
    if (!['--scratch', '--hours', '--days', '--keep', '--now', '--note', '--tmp'].includes(name)) return out(`unknown argument ${a}`);
    const v = eq < 0 ? argv[++i] : a.slice(eq + 1);
    if (v === undefined || v === '' || v.startsWith('--')) return out(`${name} needs a value`);
    if (name !== '--keep' && name !== '--now') {
      if (name in values) return out(`${name} is given twice`);
      values[name] = v;
      continue;
    }
    const names = v.split(',').map((s) => s.trim().replace(/[\\/]+$/, '')).filter(Boolean);
    if (!names.length) return out(`${name} needs a name`);
    const path = names.find((s) => /[\\/]/.test(s) || s === '.' || s === '..');
    if (path) return out(`${name} takes a name in the scratchpad, not a path: ${path}`);
    (name === '--keep' ? keep : now).push(...names);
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
  if (args.now.length && (!mine || args.keep.length || val('--hours') !== undefined)) { console.error('scratch-clean: --now goes with --mine alone; nothing done'); return usage(); }
  if (!dry && (mine || all)) { try { setPriority(osConstants.priority.PRIORITY_BELOW_NORMAL); } catch { /* as it is */ } }
  if (args.flags.has('--copies')) {   // only says it (godot-run.sh asks at each run): deletes nothing, and is silent about everything else
    if (mine || all) return usage();
    const pad = findScratch(val('--scratch'), env, L);
    const sid = env.CLAUDE_CODE_SESSION_ID || (pad && segs(L.claude, resolve(pad))?.[1]) || '';
    const code = UUID.test(sid) ? sid.slice(0, 8) : '';
    const work = code ? join(L.work, code) : '';
    if (env.ORB_COPIES_DELAY_MS) Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, Number(env.ORB_COPIES_DELAY_MS));   // a test's slow drive
    const w = pad || work ? copiesWarning(pad ? resolve(pad) : '', work) : '';
    if (val('--note')) { try { writeFileSync(val('--note'), w ? `${w} (counted ${new Date().toTimeString().slice(0, 5)})\n` : ''); } catch { /* a note only */ } }
    if (w) console.error(w);
    return 0;
  }
  if (mine === all) return usage();
  if (mine) {
    const hours = val('--hours') === undefined ? 12 : Number(val('--hours'));
    if (!(hours >= 1)) { console.error('scratch-clean: --hours is at least 1'); return 2; }
    const scratch = findScratch(val('--scratch'), env, L);
    if (!scratch) { console.error('scratch-clean: say which scratchpad is yours: --scratch <path>, or ORB_SCRATCH'); return 2; }
    const done = clean({ mode: 'mine', scratch, hours, keep: args.keep, now_names: args.now, dry, tmp }).code;
    const own = segs(L.claude, resolve(scratch))?.[1];
    if (!dry && own) { try { rmSync(noteFile(own.slice(0, 8), env), { force: true }); } catch { /* a note only */ } }
    return done;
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
  const lockDir = join(base, 'clean-lock');
  const base_opts = { lockDir, mode: 'mine', scratch: padA, hours: 12, keep: ['kept-by-name'], tmp: base, now: NOW, procs: [`4242 C:\\tools\\godot.exe --path ${join(padA, 'in-use')} --headless`], log: quiet };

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
  const all = clean({ lockDir, mode: 'all', days: 3, tmp: base, now: NOW, procs: [], log: quiet, dry: false });
  ok('all: the other session\'s old scratch and its run data go', !existsSync(join(padB, 'b-old')) && !existsSync(join(L.run, B)) && all.code === 0);
  ok('all: what is new stays; a file beside the run data is not touched', existsSync(join(padA, 'new-tree')) && existsSync(join(padA, 'part-new', 'deep', 'fresh.txt')) && existsSync(join(L.run, 'notes.txt')) && existsSync(join(L.run, A, 'fresh-20261215-bbb')));

  // the command line: --all without --days is refused, --hours below one is refused
  const me = fileURLToPath(import.meta.url);
  const sh = (args, more = {}) => spawnSync(process.execPath, [me, ...args, '--tmp', base], { encoding: 'utf8', env: { ...process.env, ORB_WORK_ROOT: '', ORB_SCRATCH: '', CLAUDE_CODE_SESSION_ID: '', ORB_CLEAN_LOCK_DIR: lockDir, ORB_TURNSTILE_DIR: join(base, 'q'), ...more } });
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
  ok('cli: the tree no --keep names goes, and a --keep that names nothing is noted', !existsSync(join(padA, 'k-gone')) && /--keep nosuch: nothing in the scratchpad or the work folder has that name/.test(many.stdout));
  ok('args: parseArgs gathers the names of every --keep', parseArgs(['--mine', '--keep', 'a', '--keep', 'b,c', '--keep=d']).keep.join() === 'a,b,c,d');

  // too many whole copies: said, never deleted for it
  const C = 'cccccccc-3333-4333-8333-cccccccccccc';
  const padC = join(L.claude, 'projx', C, 'scratchpad');
  const whole = (at) => { for (const m of ['docs/d.md', 'tools/t.mjs', 'render/r.gd', 'project.godot']) put(join(padC, at, m), 'x', NEW); };
  for (const at of ['one', 'two', 'w3/tree', 'w4/tree']) whole(at);
  put(join(padC, 'sparse', 'project.godot'), 'x', NEW);
  put(join(padC, 'sparse', 'tools', 't.mjs'), 'x', NEW);
  put(join(padC, 'own-project', 'project.godot'), 'x', NEW);
  const asked = () => sh(['--copies', '--scratch', padC]);
  ok('copies: four is allowed and nothing is said; a sparse checkout and a small project of one\'s own are not counted', wholeCopies(padC).join() === 'one,two,w3/tree,w4/tree' && copiesWarning(padC) === '' && asked().status === 0 && asked().stderr === '', wholeCopies(padC).join());
  whole('w5/tree');
  const over = asked();
  ok('copies: a fifth is said out loud, with the count and the names, exit 0, nothing deleted', over.status === 0 && /TOO MANY COPIES/.test(over.stderr) && /holds 5 whole copies/.test(over.stderr) && /w5\/tree/.test(over.stderr) && wholeCopies(padC).length === 5, over.stderr);
  ok('copies: the clean says it too (--mine and --all)', /TOO MANY COPIES/.test(sh(['--mine', '--scratch', padC, '--dry-run']).stdout) && /TOO MANY COPIES.*\[session cccccccc/.test(sh(['--all', '--days', '3', '--dry-run']).stdout));
  ok('copies: with --mine or --all beside it the line is refused', sh(['--copies', '--mine', '--scratch', padC]).status === 2);

  // the second drive's work folder: the same rules, and only the session's own
  const workA = join(base, 'orb-work', A.slice(0, 8)), workB = join(base, 'orb-work', B.slice(0, 8)), workC = join(base, 'orb-work', C.slice(0, 8));
  for (const p of [join(workA, 'old-copy', 'f.txt'), join(workA, 'kept-copy', 'f.txt'), join(workB, 'theirs', 'f.txt')]) put(p, 'w');
  put(join(workA, 'new-copy', 'f.txt'), 'w', NEW);
  for (const p of [join(workA, 'old-copy'), join(workA, 'kept-copy'), join(workB, 'theirs')]) settle(p, OLD);
  ok('work: only a child of a session code\'s folder is a shape this deletes', workChildOk(join(workA, 'old-copy'), L) && !workChildOk(workA, L) && !workChildOk(L.work, L) && !workChildOk(join(workA, 'old-copy', 'f.txt'), L) && !workChildOk(join(L.work, 'notacode', 'x'), L));
  const w = clean({ ...base_opts, keep: ['kept-copy'], procs: [] });
  ok('work: --mine deletes my old folder there, keeps the new and the --keep one, and leaves another session\'s', w.code === 0 && !existsSync(join(workA, 'old-copy')) && existsSync(join(workA, 'kept-copy')) && existsSync(join(workA, 'new-copy')) && existsSync(join(workB, 'theirs', 'f.txt')), w.lines.join(' | '));
  for (const at of ['x', 'y', 'z']) for (const m of ['docs/d.md', 'tools/t.mjs', 'render/r.gd', 'project.godot']) put(join(workC, at, m), 'x', NEW);
  const workLine = sh(['--copies', '--scratch', padC, '--note', join(base, 'note.txt')], { CLAUDE_CODE_SESSION_ID: C });
  ok('work: more than two whole copies there is said, beside the scratchpad\'s own line', /work folder .*orb-work.cccccccc.*holds 3 whole copies of the repo \(at most 2\)/.test(workLine.stderr) && /scratchpad holds 5/.test(workLine.stderr), workLine.stderr);
  ok('copies: --note keeps the lines, with the time of the count', /scratchpad holds 5[\s\S]*work folder[\s\S]*\(counted \d\d:\d\d\)/.test(readFileSync(join(base, 'note.txt'), 'utf8')));
  mkdirSync(join(base, 'q'), { recursive: true });
  writeFileSync(noteFile(C.slice(0, 8), { ORB_TURNSTILE_DIR: join(base, 'q') }), 'old');
  sh(['--mine', '--scratch', padC, '--keep', 'one,two,w3,w4,w5,sparse,own-project']);
  ok('copies: a clean of the session\'s own drops the note, so the next run counts again', !existsSync(noteFile(C.slice(0, 8), { ORB_TURNSTILE_DIR: join(base, 'q') })));

  // one deleting run at a time
  for (const k of ['locked-out', 'named', 'named-new']) { put(join(padA, k, 'f.txt'), 'k'); settle(join(padA, k), OLD); }
  put(join(padA, 'named-new', 'g.txt'), 'n', NEW);
  mkdirSync(lockDir); writeFileSync(join(lockDir, 'owner.json'), JSON.stringify({ pid: process.pid, nonce: 'theirs', session: B, startedMs: NOW, startedAt: 'then', limitS: 7 * 24 * 3600 }));
  const held = clean({ ...base_opts, keep: [], procs: [] });
  ok('lock: while another clean-up deletes, nothing is deleted, it says who, exit 75; a dry run still answers', held.code === 75 && existsSync(join(padA, 'locked-out')) && held.lines.some((l) => l.includes(B)) && clean({ ...base_opts, keep: [], procs: [], dry: true }).code === 0, held.lines.join(' | '));
  writeFileSync(join(lockDir, 'owner.json'), JSON.stringify({ pid: 0x3ffffff0, nonce: 'dead', session: B, startedMs: NOW, startedAt: 'then', limitS: 7 * 24 * 3600 }));

  // --now: the named ones, at once
  const nowCli = (more) => sh(['--mine', '--scratch', padA, ...more]);
  ok('now: a path, a name nothing has, or --now beside --keep or --hours is refused and nothing is deleted', [['--now', 'named/f.txt'], ['--now', '..'], ['--now', 'named,nosuch'], ['--now', 'named', '--keep', 'x'], ['--now', 'named', '--hours', '2']].every((m) => nowCli(m).status === 2) && existsSync(join(padA, 'named', 'f.txt')));
  const nw = nowCli(['--now', 'named-new,kept-by-file']);
  ok('now: a dead holder\'s lock is taken over; the named folder goes though it was just written; one with a .keep stays; nothing else goes', nw.status === 0 && !existsSync(join(padA, 'named-new')) && existsSync(join(padA, 'kept-by-file')) && existsSync(join(padA, 'named')) && existsSync(join(padA, 'locked-out')) && !existsSync(lockDir), nw.stdout + nw.stderr);
  const busy = clean({ ...base_opts, keep: [], now_names: ['named'], procs: [`1 x.exe --path ${join(padA, 'named')}`] });
  ok('now: a folder a running process names stays', busy.deleted === 0 && existsSync(join(padA, 'named', 'f.txt')));

  // history lent to another copy
  const store = (d) => put(join(d, '.git', 'objects', 'info', 'keep'), '');
  const borrows = (d, from) => put(join(d, '.git', 'objects', 'info', 'alternates'), join(from, '.git', 'objects').split(sep).join('/') + '\n');
  for (const k of ['lender', 'borrowed-by-them', 'z-borrower', 'linked-from']) { store(join(padA, k)); }
  borrows(join(padA, 'z-borrower'), join(padA, 'lender'));
  borrows(join(padB, 'w9', 'tree'), join(padA, 'borrowed-by-them'));   // another session's, one level down
  put(join(padB, 'linked', '.git'), 'gitdir: ' + join(padA, 'linked-from', '.git', 'worktrees', 'x').split(sep).join('/') + '\n', NEW);
  for (const k of ['lender', 'borrowed-by-them', 'z-borrower', 'linked-from']) settle(join(padA, k), OLD);
  const before = clean({ ...base_opts, keep: [], procs: [], dry: true });
  ok('lent: a dry run says the two lent to another session would stay, and the pair of my own would both go', before.lines.filter((l) => /lends its git history/.test(l)).length === 2 && before.lines.some((l) => /would delete .*lender/.test(l)), before.lines.join(' | '));
  const lentRun = clean({ ...base_opts, keep: [], procs: [] });
  ok('lent: the borrower goes first, then its lender', !existsSync(join(padA, 'z-borrower')) && !existsSync(join(padA, 'lender')), lentRun.lines.join(' | '));
  ok('lent: a copy another session borrows from, a folder down, or has a linked tree of, stays and is named', existsSync(join(padA, 'borrowed-by-them')) && existsSync(join(padA, 'linked-from')) && lentRun.lines.some((l) => /borrowed-by-them: it lends its git history to .*w9.tree/.test(l)), lentRun.lines.join(' | '));
  const nowLent = sh(['--mine', '--scratch', padA, '--now', 'borrowed-by-them']);
  ok('lent: --now leaves it too', nowLent.status === 0 && existsSync(join(padA, 'borrowed-by-them')) && /lends its git history/.test(nowLent.stdout), nowLent.stdout);

  // no delete beside running tests
  const G = '5151 "C:\\Programs\\Godot_v4.7.2-stable_win64_console.exe" --headless --path ';
  ok('tests: an engine with a C: or a relative path counts, one on another drive and a shell do not', godotOn([G + '. --import', G + 'C:/x/tree --script a.gd', G + 'E:/w/t --import', '5 bash.exe tools/godot-run.sh --path . --import', '6 node.exe x.mjs'], 'c:').length === 2, '');
  put(join(padA, 'while-testing', 'f'), 'x'); settle(join(padA, 'while-testing'), OLD);
  const drive = parse(base).root.slice(0, 2);
  const paused = clean({ ...base_opts, keep: [], gateGodot: true, procs: [G + '. --import'] });
  ok('tests: nothing goes from a drive a Godot job runs from, and it is said once', existsSync(join(padA, 'while-testing')) && paused.deleted === 0 && paused.lines.filter((l) => /a Godot job is running from it/.test(l)).length === 1, paused.lines.join(' | '));
  const free = clean({ ...base_opts, keep: [], gateGodot: true, procs: [G + (drive.toLowerCase() === 'e:' ? 'D:' : 'E:') + '/w/t --import'] });
  ok('tests: tests on another drive hold nothing up', !existsSync(join(padA, 'while-testing')), free.lines.join(' | '));

  // the faster delete does not follow a link
  const safe = join(base, 'safe-target');
  put(join(safe, 'precious.txt'), 'p');
  put(join(padA, 'has-junction', 'sub', 'f.txt'), 'f');
  let made = false;
  try { symlinkSync(safe, join(padA, 'has-junction', 'sub', 'lnk'), 'junction'); made = true; } catch { /* no right to make links here */ }
  if (made) {
    removeTree(join(padA, 'has-junction'));
    ok('delete: a junction inside a removed folder goes, and what it points at is untouched', !existsSync(join(padA, 'has-junction')) && existsSync(join(safe, 'precious.txt')));
  }

  rmSync(base, { recursive: true, force: true });   // the test's own fake root, under the system temp
  console.log(`scratch-clean self-test ${failed ? 'FAILED' : 'ok'}: ${n - failed} of ${n}`);
  return failed ? 1 : 0;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) process.exit(main(process.argv.slice(2)));
