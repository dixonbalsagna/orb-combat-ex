// The turnstile: a machine-wide limit on Godot engines at once, with a waiting line (Tools, 2026-12-21; the EP's brief: seventeen ran at once and the critical gate starved). docs/tools/turnstile.md.
//   node tools/machine/turnstile.mjs wait --pid <pid> --class gate|normal|short --session <id> --label <text> [--memory <GB>] [--dir <folder>]    waits for a place for the job of process <pid> (tools/godot-run.sh does this)
//   node tools/machine/turnstile.mjs status [--dir <folder>]                                                                     who is running and who is waiting
//   node tools/machine/turnstile.mjs first <session> [--reserve] [--minutes N] [--dir <folder>] | first --clear   one session goes ahead of everyone (--reserve: one place is also kept for it; nobody is shut out); ends by itself
// A job holds its place for as long as its process lives: nothing has to be given back, and a dead process's ticket is removed by whoever looks next (the PID is checked; a file alone holds nothing).
// The line: gates first; then sessions under their share (limit / sessions with jobs) before sessions over it; then short jobs before normal ones (a normal one waiting 5 minutes counts as short, so
// short ones cannot keep it out); then who came first. A session over its share still gets a free place when nobody under theirs wants it.
// Memory: while less committed memory is free than turnstile.json's minFreeCommitGB (Windows), a job waits even though a place is free, unless nothing of ours is running: one always goes.
// Short of memory the line's order counts too: the next free memory is for the first in line, and each one behind is let go only when there is room for everyone ahead of it as well (memory, not places,
// was the limit on 2026-12-22, and whoever looked at the right moment got in). One that has not looked at the line for 30 s is passed over, so it holds nobody.
// Scratch clones carry older copies of this file, which check memory without the line and may have another limit. They believe a shared memory figure for 5 s, so a waiting job writes one under the floor
// while the first in line waits for memory (2026-12-22), or while every place is taken (2026-12-28: an older copy would start a run over the limit), and they wait behind it (holdOlder). This file keeps
// its own reading in memory-real-3.json.
// The number (2026-12-28: 3, as runs slow each other on this PC far more than they gain) is turnstile.json's "limit" and nowhere else.
// Every ENGINE is a place (2026-12-28). A job holds one; a runner that starts several asks enginesAtOnce() how many it may run, and its ticket holds that many ("places"). The first is waited for, the
// others are only those free at that moment, so two runners never hold each other up.
// Nobody waits for ever behind gates: after the session named first, a job that has waited 20 minutes goes in order of arrival, whatever its class or its session's share (2026-12-22: with memory for only
// a few jobs, normal and short ones sat 40 minutes). Only for tickets written by this rule (`rule`): an older copy orders the line without it, and two jobs must never each wait for the other.
// Big jobs (2026-12-22: one 4.6 GB job held fifteen back for eleven minutes and nobody could see why): a job that will hold more than 3 GB says so (--memory), and it does not start while another session
// is named to go first. --status shows what each running job holds, and names the biggest when the floor holds the line. One that passes 3 GB unsaid is written to big-jobs.log, by --status or by the first
// in line. Nothing is ever stopped by this file: only a job's owner stops it.
// NOTHING IS STARTED WITHOUT A PLACE (2026-12-28: two jobs ran with tickets that still said "waiting", and four engines ran where three may). A ticket that cannot be read for a moment (a scanner has it
// open) is tried again and counts as running; a job's ticket that is gone is written again; a busy lock and any other trouble are waited out. After 10 minutes of trouble the job is stopped with a message and
// no engine starts (ORB_TURNSTILE=0 runs without, on purpose). --status also compares the tickets with the engine processes that really run.
import { spawnSync } from 'node:child_process';
import { sweep as sweepBoxes } from './crash-boxes.mjs';
import { appendFileSync, mkdirSync, readFileSync, readdirSync, renameSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { homedir } from 'node:os';
import { dirname, join, resolve, basename } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const HERE = dirname(fileURLToPath(import.meta.url));
export const CLASSES = ['gate', 'normal', 'short'];
export const AGE_MS = 5 * 60 * 1000;
export const YOUNG_MS = 30000, JOB_GB = 1;   // a job this new has not taken its memory yet: it is counted as this much
export const HELD_UNDER_GB = 0.5;   // how far under the floor the figure shown to older copies is
export const BIG_GB = 3, BIG_LOOK_MS = 30000;   // over BIG_GB a job says so; the first in line looks at the running jobs this often
export const STARVE_MS = 20 * 60 * 1000, RULE = 2;   // waited this long: by arrival; RULE is written into a ticket by this version
export const UNSEEN_MS = 30000, SEEN_EVERY_MS = 5000;   // a waiting job writes down that it is still looking; one that has stopped reserves nothing
const MEMORY_AGE_MS = 5000, MEMORY_OLD_MS = 60000;
const POLL_MS = 1000, STALE_LOCK_MS = 10000, SAY_AGAIN_MS = 5 * 60 * 1000;
export const PATIENCE_MS = 10 * 60 * 1000;   // trouble that lasts this long stops the job, unstarted
const AGAIN = new Set(['EPERM', 'EACCES', 'EBUSY', 'UNKNOWN']);   // what Windows says while somebody else has a file open
export const GITHUB_LINE = 'godot-run: GitHub is the quicker way: a check that can run there (a proof/probe-* branch, through the EP) does not wait in this line.';

let lastSettings = null;   // turnstile.json; a file caught half written (the number being changed under waiting jobs) keeps the last good reading
function settings() {
  try { lastSettings = JSON.parse(readFileSync(join(HERE, 'turnstile.json'), 'utf8')); } catch (e) { if (!lastSettings) throw e; }
  return lastSettings;
}
export function limitOf(env = process.env) {
  const n = Number(env.ORB_TURNSTILE_LIMIT || settings().limit);
  return Number.isInteger(n) && n > 0 ? n : 1;
}
export function floorOf(env = process.env) {
  const n = Number(env.ORB_TURNSTILE_MIN_FREE_GB || settings().minFreeCommitGB);
  return Number.isFinite(n) && n > 0 ? n : 0;
}
/** Free committed memory in GB (what Windows can still promise, not free RAM), or null where it cannot be read. Read at most every 5 s and shared through the folder: a read costs about half a second. */
export function freeCommitGB(dir, env = process.env, now = Date.now()) {
  if (env.ORB_FREE_COMMIT_GB) return Number(env.ORB_FREE_COMMIT_GB);   // the self-test
  if (env.ORB_FREE_COMMIT_FILE) return Number(readFileSync(env.ORB_FREE_COMMIT_FILE, 'utf8'));   // the self-test: a figure it can change while jobs wait
  if (process.platform !== 'win32') return null;
  const file = join(dir, 'memory-real-3.json');
  let last = null;
  try { last = JSON.parse(readFileSync(file, 'utf8')); } catch { /* none yet */ }
  if (last && now - last.at < MEMORY_AGE_MS) return last.gb;
  // no module is loaded for this query: Get-CimInstance took 5 s under a run's empty LOCALAPPDATA
  const r = spawnSync('powershell.exe', ['-NoProfile', '-NonInteractive', '-Command', "([wmisearcher]'SELECT FreeVirtualMemory FROM Win32_OperatingSystem').Get() | ForEach-Object FreeVirtualMemory"], { encoding: 'utf8', timeout: 5000, windowsHide: true });
  const kb = Number((r.stdout || '').trim());
  if (r.status !== 0 || !(kb > 0)) return last && now - last.at < MEMORY_OLD_MS ? last.gb : null;
  try { writeFileSync(file, JSON.stringify({ at: now, gb: kb / 1048576 })); } catch { /* read again next time */ }
  return kb / 1048576;
}
/** The free memory, if it can be had without starting PowerShell; undefined when a real read is needed (that is done outside the lock). */
function freeAtHand(dir, env = process.env, now = Date.now()) {
  if (env.ORB_FREE_COMMIT_GB || env.ORB_FREE_COMMIT_FILE || process.platform !== 'win32') return freeCommitGB(dir, env, now);
  try { const last = JSON.parse(readFileSync(join(dir, 'memory-real-3.json'), 'utf8')); if (now - last.at < MEMORY_AGE_MS) return last.gb; } catch { /* none yet */ }
  return undefined;
}
/** How many places a job's ticket holds: one, or as many engines as its runner may run at once. Pure. */
export const placesOf = (t) => (t.places > 1 ? t.places : 1);
const enginesOf = (list) => list.reduce((n, t) => n + placesOf(t), 0);
/** Is memory too short for this job? `running`: the running tickets; `ahead`: how many waiting jobs are before this one in the line, each of which keeps room for itself. With nothing running the first
 *  in line goes, whatever the memory: the line never stops. Pure. */
export function memoryShort(running, free, floor, now, ahead = 0) {
  if (!floor || free === null || (!running.length && !ahead)) return false;
  return free - JOB_GB * (enginesOf(running.filter((t) => now - t.started < YOUNG_MS)) + ahead) < floor;
}
const OLDER_READS = ['memory.json', 'memory-real.json', 'memory-real-2.json'];   // where each earlier version looks for the free memory
/** Called by the first in line while it waits for memory, and by any waiting job while every place is taken: see the note at the top. It goes stale by itself within 5 s of the last call. */
function holdOlder(dir, free, floor) {
  const tmp = join(dir, `.${process.pid}.memory.tmp`);
  const gb = Math.max(0, Math.min(free, floor - HELD_UNDER_GB, floorOf({}) - HELD_UNDER_GB));
  for (const name of OLDER_READS) try { writeFileSync(tmp, JSON.stringify({ at: Date.now(), gb, held: true })); renameSync(tmp, join(dir, name)); } catch { /* written at the next look */ }
}
/** How many jobs that are still looking stand before `pid` among those with a place (`admit`, first first). A ticket with no `seen` was written by the turnstile before this one, and counts. Pure. */
export function aheadOf(tickets, admit, pid, now) {
  let n = 0;
  for (const p of admit) {
    if (p === pid) return n;
    const t = tickets.find((x) => x.pid === p);
    if (t && (!t.seen || now - t.seen < UNSEEN_MS)) n++;
  }
  return n;
}
export const dirOf = (given, env = process.env) => given || env.ORB_TURNSTILE_DIR || join(homedir(), '.orb-turnstile');
export const alive = (pid) => { try { process.kill(pid, 0); return true; } catch (e) { return e.code === 'EPERM'; } };

const isFirst = (first, t) => !!first && String(t.session).startsWith(first.session);
const firstFile = (dir) => join(dir, 'first.json');
const reserves = (first) => !!(first && (first.reserve || first.only));   // `only` is what an older command wrote: it now means the same
/** The places kept empty for the session named with --reserve: one, while it holds none. Never all of them: with one place in all it only goes first. Pure. */
export const keptFor = (first, tickets, limit) => (reserves(first) && limit > 1 && !tickets.some((t) => t.state === 'running' && isFirst(first, t)) ? 1 : 0);
/** A warning when no job, waiting or running, is under the name given to `first` (a tool's jobs can be under another name than its session's); null when one is. A warning, not a refusal: a session may be named before its job joins. Pure. */
export function nobodyNamed(first, tickets) {
  if (tickets.some((t) => isFirst(first, t))) return null;
  const names = [...new Set(tickets.map((t) => `${String(t.session).slice(0, 8)} (${t.label})`))];
  return `WARNING: no job waiting or running is under "${first.session}"${reserves(first) ? ', so one place stays empty until one of its jobs joins or this ends' : ''}. Jobs are under: ${names.join(', ') || 'none'}. To undo: first --clear`;
}
/** The session named to go first, or null. One past its time is removed, so a forgotten one ends by itself. */
export function readFirst(dir, now = Date.now()) {
  let f = null;
  try { f = JSON.parse(readFileSync(firstFile(dir), 'utf8')); } catch { return null; }
  if (f && typeof f.session === 'string' && f.session && f.until > now) return f;
  rmSync(firstFile(dir), { force: true });
  return null;
}
const clock = (ms) => new Date(ms).toTimeString().slice(0, 5);

/** Every process as { pid, ppid, gb, born, engine, what }, gb its committed memory; engine '' or the Godot program's name, what the script it runs (its file name only). null where it cannot be read. */
export function readProcs(env = process.env) {
  if (env.ORB_PROCS_FILE) { try { return JSON.parse(readFileSync(env.ORB_PROCS_FILE, 'utf8')); } catch { return null; } }   // the self-test
  if (process.platform !== 'win32') return null;
  const r = spawnSync('powershell.exe', ['-NoProfile', '-NonInteractive', '-Command', "([wmisearcher]'SELECT ProcessId,ParentProcessId,PageFileUsage,CreationDate,Name,CommandLine FROM Win32_Process').Get() | ForEach-Object { $e='-'; $w='-'; if ($_.Name -like 'godot*') { $e=$_.Name -replace ' ','_'; if ($_.CommandLine -match '--script[ =]+\"?([^\" ]+)') { $w = ($matches[1] -split '[\\/]')[-1] } elseif ($_.CommandLine -match '--(import|export-release|export-debug|export-pack)') { $w = $matches[1] } }; '{0} {1} {2} {3} {4} {5}' -f $_.ProcessId,$_.ParentProcessId,$_.PageFileUsage,$_.CreationDate,$e,$w }"], { encoding: 'utf8', timeout: 10000, windowsHide: true });
  if (r.status !== 0) return null;
  const out = (r.stdout || '').split('\n').map((l) => l.trim().split(/\s+/)).filter((f) => f.length >= 3).map(([pid, ppid, kb, born, engine, what]) => ({ pid: Number(pid), ppid: Number(ppid), gb: Number(kb) / 1048576, born: born || '', engine: engine && engine !== '-' ? engine : '', what: what && what !== '-' ? what : '' }));
  return out.length ? out : null;
}
/** What the job of process `root` holds: that process and everything it started. null when it is not in the list. A "child" born before its parent only carries a reused number. Pure. */
export function jobGB(procs, root) {
  const top = procs?.find((p) => p.pid === root);
  if (!top) return null;
  const seen = new Set([root]), todo = [top];
  let sum = 0;
  while (todo.length) {
    const p = todo.pop();
    sum += p.gb;
    for (const c of procs) if (c.ppid === p.pid && !seen.has(c.pid) && !(c.born && p.born && c.born < p.born)) { seen.add(c.pid); todo.push(c); }
  }
  return sum;
}
/** The engines that really run, each with the ticket it runs under (null: none). The console program starts the engine proper as its child: the pair is one engine. Pure. */
export function enginesRunning(procs, tickets) {
  const engines = (procs || []).filter((p) => p.engine), byPid = new Map((procs || []).map((p) => [p.pid, p]));
  const real = engines.filter((p) => !(/console/i.test(p.engine) && engines.some((c) => c.ppid === p.pid)));
  return real.map((p) => {
    const seen = new Set();
    let at = p, ticket = null;
    while (at && !seen.has(at.pid)) {
      ticket = tickets.find((t) => t.pid === at.pid) || null;
      if (ticket) break;
      seen.add(at.pid);
      const up = byPid.get(at.ppid);
      at = up && !(up.born && at.born && at.born < up.born) ? up : null;   // a "parent" born later only carries a reused number
    }
    return { pid: p.pid, what: p.what, ticket };
  });
}
export const NO_ENGINE_MS = 60000;   // a job may set up or finish for this long without an engine before it is named
/** Where the tickets and the engines differ, in words; nothing when they agree. Pure. */
export function mismatchLines(tickets, procs, limit, now = Date.now()) {
  if (!procs) return [];
  const real = enginesRunning(procs, tickets), out = [], under = new Map();
  const name = (e) => `engine ${e.pid}${e.what ? ` (${e.what})` : ''}`;
  const who = (t) => `pid ${t.pid}, session ${String(t.session).slice(0, 8)}, ${t.label}`;
  for (const e of real) {
    if (!e.ticket) out.push(`  ${name(e)} has NO TICKET: started outside the launcher or by an old copy of it, or a game or editor somebody opened`);
    else if (e.ticket.state !== 'running') out.push(`  ${name(e)} RUNS UNDER A TICKET THAT SAYS WAITING: ${who(e.ticket)}`);
    else under.set(e.ticket, (under.get(e.ticket) || 0) + 1);
  }
  for (const t of tickets) if (t.state === 'running' && !t.unread && t.label !== 'a built program' && !under.has(t) && now - t.started > NO_ENGINE_MS) out.push(`  ${who(t)} HOLDS A PLACE AND HAS NO ENGINE (given it ${Math.round((now - t.started) / 1000)} s ago): setting up, between two engines, finishing, or stuck`);
  for (const [t, n] of under) if (n > placesOf(t)) out.push(`  ${who(t)} runs ${n} engines and holds ${placesOf(t)} place(s)`);
  const counted = enginesOf(tickets.filter((t) => t.state === 'running'));
  if (real.length > limit) out.push(`  ${real.length} engines run where ${limit} may`);
  return out.length ? [`THE TICKETS AND THE ENGINES DIFFER: ${real.length} engine(s) really running, the tickets count ${counted} of ${limit} (nothing is stopped)`, ...out] : [];
}
/** A job that said it wants more than BIG_GB stands aside while another session is named to go first. */
export const standsAside = (first, t) => !!first && !isFirst(first, t) && t.memory > BIG_GB;
const stamp = (ms) => new Date(ms - new Date(ms).getTimezoneOffset() * 60000).toISOString().slice(0, 19).replace('T', ' ');
/** Running jobs that have passed BIG_GB without saying so: one line each in big-jobs.log, once (the ticket remembers). Nothing is stopped. Returns the new lines. Call under the lock. */
export function noteBig(dir, tickets, procs, now = Date.now()) {
  const out = [];
  for (const t of tickets) {
    if (t.state !== 'running' || t.memory > BIG_GB || t.big) continue;
    const gb = jobGB(procs, t.pid);
    if (!(gb > BIG_GB * placesOf(t))) continue;
    const line = `${stamp(now)}  ${gb.toFixed(1)} GB without --memory  pid ${t.pid}  session ${t.session}  ${t.label}`;
    try { writeTicket(dir, { ...t, big: true }); appendFileSync(join(dir, 'big-jobs.log'), line + '\n'); t.big = true; out.push(line); } catch { /* said at the next look */ }
  }
  return out;
}

/** Who may run now, and the line behind them. `tickets`: live ones only. Returns { admit: [pid], line: [pid] } (line = those still waiting, first first). Pure. */
export function plan(tickets, limit, now, first = null) {
  const running = tickets.filter((t) => t.state === 'running');
  let free = Math.max(0, limit - enginesOf(running));
  const held = new Map();
  for (const t of running) held.set(t.session, (held.get(t.session) || 0) + placesOf(t));
  const share = Math.max(1, Math.ceil(limit / Math.max(1, new Set(tickets.map((t) => t.session)).size)));
  const rank = (t) => (t.class === 'gate' ? 0 : t.class === 'short' || now - t.arrived >= AGE_MS ? 1 : 2);
  const starved = (t) => t.rule >= RULE && now - t.arrived >= STARVE_MS;
  const key = (t) => [isFirst(first, t) ? 0 : 1, ...(starved(t) ? [0, 0, 0, 0] : [1, t.class === 'gate' ? 0 : 1, (held.get(t.session) || 0) >= share ? 1 : 0, rank(t)]), t.arrived, t.pid];
  const before = (a, b) => { const x = key(a), y = key(b); for (let i = 0; i < x.length; i++) if (x[i] !== y[i]) return x[i] - y[i]; return 0; };
  const waiting = tickets.filter((t) => t.state !== 'running'), admit = [], line = [];
  let kept = keptFor(first, tickets, limit);
  while (waiting.length) {
    waiting.sort(before);
    const t = waiting.shift();
    const mine = isFirst(first, t);
    if (free > (mine ? 0 : kept) && !standsAside(first, t)) { free--; admit.push(t.pid); if (mine) kept = 0; } else line.push(t.pid);
    held.set(t.session, (held.get(t.session) || 0) + 1);
  }
  return { admit, line };
}

/** How many places the running job of `pid` may grow to hold: what it has, and what is free that no waiting job would take now, memory allowing; never more than it wants or than the limit. 0: it holds
 *  no ticket of its own. Pure. */
export function growTo(tickets, pid, wanted, limit, now, first = null, free = null, floor = 0) {
  const me = tickets.find((t) => t.pid === pid && t.state === 'running');
  if (!me) return 0;
  const running = tickets.filter((t) => t.state === 'running');
  const p = plan(tickets, limit, now, first);
  // the place kept for a named session is not grown into, unless it is that session growing or its own job is about to take it
  const keep = isFirst(first, me) || p.admit.some((a) => isFirst(first, tickets.find((t) => t.pid === a))) ? 0 : keptFor(first, tickets, limit);
  const spare = limit - enginesOf(running) - p.admit.length - keep;
  let have = placesOf(me);
  for (let i = 0; i < Math.min(wanted - placesOf(me), spare); i++) { if (memoryShort(running, free, floor, now, i)) break; have++; }
  return have;
}

const ticketPath = (dir, pid) => join(dir, `${pid}.json`);
function writeTicket(dir, t) {
  const tmp = join(dir, `.${t.pid}.tmp`);
  writeFileSync(tmp, JSON.stringify(t));
  for (let i = 0; ; i++) {
    try { renameSync(tmp, ticketPath(dir, t.pid)); return; } catch (e) { if (i >= 40 || !AGAIN.has(e.code)) throw e; sleep(50); }
  }
}
/** A ticket file's text as a ticket; 'held' when it cannot be opened just now, null when it is gone or not a ticket. */
function readTicket(file, read = readFileSync) {
  for (let i = 0; ; i++) {
    try { return JSON.parse(read(file, 'utf8')); } catch (e) {
      if (e.code === 'ENOENT') return null;
      if (i >= 5) return AGAIN.has(e.code) ? 'held' : null;
      sleep(40);
    }
  }
}
/** The live tickets; a dead process's ticket is removed. One that cannot be opened just now, of a live process, counts as a running job: a place given away in that moment is one too many. */
export function readTickets(dir, read = readFileSync) {
  const out = [];
  let names = [];
  try { names = readdirSync(dir); } catch { return out; }
  for (const f of names) {
    if (!/^\d+\.json$/.test(f)) continue;
    const t = readTicket(join(dir, f), read), pid = Number(f.slice(0, -5));
    if (t === 'held') { if (alive(pid)) out.push({ pid, session: '?', class: 'normal', label: '(ticket could not be read)', state: 'running', arrived: Date.now(), started: Date.now(), unread: true }); continue; }
    if (!t) continue;
    if (Number.isInteger(t.pid) && alive(t.pid)) out.push(t);
    else try { rmSync(join(dir, f), { force: true }); } catch { /* the next look */ }
  }
  return out;
}
/** Run fn alone among the turnstile's users (a folder is the lock; one left by a dead user is cleared after 10 s). */
function locked(dir, fn) {
  const lock = join(dir, 'lock');
  for (let i = 0; i < 400; i++) {
    try { mkdirSync(lock); } catch {
      try { if (Date.now() - statSync(lock).mtimeMs > STALE_LOCK_MS) rmSync(lock, { recursive: true, force: true }); } catch { /* gone already */ }
      sleep(25);
      continue;
    }
    try { return fn(); } finally { try { rmSync(lock, { recursive: true, force: true }); } catch { /* cleared as stale in 10 s */ } }
  }
  throw Object.assign(new Error('the turnstile lock stayed taken'), { code: 'LOCKED' });
}
function sleep(ms) { Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, ms); }
const ordinal = (n) => `${n}${n % 100 >= 11 && n % 100 <= 13 ? 'th' : ['th', 'st', 'nd', 'rd'][n % 10] || 'th'}`;

