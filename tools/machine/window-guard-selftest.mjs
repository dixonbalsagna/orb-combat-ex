// Self-test of tools/machine/window-guard.mjs, window-probe.ps1, window-allow.json and godot-run.sh --window (Tools, 2026-12-21). No Godot and no window: the Windows part starts only `cmd` on the hidden
// desktop (it has no window, and nothing it makes can reach a screen). Safe to run on Orb's PC at any time; on Linux (CI) only the pure part and the launcher's refusals run.
//   node tools/machine/window-guard.mjs --self-test
import { spawn, spawnSync } from 'node:child_process';
import { chmodSync, existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, symlinkSync, writeFileSync } from 'node:fs';
import { homedir, platform, tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { readTickets } from './turnstile.mjs';
import { acquire, release, takesTurn, plan, movieProblem, idleDecision, judge, keptOfFront, DEFAULTS, tierProblem, rendererOf, adapterOf, BUSY_REASONS, UNPROVEN_REASONS } from './window-guard.mjs';

const here = import.meta.dirname, repo = resolve(here, '..', '..');
let ran = 0, failed = 0;
const failedNames = [];
const check = (name, ok, extra) => { ran++; if (!ok) { failed++; failedNames.push(name); console.log(`  FAIL ${name}${extra ? ': ' + extra : ''}`); } };

export async function run() {
  const tmp = mkdtempSync(join(tmpdir(), 'orb-window-selftest-'));
  // Every case uses a queue of its own: the PC's real queue (other sessions' engines, reservations, the memory floor) may not change an answer.
  process.env.ORB_TURNSTILE_DIR = join(tmp, 'queue'); process.env.ORB_TURNSTILE_MIN_FREE_GB = '0'; process.env.ORB_TURNSTILE_LIMIT = '1';
  const allow = JSON.parse(readFileSync(join(here, 'window-allow.json'), 'utf8'));
  try {
    // the lock
    {
      const d = join(tmp, 'lock'), now = 1_000_000_000_000;
      const o = (pid, n) => ({ pid, nonce: n, session: 's', startedMs: now, startedAt: 'x', limitS: 60 });
      check('the first run takes the lock', acquire(d, o(1, 'a'), { isAlive: () => true, now }).ok);
      const second = acquire(d, o(2, 'b'), { isAlive: () => true, now: now + 1000 });
      check('a second run is refused and told who holds it (one window at a time)', !second.ok && second.holder && second.holder.nonce === 'a');
      release(d, 'wrong');
      check('a release with another nonce leaves the lock alone', existsSync(join(d, 'owner.json')));
      check('a holder that is dead is taken over', acquire(d, o(3, 'c'), { isAlive: () => false, now: now + 1000 }).ok && JSON.parse(readFileSync(join(d, 'owner.json'), 'utf8')).nonce === 'c');
      check('a holder past its limit and the grace is taken over even if its pid lives', acquire(d, o(4, 'd'), { isAlive: () => true, now: now + (60 + DEFAULTS.graceS + 1) * 1000 }).ok);
      check('a holder inside its limit is not taken over', !acquire(d, o(5, 'e'), { isAlive: () => true, now: now + (60 + DEFAULTS.graceS - 4) * 1000 }).ok);
      release(d, 'd');
      check('the owner releases it', !existsSync(d));
    }
    // what may open a window
    {
      const cap = ['--path', '.', '--script', 'res://tools/flash/flash_worst.gd', '--', '--only=clash', '--capture=out'];
      check('the capture tool with --capture is allowed', plan(cap, allow).length === 0);
      check('the same tool without --capture is refused', plan(cap.filter((a) => !a.startsWith('--capture')), allow).length === 1);
      check('another script is refused (checks stay headless)', plan(['--path', '.', '--script', 'res://sim/core/tools/parity.gd', '--', '--capture=x'], allow).some((p) => /not a capture or bench tool/.test(p)));
      check('--headless, --editor, an export and --fresh are refused', ['--headless', '--editor', '--export-release', '--fresh', '--window'].every((a) => plan([a, ...cap], allow).some((p) => p.includes(a))));
      check('a built program opens a window with --bench, and not with nothing', plan(['--program', 'x.exe', '--', '--bench'], allow).length === 0 && plan(['--program', 'x.exe', '--', '--seed=4'], allow).length === 1);
      // a movie: the engine's own --write-movie, before "--", into the caller's scratch
      const data = join(tmp, 'mine'), other = join(tmp, 'other'); mkdirSync(data); mkdirSync(other);
      const env = { ORB_RUN_DATA: data };
      const file = join(data, 'a.avi');
      const movie = (f, e = env, extra = []) => plan(['--program', 'x.exe', '--write-movie', f, ...extra, '--', '--seed=4'], allow, e);
      check('a real --write-movie <file> before "--", into the scratch data folder, is allowed', movie(file).length === 0, movie(file).join('; '));
      check('the bare word after "--" opens no window (the engine never sees it)', plan(['--program', 'x.exe', '--', '--write-movie', file], allow, env).length === 1 && plan(['--program', 'x.exe', '--', `--write-movie=${file}`], allow, env).length === 1 && plan(['--program', 'x.exe', '++', '--write-movie', file], allow, env).length === 1);
      check('a .png sequence and a folder inside the scratch are allowed too', (mkdirSync(join(data, 'm')), movie(join(data, 'm', 'a.png')).length === 0));
      check('a movie outside the scratch is refused', movie(join(other, 'a.avi')).some((p) => /inside your own scratch/.test(p)) && movie(join(repo, 'a.avi')).some((p) => /inside your own scratch/.test(p)) && movie(join(data, '..', 'other', 'a.avi')).length === 1);
      check('a scratch folder that is not under the temp folder does not count', movie(join(homedir(), 'a.avi'), { ORB_RUN_DATA: homedir(), ORB_SCRATCH: homedir() }).length === 1);   // a pure check: nothing is written
      check('ORB_SCRATCH counts, and so does this session\'s scratchpad (no other session\'s)', (() => {
        if (movie(join(other, 'a.avi'), { ORB_SCRATCH: other }).length) return false;
        const sid = 'aaaaaaaa-0000-0000-0000-000000000000', pad = join(tmp, 'claude', 'p', sid, 'scratchpad'); mkdirSync(pad, { recursive: true });
        const at = (id) => movieProblem(join(pad, 'a.avi'), { CLAUDE_CODE_SESSION_ID: id }, tmp);
        return at(sid) === null && at('bbbbbbbb-0000-0000-0000-000000000000') !== null;
      })());
      check('a link inside the scratch that leads out of it is refused', (() => {
        try { symlinkSync(other, join(data, 'out'), 'junction'); } catch { return true; }   // no right to make links here: nothing to test
        return movie(join(data, 'out', 'a.avi')).length === 1;
      })());
      check('a relative path, another kind of file, a missing folder, no file and the = form are refused', ['a.avi', join(data, 'a.exe'), join(data, 'gone', 'a.avi'), '--bench'].every((f) => movie(f).length === 1) && plan(['--program', 'x.exe', '--write-movie'], allow, env).length === 1 && plan(['--program', 'x.exe', `--write-movie=${file}`, '--', '--seed=4'], allow, env).length === 1);
      check('a second --write-movie is refused, and --bench does not excuse a movie outside the scratch', movie(file, env, ['--write-movie', join(other, 'b.avi')]).length === 2 && plan(['--program', 'x.exe', '--write-movie', join(other, 'a.avi'), '--', '--bench'], allow, env).length === 1);
      check('the other refusals still hold for a movie run', ['--headless', '--editor', '--window'].every((a) => movie(file, env, [a]).some((p) => p.includes(a))));
      check('no script and no program is refused', plan(['--path', '.'], allow).length === 1);
    }
    check('a real engine and a built program take a turn in the queue, a stand-in engine does not unless asked', takesTurn(['--script', 'x'], {}) && takesTurn(['--script', 'x'], { ORB_GODOT_EXE: '/a/Godot_v4.exe' }) && takesTurn(['--program', 'x.exe'], { ORB_GODOT_EXE: '/a/fake.sh' }) && !takesTurn(['--script', 'x'], { ORB_GODOT_EXE: '/a/fake.sh' }) && takesTurn(['--script', 'x'], { ORB_GODOT_EXE: '/a/fake.sh', ORB_TURNSTILE: '1' }));
    // is the PC idle
    {
      check('idle: a quiet card and a window in front that is not full screen', idleDecision({ gpuMax: 3, fg: { coversMonitor: false, exe: 'claude' } }).ok);
      const busy = idleDecision({ gpuMax: DEFAULTS.idleGpuPct + 1, fg: { coversMonitor: false } });
      check('the card busy: not started, exit 76', !busy.ok && busy.code === 76);
      const full = idleDecision({ gpuMax: 0, fg: { coversMonitor: true, exe: 'game' } });
      check('a program full screen in front: not started, exit 77', !full.ok && full.code === 77 && /full screen/.test(full.why) && !/game/.test(full.why));
    }
    // the proof
    {
      const good = { ok: true, reason: 'exited', exitCode: 0, priority: 'BelowNormal', foregroundOnProgram: 0, foregroundEvents: [{ pid: 1 }], windowsOnVisibleDesktop: [], windowsOnHiddenDesktop: [{ pid: 7, rect: [-32000, -32000, -31040, -31460] }], monitors: [{ x: 0, y: 0, w: 2048, h: 1152 }], before: { hwnd: 5 }, after: { hwnd: 5 } };
      const v = judge(good);
      check('a clean run holds: no focus, nothing on the visible desktop, a window drawn, below normal', v.pass && v.notes.foregroundBeforeAfterSame && /off every monitor/.test(v.notes.placement), JSON.stringify(v));
      const kept = keptOfFront({ gpuMax: 3, fg: { exe: 'mail', title: 'made up title' } }, { ...good, fgFullscreen: { exe: 'mail' }, before: { hwnd: 1, exe: 'mail', title: 'made up title' }, after: { hwnd: 2, exe: 'mail' } });
      check('the proof file keeps only whether the window in front changed, nothing about it', !/mail|made up|"before"|"after"|"fg/.test(JSON.stringify(kept)) && kept.result.foregroundChanged === true && kept.result.reason === 'exited' && kept.preflight.gpuMax === 3, JSON.stringify(kept));
      check('the program becoming the foreground window fails it', !judge({ ...good, foregroundOnProgram: 1 }).pass);
      check('a window of the program on the visible desktop fails it', !judge({ ...good, windowsOnVisibleDesktop: [{ pid: 7 }] }).pass);
      check('no window seen fails it (it must prove it drew one), unless none is expected', !judge({ ...good, windowsOnHiddenDesktop: [] }).pass && judge({ ...good, windowsOnHiddenDesktop: [] }, { expectWindow: false }).pass);
      check('a priority other than BelowNormal fails it', !judge({ ...good, priority: 'Normal' }).pass);
      check('a run ended by the card going busy fails it and says why', /gpu-busy/.test(judge({ ...good, ok: false, reason: 'gpu-busy' }).findings.join()));
      check('a missing result fails it', !judge(null).pass);
      check('a window rectangle over a monitor is reported, not hidden', /lies over a monitor/.test(judge({ ...good, windowsOnHiddenDesktop: [{ pid: 7, rect: [10, 10, 500, 400] }] }).notes.placement));
    }
    // Legal's RL-469 (a), (d), (f)
    {
      const cap = ['--path', '.', '--script', 'res://tools/flash/flash_worst.gd', '--', '--only=clash', '--capture=out'];
      check('a capture run must name its tier, low or high (RL-469 (d))', tierProblem([], cap).length === 1 && tierProblem(['--tier', 'medium'], cap).length === 1 && tierProblem(['--tier', 'LOW'], cap).length === 0 && tierProblem(['--tier', 'high'], cap).length === 0);
      check('a run that is not a capture asks no tier', tierProblem([], ['--program', 'x.exe', '--', '--bench']).length === 0);
      check('the renderer is what the run asked for, and the adapter what the program\'s log said', rendererOf(['--rendering-method', 'forward_plus', '--rendering-driver', 'vulkan']).method === 'forward_plus' && rendererOf([]).driver === 'the default' && adapterOf('x\nOpenGL API 3.3.0 NVIDIA 621.47 - Compatibility - Using Device: NVIDIA - NVIDIA GeForce RTX 5070 Ti\ny') === 'NVIDIA - NVIDIA GeForce RTX 5070 Ti' && adapterOf('nothing') === null);
      const base = { ok: true, reason: 'exited', exitCode: 0, priority: 'BelowNormal', foregroundOnProgram: 0, windowsOnVisibleDesktop: [], windowsOnHiddenDesktop: [{ pid: 1, rect: [0, 0, 960, 540] }], monitors: [] };
      for (const reason of UNPROVEN_REASONS) { const v = judge({ ...base, ok: false, reason }); check(`the guard stopping because it could not prove the window stays off every screen (${reason}) is a failed proof that says so (RL-469 (f))`, !v.pass && /could not prove the window stays off every screen/.test(v.findings.join()) && /no reading/.test(v.findings.join())); }
      for (const reason of BUSY_REASONS) { const v = judge({ ...base, ok: false, reason }); check(`a run ended because the machine got busy (${reason}) is no reading, and says so (RL-469 (a))`, !v.pass && /no reading/.test(v.findings.join())); }
    }
    // the launcher's own refusals and the engine's arguments (a fake engine: no Godot)
    {
      const bash = process.env.ORB_BASH || (platform() === 'win32' ? 'C:/Program Files/Git/bin/bash.exe' : 'bash');
      const fake = join(tmp, 'fake-engine.sh');
      writeFileSync(fake, '#!/bin/bash\necho "ARGS $*"\nexit 0\n');
      try { chmodSync(fake, 0o755); } catch { /* windows */ }
      const lock = join(tmp, 'lk'); mkdirSync(lock);
      writeFileSync(join(lock, 'owner.json'), JSON.stringify({ pid: process.pid, nonce: 'abc123', limitS: 60 }, null, 2) + '\n');
      const env = { ...process.env, ORB_GODOT_EXE: fake, ORB_RUN_DATA: join(tmp, 'data'), ORB_WINDOW_LOCK: '', ORB_WINDOW_NONCE: '' };
      const go = (extra, e = env) => spawnSync(bash, ['tools/godot-run.sh', ...extra], { cwd: repo, env: e, encoding: 'utf8', timeout: 60000 });
      const a = go(['--window', '--path', '.', '--script', 'res://tools/flash/flash_worst.gd', '--', '--capture=x']);
      check('godot-run.sh --window with no lock and nonce is refused', a.status === 2 && /only for tools\/machine\/window-guard/.test(a.stderr), a.stderr);
      const b = go(['--window', '--path', '.', '--script', 'res://tools/flash/flash_worst.gd'], { ...env, ORB_WINDOW_LOCK: lock, ORB_WINDOW_NONCE: 'wrong' });
      check('a wrong nonce is refused', b.status === 2);
      const c = go(['--window', '--path', '.', '--script', 'res://tools/flash/flash_worst.gd', '--', '--capture=x'], { ...env, ORB_WINDOW_LOCK: lock, ORB_WINDOW_NONCE: 'abc123' });
      check('the right nonce runs the engine WITHOUT --headless and WITH --position off every screen', c.status === 0 && /ARGS --audio-driver Dummy --position -32000,-32000 --path \. --script/.test(c.stdout) && !/--headless/.test(c.stdout), c.stdout + c.stderr);
      const named = go(['--window', '--path', '.', '--audio-driver', 'WASAPI', '--script', 'res://x.gd'], { ...env, ORB_WINDOW_LOCK: lock, ORB_WINDOW_NONCE: 'abc123' });
      check('a window run that names its audio driver keeps it (the silent one is only the default)', named.status === 0 && /--audio-driver WASAPI/.test(named.stdout) && !/Dummy/.test(named.stdout), named.stdout + named.stderr);
      const d = go(['--window', '--path', '.', '--script', 'res://x.gd'], { ...env, ORB_RUN_DATA: '', ORB_WINDOW_LOCK: lock, ORB_WINDOW_NONCE: 'abc123' });
      check('--window needs ORB_RUN_DATA', d.status === 2 && /ORB_RUN_DATA/.test(d.stderr));
      const e = go(['--path', '.', '--script', 'res://x.gd']);
      check('a plain run is still headless (nothing changed for everyone else)', e.status === 0 && /ARGS --headless/.test(e.stdout), e.stdout + e.stderr);
    }
    // Windows only: the hidden desktop, with `cmd` (no window)
    if (platform() === 'win32') {
      const probe = join(here, 'window-probe.ps1');
      const parse = spawnSync('powershell.exe', ['-NoProfile', '-Command', `$e=$null;$t=$null;[void][System.Management.Automation.Language.Parser]::ParseFile('${probe.replace(/\//g, '\\')}',[ref]$t,[ref]$e);if($e){$e|%{$_.Message};exit 1}`], { encoding: 'utf8' });
      check('window-probe.ps1 parses', parse.status === 0, parse.stdout);
      const odd = spawnSync('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', probe, 'selftest-parse'], { encoding: 'utf8', timeout: 60000 });
      check('a title with curly quotes comes back whole (the probe writes UTF-8)', (() => { try { return JSON.parse(odd.stdout.trim()).t === '\u201c\u201d\u00e9'; } catch { return false; } })());
      const front = spawnSync('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', probe, 'foreground'], { encoding: 'utf8', timeout: 60000 });
      check('the probe reads no title of the window in front', (() => { try { return !('title' in JSON.parse(front.stdout.trim())); } catch { return false; } })());   // (the output is never printed)
      const mon = spawnSync('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', probe, 'monitors'], { encoding: 'utf8', timeout: 60000 });
      check('the monitors are read', /"w":\d+/.test(mon.stdout), mon.stdout + mon.stderr);
      // whose a process is comes from the job, never from parent numbers: Windows gives an ended process's number to the next one
      const who = join(tmp, 'ours.json');
      const ev = (pid, created, inJob) => ({ pid, created, inJob });
      writeFileSync(who, JSON.stringify({ job: [10], seen: [10, 12, 14], seenIds: ['10:100', '12:120', '14:140'], alive: [10, 13],
        ask: [ev(10, 100, 1), ev(12, 120, -1), ev(12, 999, 0), ev(14, 0, -1), ev(13, 130, 0), ev(15, 0, -1), ev(11, 110, 1)] }));
      const w = spawnSync('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', probe, 'selftest-ours', '-Spec', who], { encoding: 'utf8', timeout: 60000 });
      let ours = []; try { ours = JSON.parse(w.stdout.trim()); } catch { /* judged below */ }
      check('in the job when it came to the front: ours', ours[0] === true, w.stdout + w.stderr);
      check('the same number and start time as one of ours that has ended: ours', ours[1] === true, w.stdout);
      check('a reused number that is not ours, even after that process has ended too: passes', ours[2] === false, w.stdout);
      check('one that could not be identified, on a number of ours: still counted, as before', ours[3] === true, w.stdout);
      check('a process outside the job: not ours', ours[4] === false && ours[5] === false, w.stdout);
      check('one of ours that no sample ever saw is caught by the job itself', ours[6] === true, w.stdout);
      const id = spawnSync('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', probe, 'selftest-ident'], { encoding: 'utf8', timeout: 90000 });
      let who2 = {}; try { who2 = JSON.parse(id.stdout.trim()); } catch { /* judged below */ }
      check('a real process of ours is identified and still trips the guard', who2.child?.inJob === 1 && who2.child.started && /^cmd$/i.test(who2.child.exe) && who2.child.ours === true, id.stdout + id.stderr);
      check('a real process outside the job, on a number one of ours had, passes', who2.other?.inJob === 0 && who2.other.started && who2.other.ours === false, id.stdout + id.stderr);
      const F = 'made-up-foreign';
      const seen = { foregroundEvents: [{ ms: 5, hwnd: 9, pid: 12, started: '2027-01-01T00:00:00Z', program: F, title: F, ours: false, why: 'w' }, { ms: 6, hwnd: 8, pid: 13, started: '', program: 'cmd', ours: true, why: 'w' }], before: { exe: F, title: F }, after: { exe: F }, fgFullscreen: { exe: F } };
      const kept = keptOfFront({ gpuMax: 1, fg: { exe: F, title: F } }, seen);
      const printed = [judge({ ok: false, reason: 'foreground-fullscreen', ...seen }).findings, idleDecision({ gpuMax: 1, fg: { coversMonitor: true, exe: F } }).why, judge({ ok: true, reason: 'exited', ...seen }, { expectWindow: false })];
      check("a foreign process's name appears neither in the proof nor in the printed lines", !JSON.stringify([kept, printed]).includes(F), JSON.stringify([kept, printed]));
      check('the proof keeps each change with pid, start time and why, and a name only for ours', JSON.stringify(kept.result.events) === '[{"ms":5,"pid":12,"started":"2027-01-01T00:00:00Z","program":"another program","why":"w"},{"ms":6,"pid":13,"started":"","program":"cmd","why":"w"}]', JSON.stringify(kept.result.events));
      const [inOurs, outside] = who2.left || [];
      check('the probe itself sends a name only for a real process of ours, and says why another is not', inOurs?.ours === true && /^cmd$/i.test(inOurs.program) && outside?.ours === false && outside.program === 'another program' && /used again/.test(outside.why) && !!outside.started && !id.stdout.includes(F), id.stdout + id.stderr);
      const spec = join(tmp, 'spec.json');
      writeFileSync(spec, JSON.stringify({ exe: 'C:\\Windows\\System32\\cmd.exe', args: ['/c', 'ping -n 8 127.0.0.1 > nul'], cwd: 'C:\\Windows', limitS: 3, gpuStopPct: 0 }));
      const t0 = Date.now();
      const r = spawnSync('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', probe, 'run', '-Spec', spec], { encoding: 'utf8', timeout: 90000 });
      const line = (r.stdout || '').split('\n').find((l) => l.startsWith('RESULT '));
      const res = line ? JSON.parse(line.slice(7)) : null;
      check('the job holds what the program started, not only the program', res && res.inJob >= 2, JSON.stringify(res && { inJob: res.inJob, error: res.error }));
      check('a program on the hidden desktop is ended at its time limit', res && res.reason === 'time-limit' && res.secs >= 3 && res.secs < 9, r.stdout + r.stderr);
      check('it ran at below-normal priority, was never the foreground window and left nothing on the visible desktop', res && /BelowNormal/i.test(res.priority) && res.foregroundOnProgram === 0 && (res.windowsOnVisibleDesktop || []).length === 0, JSON.stringify(res && { p: res.priority, f: res.foregroundOnProgram }));
      check('and the proof judges it as holding (no window expected)', judge(res, { expectWindow: false }).pass, JSON.stringify(judge(res, { expectWindow: false })));
      check('the job ended the whole tree: ping is gone', (() => { const q = spawnSync('tasklist', ['/FI', `PID eq ${res ? res.pid : 0}`], { encoding: 'utf8' }); return !/cmd\.exe/i.test(q.stdout); })());
      // the whole guard, end to end, with the fake engine: lock, idle check, hidden desktop, the launcher's --window, the proof file
      const fake = join(tmp, 'fake2.sh'); writeFileSync(fake, '#!/bin/bash\necho "FAKE $*"\nexit 0\n');
      const proof = join(tmp, 'proof.json');
      const g = spawnSync(process.execPath, [join(here, 'window-guard.mjs'), '--limit', '40', '--proof', proof, '--no-window-expected', '--tier', 'low', '--', '--path', '.', '--script', 'res://tools/flash/flash_worst.gd', '--', '--capture=x'],
        { cwd: repo, env: { ...process.env, ORB_GODOT_EXE: fake, ORB_RUN_DATA: join(tmp, 'data2'), ORB_WINDOW_LOCK_DIR: join(tmp, 'lock2') }, encoding: 'utf8', timeout: 150000 });
      if (g.status === 76 || g.status === 77) console.log(`  (the end-to-end run was skipped: ${g.stderr.trim()})`);
      else {
        check('the whole guard, with a stand-in engine: starts, the launcher takes --window, the proof holds', g.status === 0 && existsSync(proof) && JSON.parse(readFileSync(proof, 'utf8')).verdict.pass, g.stdout + g.stderr);
        check('the proof file holds the printed proof, the tier, the renderer and (none for a stand-in engine) the adapter (RL-469 (a), (d))', (() => { const p = JSON.parse(readFileSync(proof, 'utf8')); return Array.isArray(p.printed) && p.printed.length >= 2 && p.record.tier === 'low' && p.record.renderer.driver === 'the default' && p.noReading === false; })());
        check('the proof file of a real run holds nothing about the window in front', !/"(title|before|after|fg|foregroundEvents|fgFullscreen)":/.test(existsSync(proof) ? readFileSync(proof, 'utf8') : '"fg":'));
        check('the stand-in engine ran as the launcher builds it (--position, no --headless)', /FAKE --audio-driver Dummy --position -32000,-32000 --path \. --script/.test(g.stdout) && !/FAKE .*--headless/.test(g.stdout), g.stdout);
        check('the lock is released afterwards', !existsSync(join(tmp, 'lock2')));
      }
      // a reservation: another session's window job waits for its turn WITHOUT the one-window lock, so the named session's still gets in
      const q = join(tmp, 'q'), lk = join(tmp, 'lock3'), naming = join(q, 'first.json'); mkdirSync(q);
      writeFileSync(naming, JSON.stringify({ session: 's-named', only: true, until: Date.now() + 300000 }));
      // two places: a third session's job (this process stands for it) holds one, the reservation keeps the other
      writeFileSync(join(q, `${process.pid}.json`), JSON.stringify({ pid: process.pid, session: 's-filler', class: 'normal', arrived: 0, state: 'running', label: 'filler', started: Date.now() }));
      const envOf = (s) => ({ ...process.env, CI: '', GITHUB_ACTIONS: '', ORB_TURNSTILE: '1', ORB_TURNSTILE_HELD: '', ORB_TURNSTILE_DIR: q, ORB_TURNSTILE_LIMIT: '2', ORB_GODOT_EXE: fake, ORB_WINDOW_LOCK_DIR: lk, ORB_SESSION: s, ORB_RUN_DATA: join(tmp, s) });
      const args = (s) => [join(here, 'window-guard.mjs'), '--limit', '40', '--proof', join(tmp, `${s}.json`), '--no-window-expected', '--tier', 'low', '--', '--path', '.', '--script', 'res://tools/flash/flash_worst.gd', '--', '--capture=x'];
      const wait = (ms) => new Promise((ok) => setTimeout(ok, ms));
      const other = spawn(process.execPath, args('s-other'), { cwd: repo, env: envOf('s-other'), stdio: 'ignore' });
      let code = null;
      const ended = new Promise((ok) => other.on('exit', (c) => { code = c ?? -1; ok(); }));
      try {
        const waiting = () => readTickets(q).some((t) => t.session === 's-other' && t.state === 'waiting');
        for (let i = 0; i < 300 && !waiting() && code === null; i++) await wait(100);
        check('a window job held by a reservation waits without the one-window lock', waiting() && !existsSync(lk), `waiting ${waiting()}, lock ${existsSync(lk)}, exit ${code}`);
        const n = spawnSync(process.execPath, args('s-named'), { cwd: repo, env: envOf('s-named'), encoding: 'utf8', timeout: 150000 });
        if (n.status === 76 || n.status === 77) console.log(`  (the reserved run was skipped: ${n.stderr.trim()})`);
        else check('the reserved session\'s window job passes it and runs', n.status === 0 && waiting(), `exit ${n.status}: ${n.stdout}${n.stderr}`);
        rmSync(naming, { force: true });
        await Promise.race([ended, wait(150000)]);
        check('and the waiting one runs when the reservation ends', [0, 76, 77].includes(code), `exit ${code}`);
      } finally { if (code === null) other.kill(); }
    }
  } finally { rmSync(tmp, { recursive: true, force: true }); }
  console.log(failed ? `window guard self-test FAILED: ${failed} of ${ran}` : `window guard self-test ok: ${ran} checks`);
for (const n of failedNames) console.log(`  failed: ${n}`);
  return failed ? 1 : 0;
}
