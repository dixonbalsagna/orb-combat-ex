// The turnstile: a machine-wide limit on Godot jobs at once, with a waiting line (Tools, 2026-12-21; the EP's brief: seventeen ran at once and the critical gate starved). docs/tools/turnstile.md.
//   node tools/machine/turnstile.mjs wait --pid <pid> --class gate|normal|short --session <id> --label <text> [--dir <folder>]    waits for a place for the job of process <pid> (tools/godot-run.sh does this)
//   node tools/machine/turnstile.mjs status [--dir <folder>]                                                                     who is running and who is waiting
//   node tools/machine/turnstile.mjs first <session> [--only] [--minutes N] [--dir <folder>] | first --clear                     one session goes ahead of everyone (--only: nobody else starts); ends by itself
// A job holds its place for as long as its process lives: nothing has to be given back, and a dead process's ticket is removed by whoever looks next (the PID is checked; a file alone holds nothing).
// The line: gates first; then sessions under their share (limit / sessions with jobs) before sessions over it; then short jobs before normal ones (a normal one waiting 5 minutes counts as short, so
// short ones cannot keep it out); then who came first. A session over its share still gets a free place when nobody under theirs wants it.
// Memory: while less committed memory is free than turnstile.json's minFreeCommitGB (Windows), a job waits even though a place is free, unless nothing of ours is running: one always goes.
// Short of memory the line's order counts too: the next free memory is for the first in line, and each one behind is let go only when there is room for everyone ahead of it as well (memory, not places,
// was the limit on 2026-12-22, and whoever looked at the right moment got in). One that has not looked at the line for 30 s is passed over, so it holds nobody.
// Scratch clones carry older copies of this file, which check memory without the line. They believe memory.json for 5 s, so the first in line, while it waits for memory, keeps writing a figure under the
// floor there, and they wait behind it (holdOlder; 2026-12-22). This file keeps its own reading in memory-real.json.
// Nobody waits for ever behind gates: after the session named first, a job that has waited 20 minutes goes in order of arrival, whatever its class or its session's share (2026-12-22: with memory for only
// a few jobs, normal and short ones sat 40 minutes). Only for tickets written by this rule (`rule`): an older copy orders the line without it, and two jobs must never each wait for the other.
// It fails OPEN: if anything here cannot be read or written, the job runs and says why. A broken turnstile must never stop a gate.
import { spawnSync } from 'node:child_process';
import { mkdirSync, readFileSync, readdirSync, renameSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { homedir } from 'node:os';
import { dirname, join, resolve, basename } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const HERE = dirname(fileURLToPath(import.meta.url));
export const CLASSES = ['gate', 'normal', 'short'];
export const AGE_MS = 5 * 60 * 1000;
export const YOUNG_MS = 30000, JOB_GB = 1;   // a job this new has not taken its memory yet: it is counted as this much
export const HELD_UNDER_GB = 0.5;   // how far under the floor the figure shown to older copies is
export const STARVE_MS = 20 * 60 * 1000, RULE = 2;   // waited this long: by arrival; RULE is written into a ticket by this version
export const UNSEEN_MS = 30000, SEEN_EVERY_MS = 5000;   // a waiting job writes down that it is still looking; one that has stopped reserves nothing
const MEMORY_AGE_MS = 5000, MEMORY_OLD_MS = 60000;
const POLL_MS = 1000, STALE_LOCK_MS = 10000, SAY_AGAIN_MS = 5 * 60 * 1000;

export function limitOf(env = process.env) {
  const n = Number(env.ORB_TURNSTILE_LIMIT || JSON.parse(readFileSync(join(HERE, 'turnstile.json'), 'utf8')).limit);
  return Number.isInteger(n) && n > 0 ? n : 10;
}
export function floorOf(env = process.env) {
  const n = Number(env.ORB_TURNSTILE_MIN_FREE_GB || JSON.parse(readFileSync(join(HERE, 'turnstile.json'), 'utf8')).minFreeCommitGB);
  return Number.isFinite(n) && n > 0 ? n : 0;
}
/** Free committed memory in GB (what Windows can still promise, not free RAM), or null where it cannot be read. Read at most every 5 s and shared through the folder: a read costs about half a second. */
export function freeCommitGB(dir, env = process.env, now = Date.now()) {
  if (env.ORB_FREE_COMMIT_GB) return Number(env.ORB_FREE_COMMIT_GB);   // the self-test
  if (env.ORB_FREE_COMMIT_FILE) return Number(readFileSync(env.ORB_FREE_COMMIT_FILE, 'utf8'));   // the self-test: a figure it can change while jobs wait
  if (process.platform !== 'win32') return null;
  const file = join(dir, 'memory-real-2.json');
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
/** Is memory too short for this job? `running`: the running tickets; `ahead`: how many waiting jobs are before this one in the line, each of which keeps room for itself. With nothing running the first
 *  in line goes, whatever the memory: the line never stops. Pure. */
export function memoryShort(running, free, floor, now, ahead = 0) {
  if (!floor || free === null || (!running.length && !ahead)) return false;
  return free - JOB_GB * (running.filter((t) => now - t.started < YOUNG_MS).length + ahead) < floor;
}
const OLDER_READS = ['memory.json', 'memory-real.json'];   // where each earlier version looks for the free memory
/** Only the first in line calls this, while it waits for memory: see the note at the top. It goes stale by itself within 5 s of the last call. */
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
/** The session named to go first, or null. One past its time is removed, so a forgotten one ends by itself. */
export function readFirst(dir, now = Date.now()) {
  let f = null;
  try { f = JSON.parse(readFileSync(firstFile(dir), 'utf8')); } catch { return null; }
  if (f && typeof f.session === 'string' && f.session && f.until > now) return f;
  rmSync(firstFile(dir), { force: true });
  return null;
}
const clock = (ms) => new Date(ms).toTimeString().slice(0, 5);

/** Who may run now, and the line behind them. `tickets`: live ones only. Returns { admit: [pid], line: [pid] } (line = those still waiting, first first). Pure. */
export function plan(tickets, limit, now, first = null) {
  const running = tickets.filter((t) => t.state === 'running');
  let free = Math.max(0, limit - running.length);
  const held = new Map();
  for (const t of running) held.set(t.session, (held.get(t.session) || 0) + 1);
  const share = Math.max(1, Math.ceil(limit / Math.max(1, new Set(tickets.map((t) => t.session)).size)));
  const rank = (t) => (t.class === 'gate' ? 0 : t.class === 'short' || now - t.arrived >= AGE_MS ? 1 : 2);
  const starved = (t) => t.rule >= RULE && now - t.arrived >= STARVE_MS;
  const key = (t) => [isFirst(first, t) ? 0 : 1, ...(starved(t) ? [0, 0, 0, 0] : [1, t.class === 'gate' ? 0 : 1, (held.get(t.session) || 0) >= share ? 1 : 0, rank(t)]), t.arrived, t.pid];
  const before = (a, b) => { const x = key(a), y = key(b); for (let i = 0; i < x.length; i++) if (x[i] !== y[i]) return x[i] - y[i]; return 0; };
  const waiting = tickets.filter((t) => t.state !== 'running'), admit = [], line = [];
  while (waiting.length) {
    waiting.sort(before);
    const t = waiting.shift();
    if (free > 0 && !(first?.only && !isFirst(first, t))) { free--; admit.push(t.pid); } else line.push(t.pid);
    held.set(t.session, (held.get(t.session) || 0) + 1);
  }
  return { admit, line };
}

const ticketPath = (dir, pid) => join(dir, `${pid}.json`);
function writeTicket(dir, t) { const tmp = join(dir, `.${t.pid}.tmp`); writeFileSync(tmp, JSON.stringify(t)); renameSync(tmp, ticketPath(dir, t.pid)); }
/** The live tickets; a dead process's ticket is removed. */
export function readTickets(dir) {
  const out = [];
  let names = [];
  try { names = readdirSync(dir); } catch { return out; }
  for (const f of names) {
    if (!/^\d+\.json$/.test(f)) continue;
    let t = null;
    try { t = JSON.parse(readFileSync(join(dir, f), 'utf8')); } catch { continue; }
    if (t && Number.isInteger(t.pid) && alive(t.pid)) out.push(t);
    else rmSync(join(dir, f), { force: true });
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
    try { return fn(); } finally { rmSync(lock, { recursive: true, force: true }); }
  }
  throw new Error('the turnstile lock stayed taken');
}
function sleep(ms) { Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, ms); }
const ordinal = (n) => `${n}${n % 100 >= 11 && n % 100 <= 13 ? 'th' : ['th', 'st', 'nd', 'rd'][n % 10] || 'th'}`;

/** Wait for a place for process `pid`. Returns true when it has one, false when that process died while waiting. */
export function takePlaceSync({ pid = process.pid, cls = 'normal', session = process.env.CLAUDE_CODE_SESSION_ID || 'shell', label = '', dir, say = (s) => process.stderr.write(s + '\n') } = {}) {
  const d = dirOf(dir), limit = limitOf();
  let said = 0;
  try {
    mkdirSync(d, { recursive: true });
    locked(d, () => writeTicket(d, { pid, class: CLASSES.includes(cls) ? cls : 'normal', session, label, arrived: Date.now(), state: 'waiting', rule: RULE }));
    for (;;) {
      if (!alive(pid)) { rmSync(ticketPath(d, pid), { force: true }); return false; }
      const got = locked(d, () => {
        const all = readTickets(d), me = all.find((t) => t.pid === pid);
        if (!me) return { gone: true };
        if (!me.seen || Date.now() - me.seen >= SEEN_EVERY_MS) { me.seen = Date.now(); try { writeTicket(d, me); } catch { /* written next time: not worth running unqueued for */ } }
        const first = readFirst(d), p = plan(all, limit, Date.now(), first);
        if (p.admit.includes(pid)) {
          const running = all.filter((t) => t.state === 'running'), floor = floorOf(), ahead = aheadOf(all, p.admit, pid, Date.now()), free = floor && (running.length || ahead) ? freeCommitGB(d) : null;
          const tight = memoryShort(running, free, floor, Date.now(), ahead);
          if (tight && !ahead) holdOlder(d, free, floor);
          if (tight) return { short: `${free.toFixed(1)} GB of committed memory free, floor ${floor} GB (${running.length} running)${ahead ? `; ${ahead} ahead of you in line for it` : ''}` };
          writeTicket(d, { ...me, state: 'running', started: Date.now() });
          return { in: true };
        }
        return { place: p.line.indexOf(pid) + 1, running: all.filter((t) => t.state === 'running').length, cls: me.class, held: first?.only && !isFirst(first, me) ? ` Only ${first.session} may start until ${clock(first.until)}.` : '' };
      });
      if (got.in) return true;
      if (got.gone) return true;   // someone cleared the folder: run
      if (Date.now() - said >= SAY_AGAIN_MS) { said = Date.now(); say(got.short ? `godot-run: waiting for memory: ${got.short}. The time limit starts when the run does.` : `godot-run: waiting for a place: ${ordinal(got.place)} in line (${got.running} of ${limit} running; class ${got.cls}).${got.held} The time limit starts when the run does.`); }
      sleep(POLL_MS);
    }
  } catch (e) { say(`godot-run: the turnstile did not work (${e.message}): running without it`); return true; }
}

/** One place for this whole process, taken before its first engine run, for a tool that starts the engine without tools/godot-run.sh. The place is its own until it ends. As the launcher does: not on CI, not
 *  with ORB_TURNSTILE=0, and not when a parent already holds a place; a child that asks then does not queue behind its own parent. Returns true when it took one now. */
export function holdPlace(o = {}, env = process.env) {
  if (env.CI || env.GITHUB_ACTIONS || env.ORB_TURNSTILE === '0' || env.ORB_TURNSTILE_HELD) return false;
  const got = takePlaceSync({ label: basename(process.argv[1] || 'a tool'), session: env.ORB_SESSION || env.CLAUDE_CODE_SESSION_ID || 'shell', ...o });
  env.ORB_TURNSTILE_HELD = '1';
  return got;
}

/** The last crashes the launcher wrote down (tools/godot-run.sh), those of the past day, newest last. */
export function recentCrashes(dir, now = Date.now(), n = 3) {
  let lines = [];
  try { lines = readFileSync(join(dir, 'crashes.log'), 'utf8').split('\n').filter(Boolean); } catch { return []; }
  return lines.filter((l) => now - Date.parse(l.slice(0, 19).replace(' ', 'T')) < 86400000).slice(-n);
}

export function statusLines(tickets, limit, now, first = null) {
  const age = (t) => `${Math.round((now - t) / 1000)} s`;
  const row = (t, since) => `  ${String(t.pid).padStart(7)}  ${t.class.padEnd(6)}  ${String(t.session).slice(0, 8).padEnd(8)}  ${age(since).padStart(7)}  ${t.label}${t.class === 'short' && t.state === 'running' && now - t.started > 180000 ? '  (over 3 minutes: not short)' : ''}`;
  const running = tickets.filter((t) => t.state === 'running').sort((a, b) => a.started - b.started);
  const { admit, line } = plan(tickets, limit, now, first);
  const order = [...admit, ...line].map((p) => tickets.find((t) => t.pid === p));
  const named = first ? [`goes first: ${first.session}${first.only ? ', and nobody else starts' : ''}, until ${clock(first.until)}`] : [];
  return [`Godot jobs: ${running.length} of ${limit} running, ${order.length} waiting`, ...named, ...(running.length ? ['running (pid, class, session, for, what):', ...running.map((t) => row(t, t.started))] : []), ...(order.length ? ['waiting, in order:', ...order.map((t) => row(t, t.arrived))] : [])];
}

function main(argv) {
  const opt = (n) => { const i = argv.indexOf(n); return i >= 0 ? argv[i + 1] : undefined; };
  const dir = opt('--dir');
  if (argv[0] === 'status') {
    const d = dirOf(dir), all = readTickets(d), floor = floorOf(), free = floor ? freeCommitGB(d) : null;
    for (const l of statusLines(all, limitOf(), Date.now(), readFirst(d))) console.log(l);
    if (free !== null) console.log(`committed memory free: ${free.toFixed(1)} GB (floor ${floor} GB${memoryShort(all.filter((t) => t.state === 'running'), free, floor, Date.now()) ? ': new jobs are waiting for it, and the first in line gets it' : ''})`);
    const crashed = recentCrashes(d);
    if (crashed.length) console.log(['crashes in the past day (newest last; exit 127 may only be a stop from outside):', ...crashed.map((l) => '  ' + l.slice(0, 200))].join('\n'));
    return 0;
  }
  if (argv[0] === 'first') {
    const d = dirOf(dir), name = argv[1];
    if (name === '--clear') { rmSync(firstFile(d), { force: true }); console.log('turnstile: nobody is named to go first'); return 0; }
    const minutes = Number(opt('--minutes') ?? 120);
    if (!name || name.startsWith('--') || !(minutes > 0)) { console.error('turnstile: first <session id, its start, or its ORB_SESSION name> [--only] [--minutes N] | first --clear'); return 2; }
    mkdirSync(d, { recursive: true });
    const first = { session: name, only: argv.includes('--only'), until: Date.now() + minutes * 60000 };
    writeFileSync(firstFile(d), JSON.stringify(first));
    console.log(`turnstile: ${name} goes first${first.only ? ', and nobody else starts,' : ''} until ${clock(first.until)}. Nothing running is stopped.`);
    return 0;
  }
  if (argv[0] === 'wait') {
    const pid = Number(opt('--pid'));
    if (!Number.isInteger(pid) || pid <= 0) { console.error('turnstile: --pid <process id> of the job'); return 2; }
    return takePlaceSync({ pid, cls: opt('--class') || 'normal', session: opt('--session') || undefined, label: opt('--label') || '', dir }) ? 0 : 1;
  }
  console.error('usage: node tools/machine/turnstile.mjs wait --pid <pid> --class gate|normal|short --session <id> --label <text> | status | first <session> [--only] [--minutes N] | first --clear');
  return 2;
}
if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) process.exit(main(process.argv.slice(2)));
