// The guarded window launcher (Tools, 2026-12-21; Orb's decision of the same day; docs/tools/window-launcher.md). The ONE way a session opens a Godot window on Orb's PC, for picture and clip
// capture and native frame benches only. Checks stay headless.
//
//   node tools/machine/window-guard.mjs [--limit 120] [--proof <file.json>] [--no-window-expected] -- <what godot-run.sh takes, e.g. --path . --script res://tools/flash/flash_worst.gd -- --only=clash --capture=<dir>>
//   node tools/machine/window-guard.mjs --status        who holds the machine-wide lock
//   node tools/machine/window-guard.mjs --preflight     only the idle check (the card and the foreground), no window
//   node tools/machine/window-guard.mjs --self-test
//
// What it does, in order, and refuses at the first that fails:
//   1 only a script or a program that tools/machine/window-allow.json names (a capture or a bench tool); ORB_RUN_DATA must be set (a scratch data folder, never Orb's game data) and the run goes through
//     tools/godot-run.sh (--window, which only this tool may pass: it holds a nonce the launcher checks);
//     before the lock it waits its turn in the queue (turnstile.mjs; only a reservation holds a window job back), so a waiting one holds nothing;
//   2 ONE window at a time across the whole PC: a lock directory (mkdir is atomic) with the holder, its time limit and a nonce; a stale one (dead holder, or past its limit and a minute) is taken over;
//   3 the PC is idle: the card's 3D engine under a few percent for the other programs over three samples, and nothing covering a whole monitor in front (a game); else it does not start (exit 76 or 77);
//   4 the program starts on a HIDDEN DESKTOP of this session (window-probe.ps1): never drawn to a screen, never able to take focus or input, below-normal priority, in a job object that ends it with this
//     tool; it is also placed off every screen (--position). Past its time limit it is ended; so it is if Orb starts something (the card busy with another program for two samples, or a program in
//     front covering a monitor);
//   5 the proof (judge): nothing of the program was ever the foreground window (the OS's own event, every change recorded), no window of it on the desktop Orb sees, the foreground window before
//     and after, its windows seen on the hidden desktop (it did draw), its priority; written to the proof file. A failed proof is exit 5 and a finding, whatever the program's own exit.
// Exit: the program's own code when the proof holds (124: the time limit), 2 refused, 5 proof failed, 75 another window run holds the lock, 76 the card is busy, 77 a program is full screen.
import { spawnSync } from 'node:child_process';
import { existsSync, lstatSync, mkdirSync, mkdtempSync, readFileSync, realpathSync, rmSync, writeFileSync } from 'node:fs';
import { homedir, platform, tmpdir, userInfo } from 'node:os';
import { basename, dirname, extname, isAbsolute, join, relative, resolve, sep } from 'node:path';
import { randomBytes } from 'node:crypto';
import { holdPlace } from './turnstile.mjs';

const here = import.meta.dirname;
const repo = resolve(here, '..', '..');
export const DEFAULTS = { limitS: 120, maxLimitS: 900, idleGpuPct: 20, stopGpuPct: 50, graceS: 60 };

/** The machine-wide lock's folder: the same for every session of this user, whatever each one's temp or data folders were moved to. */
export const lockDir = (env = process.env) => env.ORB_WINDOW_LOCK_DIR || join(userInfo().homedir || homedir(), '.orb-window-lock');

const alive = (pid) => { try { process.kill(pid, 0); return true; } catch (e) { return e.code === 'EPERM'; } };