/** Wait for a place for process `pid`. Returns true when it has one, false when that process died while waiting. Throws (code TURNSTILE) when no place could be given: the caller starts nothing. */
export function takePlaceSync({ pid = process.pid, cls = 'normal', session = process.env.CLAUDE_CODE_SESSION_ID || 'shell', label = '', memory, dir, say = (s) => process.stderr.write(s + '\n') } = {}) {
  const d = dirOf(dir);
  let limit = 1, said = 0, looked = 0, troubleSince = 0, written = false, mem = null;
  const mine = { pid, class: CLASSES.includes(cls) ? cls : 'normal', session, label, arrived: Date.now(), state: 'waiting', rule: RULE, ...(Number(memory) > 0 ? { memory: Number(memory) } : {}) };
  const patience = Number(process.env.ORB_TURNSTILE_PATIENCE_MS) || PATIENCE_MS;
  for (;;) {
    try {
      limit = limitOf();   // the number can be changed under a waiting job
      if (!written) { mkdirSync(d, { recursive: true }); writeTicket(d, mine); written = true; }   // a job's own new ticket needs no lock: nobody else writes it
      if (!alive(pid)) { rmSync(ticketPath(d, pid), { force: true }); return false; }
      const got = locked(d, () => {
        const all = readTickets(d), me = all.find((t) => t.pid === pid);
        // my own ticket gone, spoiled or held by somebody: NOT a place. It is written again, keeping its turn
        if (!me || me.unread) { if (!me) writeTicket(d, mine); return { again: true }; }
        const first = readFirst(d), aside = standsAside(first, me);
        // one that stands aside writes an old time: a copy older than this rule then keeps no memory for it
        if (!me.seen || aside !== (me.seen === 1) || (!aside && Date.now() - me.seen >= SEEN_EVERY_MS)) { me.seen = aside ? 1 : Date.now(); try { writeTicket(d, me); } catch { /* written next time */ } }
        const p = plan(all, limit, Date.now(), first), head = [...p.admit, ...p.line][0] === pid;
        if (p.admit.includes(pid)) {
          const running = all.filter((t) => t.state === 'running'), floor = floorOf(), ahead = aheadOf(all, p.admit, pid, Date.now());
          let free = null;
          if (floor && (running.length || ahead)) { free = mem && Date.now() - mem.at < MEMORY_AGE_MS ? mem.gb : freeAtHand(d); if (free === undefined) return { readMemory: true }; }
          const tight = memoryShort(running, free, floor, Date.now(), ahead);
          if (tight && !ahead) holdOlder(d, free, floor);
          if (tight) return { head, short: `${free.toFixed(1)} GB of committed memory free, floor ${floor} GB (${enginesOf(running)} running)${ahead ? `; ${ahead} ahead of you in line for it` : ''}` };
          writeTicket(d, { ...me, state: 'running', started: Date.now() });
          return { in: true };
        }
        const taken = enginesOf(all.filter((t) => t.state === 'running'));
        if (taken >= limit) holdOlder(d, Infinity, floorOf({}));   // every place taken: an older copy with a higher limit is not to start one more
        return { head, aside: aside ? `it said it wants ${me.memory} GB, so it starts when nobody is named to go first (${first.session}, until ${clock(first.until)}).` : '', place: p.line.indexOf(pid) + 1, running: taken, cls: me.class, held: !isFirst(first, me) && keptFor(first, all, limit) ? ` One place is kept for ${first.session} until ${clock(first.until)}.` : '' };
      });
      troubleSince = 0;
      if (got.in) return true;
      if (got.readMemory) { mem = { at: Date.now(), gb: freeCommitGB(d) }; continue; }
      if (got.again) { sleep(POLL_MS); continue; }
      if (got.head && Date.now() - looked >= BIG_LOOK_MS) {
        looked = Date.now();
        const procs = readProcs();
        if (procs) try { for (const l of locked(d, () => noteBig(d, readTickets(d), procs))) say(`godot-run: note: a running job holds more than ${BIG_GB} GB and did not say so: ${l.slice(21)}`); } catch { /* a note is not worth a run: written at the next look */ }
      }
      if (Date.now() - said >= SAY_AGAIN_MS) {
        const starting = !said;
        said = Date.now();
        say(got.aside ? `godot-run: waiting: ${got.aside} The time limit starts when the run does.` : got.short ? `godot-run: waiting for memory: ${got.short}. The time limit starts when the run does.` : `godot-run: waiting for a place: ${ordinal(got.place)} in line (${got.running} of ${limit} running; class ${got.cls}).${got.held} The time limit starts when the run does.`);
        if (starting) say(GITHUB_LINE);
      }
      sleep(POLL_MS);
    } catch (e) {
      // trouble of any kind (the lock stays busy, a write is refused, the folder cannot be made): wait, never run without a place
      if (!troubleSince) { troubleSince = Date.now(); say(`godot-run: the turnstile has trouble (${e.message}): still waiting. Nothing starts without a place.`); }
      if (Date.now() - troubleSince >= patience) {
        try { rmSync(ticketPath(d, pid), { force: true }); } catch { /* a dead process's ticket is removed anyway */ }
        throw Object.assign(new Error(`the turnstile gave no place for ${Math.round(patience / 1000)} s (${e.message}): nothing was started. Tell Tools & Pipeline; ORB_TURNSTILE=0 runs without it, and say so in your report`), { code: 'TURNSTILE' });
      }
      sleep(POLL_MS);
    }
  }
}

