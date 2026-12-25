// Windows' own record of a crash box from the engine or a built game: the System log, Application Popup, event 26 (2026-12-22: four boxes reached Orb's screen and no exit code saw them, so the
// launcher's crash list was empty at every one). After each run on a person's Windows PC the launcher asks for the boxes shown since the run began, and writes each new one to crashes.log with every
// run that was open at that moment, so the next has a name. The event names the program and no process id: two runs open at once are both listed.
//   node tools/machine/crash-boxes.mjs after --dir <turnstile folder> --seconds <run time> --label <run> --session <id> --rc <exit>     (tools/godot-run.sh)
//   --status of the turnstile looks back a day, so a box from a start outside the launcher is listed too.
// It only records, and closes no window (the EP, 2026-12-25): Windows names no process for a box, so none can be shown to be a launched run's, and the PC owner's own editor raises the same one.
// ORB_CRASH_BOX_XML=<file> gives the events from a file (the self-test). ORB_BOX_CHECK=0 turns the check off.
import { appendFileSync, existsSync, mkdirSync, readFileSync, statSync, writeFileSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { freemem } from 'node:os';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const OURS = /^(godot|orb-combat)/i;   // the engine our tools run, and a build of the game
const KEEP_RUNS = 2000;

/** The crash boxes in `wevtutil ... /f:xml` text: [{ id, at (ms), exe, code, address }]. Other programs' boxes are left out. Pure. */
export function parseBoxes(xml) {
  const out = [];
  for (const e of String(xml).split('</Event>')) {
    const at = Date.parse((/SystemTime=['"]([^'"]+)['"]/.exec(e)?.[1] || '').replace(/(\.\d{3})\d+/, '$1'));
    const id = Number(/<EventRecordID>(\d+)<\/EventRecordID>/.exec(e)?.[1]);
    const exe = /<Data Name=['"]Caption['"]>\s*([^<]*?) - [^<]*<\/Data>/.exec(e)?.[1] || '';
    if (!Number.isFinite(at) || !(id > 0) || !OURS.test(exe)) continue;
    const message = /<Data Name=['"]Message['"]>([^<]*)<\/Data>/.exec(e)?.[1] || '';
    out.push({ id, at, exe, code: /0x[0-9a-fA-F]{8}(?![0-9a-fA-F])/.exec(message)?.[0] || '?', address: /0x[0-9a-fA-F]{16}/.exec(message)?.[0] || '?' });
  }
  return out;
}

/** The boxes shown since `since` (ms). Empty where there is no such log, or it cannot be read. */
export function readBoxes(since, env = process.env) {
  if (env.ORB_BOX_CHECK === '0') return [];
  if (env.ORB_CRASH_BOX_XML) { try { return parseBoxes(readFileSync(env.ORB_CRASH_BOX_XML, 'utf8')).filter((b) => b.at >= since); } catch { return []; } }
  if (process.platform !== 'win32' || env.CI || env.GITHUB_ACTIONS) return [];
  const q = `*[System[Provider[@Name='Application Popup'] and (EventID=26) and TimeCreated[@SystemTime>='${new Date(since).toISOString()}']]]`;
  const r = spawnSync('wevtutil', ['qe', 'System', `/q:${q}`, '/f:xml'], { encoding: 'utf8', timeout: 8000, windowsHide: true });
  return r.status === 0 ? parseBoxes(r.stdout) : [];
}

const two = (n) => String(n).padStart(2, '0');
export const stamp = (ms) => { const d = new Date(ms); return `${d.getFullYear()}-${two(d.getMonth() + 1)}-${two(d.getDate())} ${two(d.getHours())}:${two(d.getMinutes())}:${two(d.getSeconds())}`; };

/** Which of these runs were open when the box was shown: finished ones that ran then or ended just before, and those still running. Pure. */
export function openAt(box, finished, running) {
  const from = (ms) => stamp(ms).slice(11);
  const list = finished.filter((r) => r.s <= box.at + 2000 && r.e >= box.at - 10000).map((r) => `${r.what} (session ${String(r.session).slice(0, 8)}, started ${from(r.s)}, exit ${r.rc})`);
  for (const t of running) if ((t.started || t.arrived) <= box.at + 2000) list.push(`${t.label} (session ${String(t.session).slice(0, 8)}, started ${from(t.started || t.arrived)}, still running)`);
  return list;
}

function readRuns(dir) {
  let lines = [];
  try { lines = readFileSync(join(dir, 'runs.log'), 'utf8').split('\n').filter(Boolean); } catch { return []; }
  return lines.map((l) => { try { return JSON.parse(l); } catch { return null; } }).filter((r) => r && r.s && r.e);
}

export function noteRun(dir, run) {
  const file = join(dir, 'runs.log');
  mkdirSync(dir, { recursive: true });
  appendFileSync(file, JSON.stringify(run) + '\n');
  if (statSync(file).size > 600000) writeFileSync(file, readFileSync(file, 'utf8').split('\n').filter(Boolean).slice(-KEEP_RUNS).join('\n') + '\n');
}

/** Write down every box since `since` that crashes.log does not hold yet; returns the lines written. */
export function sweep(dir, since, running = [], env = process.env, memory = '') {
  const boxes = readBoxes(since, env);
  if (!boxes.length) return [];
  const log = join(dir, 'crashes.log');
  const had = existsSync(log) ? readFileSync(log, 'utf8') : '';
  const fresh = boxes.filter((b) => !had.includes(`BOX record ${b.id} `));
  if (!fresh.length) return [];
  const finished = readRuns(dir);
  const lines = fresh.map((b) => {
    const open = openAt(b, finished, running);
    return `${stamp(b.at)}  BOX record ${b.id}  ${b.exe}  ${b.code} at ${b.address}  open then: ${open.length ? open.join('; ') : 'no launched run (a start outside tools/godot-run.sh)'}`.slice(0, 1800) + (memory ? `  (${memory})` : '');
  });
  mkdirSync(dir, { recursive: true });
  appendFileSync(log, lines.join('\n') + '\n');
  return lines;
}

async function main(argv) {
  const opt = (n) => { const i = argv.indexOf(n); return i >= 0 ? argv[i + 1] : undefined; };
  const dir = opt('--dir');
  if (argv[0] !== 'after' || !dir) { console.error('usage: node tools/machine/crash-boxes.mjs after --dir <folder> --seconds N --label <text> --session <id> --rc N'); return 2; }
  const now = Date.now(), since = now - (Number(opt('--seconds')) || 0) * 1000 - 2000;
  noteRun(resolve(dir), { s: since + 2000, e: now, what: opt('--label') || '?', session: opt('--session') || 'shell', rc: Number(opt('--rc')) });
  const { readTickets, freeCommitGB } = await import('./turnstile.mjs');
  const running = readTickets(resolve(dir)).filter((t) => t.state === 'running' && t.pid !== Number(opt('--pid')));
  const commit = freeCommitGB(resolve(dir));
  const memory = `when written down: ${(freemem() / 1073741824).toFixed(1)} GB of memory free${commit === null || commit === undefined ? '' : `, ${commit.toFixed(1)} GB commit free`}`;
  for (const line of sweep(resolve(dir), since, running, process.env, memory)) console.error(`godot-run: A WINDOWS CRASH BOX was shown while this run was open, and is written down in crashes.log: ${line}`);
  return 0;
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) main(process.argv.slice(2)).then((c) => process.exit(c));   // no top-level await: the turnstile, loaded by main, imports this file back