/** Takes the lock, or says who holds it. A holder that is dead, or past its time limit and a minute, is taken over. `isAlive` and `now` are for the self-test. */
export function acquire(dir, owner, { isAlive = alive, now = Date.now() } = {}) {
  for (let attempt = 0; attempt < 3; attempt++) {
    try { mkdirSync(dir); writeFileSync(join(dir, 'owner.json'), JSON.stringify(owner, null, 2) + '\n'); return { ok: true }; }
    catch (e) {
      if (e.code !== 'EEXIST') return { ok: false, error: e.message };
      let h = null;
      try { h = JSON.parse(readFileSync(join(dir, 'owner.json'), 'utf8')); } catch { /* an owner file not written yet or torn: judged below */ }
      const stale = !h || !isAlive(h.pid) || now > h.startedMs + (h.limitS + DEFAULTS.graceS) * 1000;
      if (!stale) return { ok: false, holder: h };
      rmSync(dir, { recursive: true, force: true });   // literal: the lock folder only
    }
  }
  return { ok: false, error: 'the lock could not be taken' };
}
export function release(dir, nonce) {
  try { const h = JSON.parse(readFileSync(join(dir, 'owner.json'), 'utf8')); if (h.nonce === nonce) rmSync(dir, { recursive: true, force: true }); } catch { /* already gone */ }
}

const realPath = (p) => { try { return realpathSync.native(p); } catch { return null; } };
const within = (child, root) => { const r = relative(root, child); return !!r && r !== '..' && !r.startsWith('..' + sep) && !isAbsolute(r); };

/** Whether godot-run.sh would have this run take a turn: the engine or a built program, not a stand-in engine unless ORB_TURNSTILE=1. CI, ORB_TURNSTILE=0 and a parent that holds a place are holdPlace's. Pure. */
export function takesTurn(godotArgs, env = process.env) {
  const exe = env.ORB_GODOT_EXE || env.GODOT || '';
  return env.ORB_TURNSTILE === '1' || godotArgs.includes('--program') || !exe || /godot/i.test(basename(exe));
}
/** The turn first, the lock second (2026-12-27): the run used to queue inside godot-run.sh while it held the one-window lock, so under a reservation another session's waiting window job kept the named
 *  one out, and both waited. It waits for one of the places like any run (2026-12-28: a window run was a run over the limit), but never for memory; while it waits it holds no lock. */
function waitTurn(godotArgs) {
  const i = godotArgs.findIndex((a) => a === '--script' || a === '-s');
  const what = i >= 0 ? String(godotArgs[i + 1]).split('/').pop() : 'a built program';
  const kept = ['ORB_TURNSTILE_MIN_FREE_GB'].map((k) => [k, process.env[k]]);
  process.env.ORB_TURNSTILE_MIN_FREE_GB = '0';
  try { holdPlace({ cls: 'gate', label: `${what} (window)` }); }   // the place is this process's until it ends; godot-run.sh sees it is held and does not queue again
  finally { for (const [k, v] of kept) { if (v === undefined) delete process.env[k]; else process.env[k] = v; } }
}

/** Why a movie may not be written to `file` (null: it may). It must be a new or plain .avi or .png inside the caller's scratch: ORB_RUN_DATA, ORB_SCRATCH or this session's scratchpad, each
 *  under the temp folder, with links resolved. The engine writes wherever it is told, so this is what keeps a movie out of the repo, the homework folder and anyone's own files. */
export function movieProblem(file, env = process.env, temp = tmpdir()) {
  if (!file || file.startsWith('-')) return '--write-movie names its file: --write-movie <file>.avi';
  if (!isAbsolute(file) || (platform() === 'win32' && !/^[A-Za-z]:[\\/]/.test(file))) return `--write-movie takes the file's full path${platform() === 'win32' ? ' (C:/...)' : ''}: ${file}`;
  if (!['.avi', '.png'].includes(extname(file).toLowerCase())) return `--write-movie writes .avi or .png (the engine would open a window and write no movie): ${file}`;
  const parent = realPath(dirname(resolve(file)));
  if (!parent) return `the movie's folder does not exist: ${dirname(file)}`;
  const full = join(parent, basename(file));
  try { if (lstatSync(full).isSymbolicLink()) return `the movie's file is a link: ${file}`; } catch { /* not there yet */ }
  const t = realPath(temp);
  if (t && within(full, t)) {
    for (const v of [env.ORB_RUN_DATA, env.ORB_SCRATCH]) { const root = v && realPath(v); if (root && within(root, t) && within(full, root)) return null; }
    const at = relative(join(t, 'claude'), full).split(sep);   // <project>/<session>/scratchpad/...
    if (env.CLAUDE_CODE_SESSION_ID && at.length > 3 && at[1] === env.CLAUDE_CODE_SESSION_ID && at[2] === 'scratchpad') return null;
  }
  return `the movie goes inside your own scratch (ORB_RUN_DATA, ORB_SCRATCH or your session's scratchpad, under the temp folder): ${file}`;
}