/** One place for this whole process, taken before its first engine run, for a tool that starts the engine without tools/godot-run.sh. The place is its own until it ends. As the launcher does: not on CI, not
 *  with ORB_TURNSTILE=0, and not when a parent already holds a place; a child that asks then does not queue behind its own parent. Returns true when it took one now. */
export function holdPlace(o = {}, env = process.env) {
  if (env.CI || env.GITHUB_ACTIONS || env.ORB_TURNSTILE === '0' || env.ORB_TURNSTILE_HELD) return false;
  const got = takePlaceSync({ label: basename(process.argv[1] || 'a tool'), session: env.ORB_SESSION || env.CLAUDE_CODE_SESSION_ID || 'shell', ...o });
  env.ORB_TURNSTILE_HELD = '1';
  return got;
}

/** For a runner that starts several engines: says how many it may run at once, each of them a place. Its first place is waited for as any run's (holdPlace); the others are those free at this moment and
 *  are never waited for. A request for more than the limit gets the limit. Under a parent's place it may run what the parent holds. The places are held until the process ends. */
export function enginesAtOnce(wanted, o = {}, env = process.env) {
  const want = Math.max(1, Math.floor(wanted) || 1);
  if (env.CI || env.GITHUB_ACTIONS || env.ORB_TURNSTILE === '0') return want;
  holdPlace(o, env);
  const under = Number(env.ORB_TURNSTILE_HELD) || 1;
  try {
    const d = dirOf(o.dir, env), floor = floorOf(env), free = floor && want > 1 ? freeCommitGB(d, env) : null;   // read before the lock
    const got = locked(d, () => {
      const all = readTickets(d);
      const n = growTo(all, process.pid, want, limitOf(env), Date.now(), readFirst(d), free, floor);
      const me = all.find((t) => t.pid === process.pid);
      if (n && n > placesOf(me)) writeTicket(d, { ...me, places: n, started: Date.now() });
      return n;
    });
    if (got) { env.ORB_TURNSTILE_HELD = String(got); return Math.min(want, got); }
  } catch (e) { process.stderr.write(`godot-run: the turnstile did not work (${e.message}): one engine at a time\n`); return 1; }
  return Math.min(want, under);   // no ticket of its own: a parent holds the places
}

