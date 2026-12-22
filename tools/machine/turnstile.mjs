// The turnstile: a machine-wide limit on Godot jobs at once, with a waiting line (Tools, 2026-12-21; the EP's brief: seventeen ran at once and the critical gate starved). docs/tools/turnstile.md.
//   node tools/machine/turnstile.mjs wait --pid <pid> --class gate|normal|short --session <id> --label <text> [--dir <folder>]    waits for a place for the job of process <pid> (tools/godot-run.sh does this)
//   node tools/machine/turnstile.mjs status [--dir <folder>]                                                                     who is running and who is waiting
// A job holds its place for as long as its process lives: nothing has to be given back, and a dead process's ticket is removed by whoever looks next (the PID is checked; a file alone holds nothing).
// The line: gates first; then sessions under their share (limit / sessions with jobs) before sessions over it; then short jobs before normal ones (a normal one waiting 5 minutes counts as short, so
// short ones cannot keep it out); then who came first. A session over its share still gets a free place when nobody under theirs wants it.
// It fails OPEN: if anything here cannot be read or written, the job runs and says why. A broken turnstile must never stop a gate.
import { mkdirSync, readFileSync, readdirSync, renameSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { homedir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const HERE = dirname(fileURLToPath(import.meta.url));
export const CLASSES = ['gate', 'normal', 'short'];
export const AGE_MS = 5 * 60 * 1000;
const POLL_MS = 1000, STALE_LOCK_MS = 10000, SAY_AGAIN_MS = 5 * 60 * 1000;

export function limitOf(env = process.env) {
  const n = Number(env.ORB_TURNSTILE_LIMIT || JSON.parse(readFileSync(join(HERE, 'turnstile.json'), 'utf8')).limit);
  return Number.isInteger(n) && n > 0 ? n : 10;
}
export const dirOf = (given, env = process.env) => given || env.ORB_TURNSTILE_DIR || join(homedir(), '.orb-turnstile');
export const alive = (pid) => { try { process.kill(pid, 0); return true; } catch (e) { return e.code === 'EPERM'; } };

/** Who may run now, and the line behind them. `tickets`: live ones only. Returns { admit: [pid], line: [pid] } (line = those still waiting, first first). Pure. */
export function plan(tickets, limit, now) {
  const running = tickets.filter((t) => t.state === 'running');
  let free = Math.max(0, limit - running.length);
  const held = new Map();
  for (const t of running) held.set(t.session, (held.get(t.session) || 0) + 1);
  const share = Math.max(1, Math.ceil(limit / Math.max(1, new Set(tickets.map((t) => t.session)).size)));
  const rank = (t) => (t.class === 'gate' ? 0 : t.class === 'short' || now - t.arrived >= AGE_MS ? 1 : 2);
  const key = (t) => [t.class === 'gate' ? 0 : 1, (held.get(t.session) || 0) >= share ? 1 : 0, rank(t), t.arrived, t.pid];
  const before = (a, b) => { const x = key(a), y = key(b); for (let i = 0; i < x.length; i++) if (x[i] !== y[i]) return x[i] - y[i]; return 0; };
  const waiting = tickets.filter((t) => t.state !== 'running'), admit = [], line = [];
  while (waiting.length) {
    waiting.sort(before);
    const t = waiting.shift();
    if (free > 0) { free--; admit.push(t.pid); } else line.push(t.pid);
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
    locked(d, () => writeTicket(d, { pid, class: CLASSES.includes(cls) ? cls : 'normal', session, label, arrived: Date.now(), state: 'waiting' }));
    for (;;) {
      if (!alive(pid)) { rmSync(ticketPath(d, pid), { force: true }); return false; }
      const got = locked(d, () => {
        const all = readTickets(d), me = all.find((t) => t.pid === pid);
        if (!me) return { gone: true };
        const p = plan(all, limit, Date.now());
        if (p.admit.includes(pid)) { writeTicket(d, { ...me, state: 'running', started: Date.now() }); return { in: true }; }
        return { place: p.line.indexOf(pid) + 1, running: all.filter((t) => t.state === 'running').length, cls: me.class };
      });
      if (got.in) return true;
      if (got.gone) return true;   // someone cleared the folder: run
      if (Date.now() - said >= SAY_AGAIN_MS) { said = Date.now(); say(`godot-run: waiting for a place: ${ordinal(got.place)} in line (${got.running} of ${limit} running; class ${got.cls}). The time limit starts when the run does.`); }
      sleep(POLL_MS);
    }
  } catch (e) { say(`godot-run: the turnstile did not work (${e.message}): running without it`); return true; }
}

export function statusLines(tickets, limit, now) {
  const age = (t) => `${Math.round((now - t) / 1000)} s`;
  const row = (t, since) => `  ${String(t.pid).padStart(7)}  ${t.class.padEnd(6)}  ${String(t.session).slice(0, 8).padEnd(8)}  ${age(since).padStart(7)}  ${t.label}${t.class === 'short' && t.state === 'running' && now - t.started > 180000 ? '  (over 3 minutes: not short)' : ''}`;
  const running = tickets.filter((t) => t.state === 'running').sort((a, b) => a.started - b.started);
  const { admit, line } = plan(tickets, limit, now);
  const order = [...admit, ...line].map((p) => tickets.find((t) => t.pid === p));
  return [`Godot jobs: ${running.length} of ${limit} running, ${order.length} waiting`, ...(running.length ? ['running (pid, class, session, for, what):', ...running.map((t) => row(t, t.started))] : []), ...(order.length ? ['waiting, in order:', ...order.map((t) => row(t, t.arrived))] : [])];
}

function main(argv) {
  const opt = (n) => { const i = argv.indexOf(n); return i >= 0 ? argv[i + 1] : undefined; };
  const dir = opt('--dir');
  if (argv[0] === 'status') { for (const l of statusLines(readTickets(dirOf(dir)), limitOf(), Date.now())) console.log(l); return 0; }
  if (argv[0] === 'wait') {
    const pid = Number(opt('--pid'));
    if (!Number.isInteger(pid) || pid <= 0) { console.error('turnstile: --pid <process id> of the job'); return 2; }
    return takePlaceSync({ pid, cls: opt('--class') || 'normal', session: opt('--session') || undefined, label: opt('--label') || '', dir }) ? 0 : 1;
  }
  console.error('usage: node tools/machine/turnstile.mjs wait --pid <pid> --class gate|normal|short --session <id> --label <text> | status [--dir <folder>]');
  return 2;
}
if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) process.exit(main(process.argv.slice(2)));