/** Which runs may open a window: the allowlist's scripts (which must carry their marker argument), or a built program with a bench flag (after "--") or a movie (before it). Returns problems ([] when allowed). */
export function plan(argv, allow, env = process.env) {
  const problems = [];
  const dd = argv.indexOf('--');
  const own = dd < 0 ? argv : argv.slice(0, dd), user = dd < 0 ? [] : argv.slice(dd + 1);
  const bad = own.find((a) => ['--headless', '--window', '--fresh', '--display-driver', '--editor', '-e', '--export-release', '--export-debug', '--export-pack', '--import', '--path-less'].includes(a));
  if (bad) problems.push(`${bad} is not for a window run`);
  const si = own.findIndex((a) => a === '--script' || a === '-s');
  const pi = own.indexOf('--program');
  if (si >= 0) {
    const script = own[si + 1];
    const rule = (allow.scripts || {})[script];
    if (!rule) problems.push(`${script} is not a capture or bench tool in tools/machine/window-allow.json (checks stay headless)`);
    else if (rule.needs && !user.some((a) => a === rule.needs || a.startsWith(rule.needs + '=') || a.startsWith(rule.needs))) problems.push(`${script} opens a window only with ${rule.needs}`);
  } else if (pi >= 0) {
    // --write-movie is the engine's own, so it counts only before "--" or "++": after it the engine never sees the word, and the window would open with no movie
    const end = argv.findIndex((a) => a === '--' || a === '++');
    const engine = end < 0 ? argv : argv.slice(0, end);
    const flag = allow.programMovieFlag;
    const movies = flag ? engine.flatMap((a, i) => (a === flag || a.startsWith(flag + '=') ? [{ a, file: engine[i + 1] }] : [])) : [];
    if (movies.length > 1) problems.push(`${flag} is named once`);
    for (const m of movies) {
      const why = m.a !== flag ? `the engine does not take ${flag}=<file>: ${flag} <file>` : movieProblem(m.file, env);
      if (why) problems.push(why);
    }
    const bench = user.some((a) => (allow.programFlags || []).some((f) => a === f || a.startsWith(f + '=')));
    if (!movies.length && !bench) problems.push(`a built program opens a window only with ${(allow.programFlags || []).join(', ')} after "--", or ${flag} <file> before it`);
  } else problems.push('a window run names a --script of window-allow.json, or a --program with a bench or movie flag');
  return problems;
}

/** RL-469 (d): a capture reading names its tier (Low or High); the renderer is what the run asked for; the adapter is what the program's own log said it used. */
export function tierProblem(own, godotArgs) {
  const dd = godotArgs.indexOf('--');
  const isCapture = dd >= 0 && godotArgs.slice(dd + 1).some((a) => a === '--capture' || a.startsWith('--capture='));
  if (!isCapture) return [];
  const i = own.indexOf('--tier');
  const v = i >= 0 ? String(own[i + 1] || '').toLowerCase() : '';
  return /^(low|high)$/.test(v) ? [] : ['a capture reading names the tier it is taken at: --tier low or --tier high (Legal RL-469 (d))'];
}
export function rendererOf(godotArgs) {
  const at = (n) => { const i = godotArgs.indexOf(n); return i >= 0 ? godotArgs[i + 1] : null; };
  return { method: at('--rendering-method') || 'the project default', driver: at('--rendering-driver') || 'the default' };
}
export function adapterOf(logText) {
  const m = /Using Device:\s*([^\r\n]+)/.exec(logText || '');
  return m ? m[1].trim() : null;
}
/** Which ends of a run are "the machine got busy": no reading (RL-469 (a)). */
export const BUSY_REASONS = ['gpu-busy', 'foreground-fullscreen'];
/** The reasons the guard stopped because it could not prove the window stays off every screen (RL-469 (f)). */
export const UNPROVEN_REASONS = ['visible-window', 'took-focus', 'cannot-prove-focus'];