/** The last crashes the launcher wrote down (tools/godot-run.sh), those of the past day, newest last. */
export function recentCrashes(dir, now = Date.now(), n = 3) {
  let lines = [];
  try { lines = readFileSync(join(dir, 'crashes.log'), 'utf8').split('\n').filter(Boolean); } catch { return []; }
  return lines.filter((l) => now - Date.parse(l.slice(0, 19).replace(' ', 'T')) < 86400000).slice(-n);
}

export function statusLines(tickets, limit, now, first = null, procs = null) {
  const age = (t) => `${Math.round((now - t) / 1000)} s`;
  const holds = (t) => {
    if (!procs || t.state !== 'running') return '';
    const gb = jobGB(procs, t.pid);
    return `${(gb === null ? '?' : `${gb.toFixed(2)} GB`).padStart(8)}  `;
  };
  const about = (t) => {
    if (t.memory > BIG_GB) return t.state === 'running' ? `  (said ${t.memory} GB)` : `  (wants ${t.memory} GB${standsAside(first, t) ? ': waits while somebody is named' : ''})`;
    return t.state === 'running' && procs && jobGB(procs, t.pid) > BIG_GB * placesOf(t) ? `  (over ${BIG_GB} GB and did not say so: --memory)` : '';
  };
  const row = (t, since) => `  ${String(t.pid).padStart(7)}  ${t.class.padEnd(6)}  ${String(t.session).slice(0, 8).padEnd(8)}  ${age(since).padStart(7)}  ${holds(t)}${t.label}${placesOf(t) > 1 ? `  (${placesOf(t)} engines)` : ''}${t.class === 'short' && t.state === 'running' && now - t.started > 180000 ? '  (over 3 minutes: not short)' : ''}${about(t)}`;
  const running = tickets.filter((t) => t.state === 'running').sort((a, b) => a.started - b.started);
  const { admit, line } = plan(tickets, limit, now, first);
  const order = [...admit, ...line].map((p) => tickets.find((t) => t.pid === p));
  const named = first ? [`goes first: ${first.session}${reserves(first) ? ', with one place kept for it' : ''}, until ${clock(first.until)}`] : [];
  const waited = (ms) => (ms < 120000 ? `${Math.round(ms / 1000)} s` : `${Math.round(ms / 60000)} min`);
  const longest = order.length ? `; the first has waited ${waited(now - order[0].arrived)}` : '';
  return [`Godot jobs: ${enginesOf(running)} of ${limit} running, ${order.length} waiting${longest}`, ...named, ...(running.length ? [`running (pid, class, session, for, ${procs ? 'memory, ' : ''}what):`, ...running.map((t) => row(t, t.started))] : []), ...(order.length ? ['waiting, in order:', ...order.map((t) => row(t, t.arrived))] : [])];
}