/** Is the PC idle enough to start? gpu: the other programs' 3D use (percent, the highest of the samples); fg: the foreground window of window-probe.ps1. */
export function idleDecision({ gpuMax, fg }, o = {}) {
  const gpuLimit = o.idleGpuPct ?? DEFAULTS.idleGpuPct;
  if (fg && fg.coversMonitor) return { ok: false, code: 77, why: `a program is full screen in front: Orb may be playing` };
  if (typeof gpuMax === 'number' && gpuMax > gpuLimit) return { ok: false, code: 76, why: `the card is busy (${gpuMax.toFixed(1)}% on its 3D engine, over ${gpuLimit}%): Orb may be playing` };
  return { ok: true };
}

const rectsMeet = (a, b) => a[0] < b.x + b.w && a[2] > b.x && a[1] < b.y + b.h && a[3] > b.y;
/** The proof's rules over window-probe.ps1's RESULT. Pure. `expectWindow`: the program must have drawn a window (on the hidden desktop). */
export function judge(r, { expectWindow = true } = {}) {
  const f = [];
  if (!r) return { pass: false, findings: ['no result from window-probe.ps1'] };
  if (UNPROVEN_REASONS.includes(r.reason)) f.push(`STOPPED: the guard could not prove the window stays off every screen (${r.reason}${r.error ? ': ' + r.error : ''}); this run is no reading (Legal RL-469 (f))`);
  else if (!r.ok) f.push(`the run did not complete as asked: ${r.reason}${r.error ? ' (' + r.error + ')' : ''}${r.fgFullscreen ? ' (another program went full screen)' : ''}${BUSY_REASONS.includes(r.reason) ? ': the machine got busy, so this run is no reading (Legal RL-469 (a))' : ''}`);
  if ((r.foregroundOnProgram ?? 1) !== 0) f.push(`a window of the program became the foreground window ${r.foregroundOnProgram} time(s): it took focus`);
  if ((r.windowsOnVisibleDesktop || []).length) f.push(`${r.windowsOnVisibleDesktop.length} window(s) of the program were on the desktop Orb sees`);
  const hid = r.windowsOnHiddenDesktop || [];
  if (expectWindow && !hid.length) f.push('no window of the program was seen on the hidden desktop: the proof that it drew a window is missing');
  const mons = r.monitors || [];
  const big = hid.filter((w) => (w.rect[2] - w.rect[0]) * (w.rect[3] - w.rect[1]) > 10000);   // the program's own window, not the small helper windows every program has
  const showing = big.filter((w) => mons.some((m) => rectsMeet(w.rect, m)));
  // on a hidden desktop a rectangle over a monitor shows nothing; it is reported so the placement (off every screen) is visible too
  const placement = hid.length ? (showing.length ? `the program's window rectangle lies over a monitor's bounds (--position was not kept on the hidden desktop; nothing is drawn there)` : `every window rectangle is off every monitor`) : 'no window seen';
  if (!/BelowNormal/i.test(String(r.priority || ''))) f.push(`the program's priority was ${r.priority || 'unknown'}, not BelowNormal`);
  const same = r.before && r.after && r.before.hwnd === r.after.hwnd;
  return { pass: f.length === 0, findings: f, notes: { foregroundBeforeAfterSame: !!same, placement, foregroundChanges: (r.foregroundEvents || []).length } };
}

/** What the proof file keeps about the window in front: whether it changed, and each change as the time, pid, start time and why it was or was not judged ours (EP, 2027-01-01: a stopped run must be explainable).
 *  A name only for a process of ours: what else Orb has open is not recorded. Never a title, a handle or a place. Pure. */