/** The memory part of --status. When the floor is what holds the line, it names the running job that holds the most. Pure. */
export function memoryLines(tickets, free, floor, limit, now, first = null, procs = null) {
  if (free === null || !floor) return [];
  const running = tickets.filter((t) => t.state === 'running');
  const full = limit - enginesOf(running) <= keptFor(first, tickets, limit);
  const could = tickets.filter((t) => t.state !== 'running' && !standsAside(first, t) && !(full && !isFirst(first, t)));   // held by nothing but places and memory
  const holding = could.length > 0 && enginesOf(running) < limit && memoryShort(running, free, floor, now, could.length - 1);
  const out = [`committed memory free: ${free.toFixed(1)} GB (floor ${floor} GB${memoryShort(running, free, floor, now) ? ': new jobs are waiting for it, and the first in line gets it' : holding ? ': there is not room for all who wait' : ''})`];
  const sized = holding && procs ? running.map((t) => ({ t, gb: jobGB(procs, t.pid) })).filter((x) => x.gb !== null).sort((a, b) => b.gb - a.gb) : [];
  if (sized.length) out.push(`  the floor is holding ${could.length} waiting; the most is held by pid ${sized[0].t.pid}, ${sized[0].t.label}, session ${String(sized[0].t.session).slice(0, 8)}: ${sized[0].gb.toFixed(2)} GB (all running jobs together ${sized.reduce((n, x) => n + x.gb, 0).toFixed(2)} GB)`);
  return out;
}