export function keptOfFront(pre, res) {
  const preflight = { gpuMax: pre.gpuMax };
  if (!res) return { preflight, result: res };
  const { before, after, foregroundEvents, fgFullscreen, ...result } = res;
  return { preflight, result: { ...result, foregroundChanged: !(before && after && before.hwnd === after.hwnd) || (foregroundEvents || []).length > 0,
    events: (foregroundEvents || []).map((e) => ({ ms: e.ms, pid: e.pid, started: e.started || '', program: e.ours ? e.program || 'unknown' : 'another program', why: e.why || '' })) } };
}

function ps(sub, extra = [], timeoutMs = 120000) {
  const r = spawnSync('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', join(here, 'window-probe.ps1'), sub, ...extra], { encoding: 'utf8', timeout: timeoutMs, windowsHide: true, maxBuffer: 64 * 1024 * 1024 });
  return r;
}
const j = (r) => { try { return JSON.parse(r.stdout.trim().split('\n').pop()); } catch { return null; } };

function preflight(o) {
  let gpuMax = 0;
  for (let i = 0; i < 3; i++) { const g = j(ps('gpu')); if (g && typeof g.total === 'number') gpuMax = Math.max(gpuMax, g.total); }
  return { gpuMax, fg: j(ps('foreground')), decision: null };
}