function main(argv) {
  const opt = (n) => { const i = argv.indexOf(n); return i >= 0 ? argv[i + 1] : undefined; };
  const dir = opt('--dir');
  if (argv[0] === 'status') {
    const d = dirOf(dir), all = readTickets(d), floor = floorOf(), free = floor ? freeCommitGB(d) : null;
    const first = readFirst(d), procs = readProcs();
    if (procs) try { locked(d, () => noteBig(d, readTickets(d), procs)); } catch { /* the next look writes it */ }
    for (const l of statusLines(all, limitOf(), Date.now(), first, procs)) console.log(l);
    for (const l of memoryLines(all, free, floor, limitOf(), Date.now(), first, procs)) console.log(l);
    for (const l of mismatchLines(readTickets(d), procs, limitOf(), Date.now())) console.log(l);
    try { sweepBoxes(d, Date.now() - 86400000, all.filter((t) => t.state === 'running')); } catch { /* the next run asks again */ }   // a box from a start outside the launcher
    const crashed = recentCrashes(d);
    if (crashed.length) console.log(['crashes in the past day (newest last; exit 127 may only be a stop from outside):', ...crashed.map((l) => '  ' + l.slice(0, 200))].join('\n'));
    return 0;
  }
  if (argv[0] === 'first') {
    const d = dirOf(dir), name = argv[1];
    if (name === '--clear') { rmSync(firstFile(d), { force: true }); console.log('turnstile: nobody is named to go first'); return 0; }
    const minutes = Number(opt('--minutes') ?? 120);
    if (!name || name.startsWith('--') || !(minutes > 0)) { console.error('turnstile: first <session id, its start, or its ORB_SESSION name> [--reserve] [--minutes N] | first --clear'); return 2; }
    mkdirSync(d, { recursive: true });
    const first = { session: name, reserve: argv.includes('--reserve') || argv.includes('--only'), until: Date.now() + minutes * 60000 };
    writeFileSync(firstFile(d), JSON.stringify(first));
    console.log(`turnstile: ${name} goes first${first.reserve ? ', with one place kept for it,' : ''} until ${clock(first.until)}. Nothing running is stopped, and the other places stay open.`);
    if (argv.includes('--only')) console.log('turnstile: --only no longer shuts the others out; it is read as --reserve');
    const missing = nobodyNamed(first, readTickets(d));
    if (missing) console.log(missing);
    return 0;
  }
  if (argv[0] === 'wait') {
    const pid = Number(opt('--pid'));
    if (!Number.isInteger(pid) || pid <= 0) { console.error('turnstile: --pid <process id> of the job'); return 2; }
    try { return takePlaceSync({ pid, cls: opt('--class') || 'normal', session: opt('--session') || undefined, label: opt('--label') || '', memory: opt('--memory'), dir }) ? 0 : 1; }
    catch (e) { console.error(`godot-run: ${e.message}`); return 4; }
  }
  console.error('usage: node tools/machine/turnstile.mjs wait --pid <pid> --class gate|normal|short --session <id> --label <text> [--memory <GB>] | status | first <session> [--reserve] [--minutes N] | first --clear');
  return 2;
}
if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) process.exit(main(process.argv.slice(2)));