function main(argv) {
  const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
  if (argv.includes('--status')) { try { console.log(readFileSync(join(lockDir(), 'owner.json'), 'utf8')); } catch { console.log('no window run holds the lock'); } return 0; }
  if (platform() !== 'win32') { console.error('window-guard: Windows only for now (a hidden desktop is a Windows object); on a runner use the virtual display'); return 2; }
  if (argv.includes('--preflight')) { const p = preflight(); const d = idleDecision(p); console.log(JSON.stringify({ ...p, decision: d })); return d.ok ? 0 : d.code; }
  const dd = argv.indexOf('--');
  if (dd < 0) { console.error('usage: node tools/machine/window-guard.mjs [--limit 120] [--proof f.json] -- <godot-run.sh arguments>'); return 2; }
  const own = argv.slice(0, dd), godotArgs = argv.slice(dd + 1);
  const limitS = Math.min(DEFAULTS.maxLimitS, Math.max(5, Number(opt('--limit', DEFAULTS.limitS)) || DEFAULTS.limitS));
  const allow = JSON.parse(readFileSync(join(here, 'window-allow.json'), 'utf8'));
  const problems = [...plan(godotArgs, allow), ...tierProblem(own, godotArgs)];
  if (!process.env.ORB_RUN_DATA) problems.push('ORB_RUN_DATA is not set: a window run needs its own scratch data folder (never Orb\'s game data)');
  if (problems.length) { for (const p of problems) console.error(`window-guard REFUSED: ${p}`); return 2; }

  if (takesTurn(godotArgs)) waitTurn(godotArgs);
  const dir = lockDir();
  const nonce = randomBytes(8).toString('hex');
  const owner = { pid: process.pid, nonce, session: process.env.CLAUDE_CODE_SESSION_ID || process.env.MERIDIAN_SESSION || 'unknown', startedMs: Date.now(), startedAt: new Date().toISOString(), limitS, args: godotArgs.join(' ').slice(0, 300) };
  const got = acquire(dir, owner);
  if (!got.ok) {
    if (got.holder) console.error(`window-guard: another window run holds the lock (session ${got.holder.session}, started ${got.holder.startedAt}, limit ${got.holder.limitS} s): one window at a time on this PC. Try again later.`);
    else console.error(`window-guard: ${got.error}`);
    return 75;
  }
  const onStop = () => { release(dir, nonce); process.exit(143); };
  process.on('SIGINT', onStop); process.on('SIGTERM', onStop);
  const tmp = mkdtempSync(join(tmpdir(), 'orb-window-'));
  try {
    const pre = preflight();
    const d = idleDecision(pre);
    if (!d.ok) { console.error(`window-guard: not starting: ${d.why}`); return d.code; }
    const log = join(tmp, 'program.log');
    const bash = process.env.ORB_BASH || 'C:/Program Files/Git/bin/bash.exe';
    const specFile = join(tmp, 'spec.json');
    writeFileSync(specFile, JSON.stringify({
      exe: bash, args: ['-c', 'exec bash "$@" > "$ORB_WINDOW_LOG" 2>&1', 'bash', 'tools/godot-run.sh', '--window', '--time-limit', String(Math.max(5, limitS - 5)), ...godotArgs],
      cwd: repo, limitS, gpuStopPct: DEFAULTS.stopGpuPct,
    }));
    process.env.ORB_WINDOW_LOCK = dir; process.env.ORB_WINDOW_NONCE = nonce; process.env.ORB_WINDOW_LOG = log;
    console.log(`window-guard: starting on a hidden desktop (limit ${limitS} s; idle: card ${pre.gpuMax}%)`);
    const r = ps('run', ['-Spec', specFile], (limitS + 90) * 1000);   // the probe ends the program at the limit itself; this is only a backstop
    const line = (r.stdout || '').split('\n').find((l) => l.startsWith('RESULT '));
    let res = null;   // a line that does not parse is no result, so no reading; the line itself holds window titles and is never printed
    try { res = line ? JSON.parse(line.slice(7)) : null; } catch { console.error('window-guard: the result line from window-probe.ps1 did not parse'); }
    const verdict = judge(res, { expectWindow: !argv.includes('--no-window-expected') });
    const proofFile = opt('--proof', join(process.env.ORB_RUN_DATA, `window-proof-${new Date().toISOString().replace(/[:.]/g, '-')}.json`));
    mkdirSync(resolve(proofFile, '..'), { recursive: true });
    let tail = '', proofLog = []; try { tail = readFileSync(log, 'utf8').split('\n').slice(-12).join('\n'); proofLog = readFileSync(log, 'utf8').split('\n').filter((x) => !/leaked|^\s+at: |ObjectDB|still in use/.test(x)).slice(-60); } catch { /* none */ }
    const tierAt = opt('--tier', null);
    const record = { tier: tierAt ? tierAt.toLowerCase() : null, renderer: rendererOf(godotArgs), adapter: adapterOf(proofLog.join('\n')) };
    const noReading = !verdict.pass || !res || res.reason !== 'exited' || res.exitCode !== 0;
    // the proof as printed, saved WITH the proof file: a reading without it is void (RL-469 (a))
    const printed = [`window-guard: ${res ? res.reason : 'no result'}, program exit ${res ? res.exitCode : '?'}, ${res ? res.secs : '?'} s; proof ${verdict.pass ? 'HOLDS' : 'FAILED'}`];
    if (!verdict.pass) for (const x of verdict.findings) printed.push(`  finding: ${x}`);
    else printed.push(`  ${verdict.notes.placement}; the foreground window changed ${verdict.notes.foregroundChanges} time(s), none to the program; before and after ${verdict.notes.foregroundBeforeAfterSame ? 'the same window' : 'different (Orb\'s own change)'}`);
    printed.push(`  tier ${record.tier || '-'}, renderer ${record.renderer.method} / ${record.renderer.driver}, adapter ${record.adapter || 'not named in the log'}`);
    writeFileSync(proofFile, JSON.stringify({ when: owner.startedAt, args: godotArgs, limitS, record, ...keptOfFront(pre, res), verdict, noReading, printed, programLog: proofLog }, null, 2) + '\n');
    for (const l of printed) (l.startsWith('  finding') ? console.error : console.log)(l);
    console.log(`  proof saved: ${proofFile}`);
    if (tail) console.log(`  the program's last lines:\n${tail.split('\n').map((x) => '    ' + x).join('\n')}`);
    if (res && BUSY_REASONS.includes(res.reason)) return 78;
    if (!verdict.pass) return 5;
    if (res.reason === 'time-limit') return 124;
    return res.exitCode > 0 ? res.exitCode : 0;
  } finally {
    release(dir, nonce);
    rmSync(tmp, { recursive: true, force: true });
  }
}

if (process.argv[1] && resolve(process.argv[1]) === import.meta.filename) {
  if (process.argv.includes('--self-test')) import('./window-guard-selftest.mjs').then((t) => t.run()).then((c) => process.exit(c));   // not a top-level await: the self-test imports this file
  else process.exit(main(process.argv.slice(2)));
}
