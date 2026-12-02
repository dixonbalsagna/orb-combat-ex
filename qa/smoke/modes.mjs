// The mode smoke of the built desktop program (QA; EP brief 2026-12-01, "the candidate-day script"; exit line X-05, which also moves X-02). Windows and Linux.
//   node qa/smoke/modes.mjs --package <zip | tar.gz | unpacked folder> [--speed 6] [--play-wall 900] [--step-wall 60] [--modes solo,versus] [--out <folder>] [--record] [--keep]
// The package is the one tools/desktop-local-build.mjs makes (the testers' package or the full one: the list of modes it shows is the one the probe reads). It is unpacked into a scratch folder and the
// program runs exactly as shipped: the only addition is an override.cfg beside it naming modes_probe.gd (this folder) as an autoload. The probe does, for every mode the game's own list calls ready,
// what a person with a controller does: opens the list of modes, lights the mode, presses A, sets Easy and the intros off, lights "I understand, start", presses A, plays the match with the keys of
// that mode's layout until it has a result, lights Play again in the match-over list and presses A (a new match must begin), pauses and lights Main menu (the list of modes must be back). It then
// presses A on each Coming row (nothing may happen), and last lights Quit, presses A, lights Close the game and presses A: the program must end by itself, exit code 0.
// Headless always (Legal RL-279's condition 1; a headless run never raises the first screen or the flash, so the list is reached through the pause list's Main menu), below-normal priority, its data
// folders moved into the scratch folder (never the real ones), a time limit that stops the program by its process id and calls it a hang. The game's clock runs at --speed times (the host takes at
// most 6 ticks a frame at 60 frames a second; 1 is real time) so a match to a result takes a minute or two instead of ten. Pad events stand in for a pad: no controller is attached to a headless run.
// Output: <out>/summary.md, summary.json, stdout.log (paths cleaned, then scanned for this account's and PC's names and for paths: a record that holds one is not written). With --record the folder is
// docs/qa/runs/<commit8>/modes-<windows|linux>/ in this repository, the only place its record goes (Legal RL-341). It meets no gate (not G4, G6, G21 or G23).
// The probe refuses to run, before any press, unless the engine's display server is headless (RL-341). Exit 0 when every check line passes, 1 when one fails, 2 usage.
// What headless cannot show: a picture, a sound, a real pad's wiring, a screen the Rail does not fit. Node built-ins and PowerShell / tar only.
import { spawn, spawnSync } from 'node:child_process';
import { copyFileSync, createWriteStream, existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, statSync, writeFileSync, cpSync } from 'node:fs';
import { tmpdir, setPriority, constants as osConstants } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { cleanPaths } from '../../tools/record-paths.mjs';
import { scanText, machineNames } from '../../tools/report-scan.mjs';
import { splitter } from '../soak/split-lines.mjs';
import { userdataEnv, USERDATA_VARS } from '../../tools/lib/userdata.mjs';

const HERE = dirname(fileURLToPath(import.meta.url));
const REPO = resolve(HERE, '..', '..');
const PROGRAMS = ['orb-combat-ex.exe', 'orb-combat-ex.x86_64'];

const argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const pkg = opt('--package', null);
if (!pkg || !existsSync(pkg)) { console.error('mode smoke: --package <zip | tar.gz | folder> is needed (tools/desktop-local-build.mjs makes it)'); process.exit(2); }
const speed = Number(opt('--speed', 6)), playWall = Number(opt('--play-wall', 900)), stepWall = Number(opt('--step-wall', 60));
const modesArg = opt('--modes', '');
const record = argv.includes('--record'), keep = argv.includes('--keep');
const platform = process.platform === 'win32' ? 'windows' : process.platform === 'linux' ? 'linux' : process.platform;
// the program may spend: boot (2 min) + every mode's match, rematch and menus + the close; the limit is a hang's, not a target
const limitSeconds = Number(opt('--limit', 0)) || (180 + 2 * (playWall + 4 * stepWall) + 120);

// ---------------------------------------------------------------- unpack
const scratch = mkdtempSync(join(tmpdir(), 'orb-modes-run-'));
const unpackDir = join(scratch, 'pkg');
mkdirSync(unpackDir, { recursive: true });
let root = resolve(pkg);
if (!statSync(root).isDirectory()) {
  let r;
  if (/\.zip$/i.test(root)) r = spawnSync('powershell', ['-NoProfile', '-NonInteractive', '-Command', `Expand-Archive -Path '${root}' -DestinationPath '${unpackDir}' -Force`], { encoding: 'utf8' });
  else r = spawnSync('tar', ['-xzf', root, '-C', unpackDir], { encoding: 'utf8' });
  if (r.status !== 0) { console.error('mode smoke: could not unpack the package: ' + String(r.stderr).slice(0, 200)); process.exit(1); }
} else cpSync(root, unpackDir, { recursive: true });
root = unpackDir;
const findProgram = (d) => { for (const n of readdirSync(d)) { const f = join(d, n); if (statSync(f).isDirectory()) { const g = findProgram(f); if (g) return g; } else if (PROGRAMS.includes(n)) return f; } return null; };
const program = findProgram(root);
if (!program) { console.error('mode smoke: no game program in the package'); process.exit(1); }
const gameDir = dirname(program);
let build = {};
try { build = JSON.parse(readFileSync(join(gameDir, 'build_info.json'), 'utf8')); } catch { /* none */ }
// the record's folder is named by eight characters of the commit; a local build's build_info may hold seven, so git is asked first (it falls back to what the build says)
const asked = build.commit ? spawnSync('git', ['-C', REPO, 'rev-parse', '--short=8', String(build.commit)], { encoding: 'utf8' }) : null;
const commit8 = asked && asked.status === 0 ? asked.stdout.trim() : build.commit ? String(build.commit).slice(0, 8) : 'unknown';

// ---------------------------------------------------------------- the probe, from outside
const probeDir = join(scratch, 'probe');
mkdirSync(probeDir, { recursive: true });
copyFileSync(join(HERE, 'modes_probe.gd'), join(probeDir, 'modes_probe.gd'));
writeFileSync(join(gameDir, 'override.cfg'), `[autoload]\n\nModesProbe="*${join(probeDir, 'modes_probe.gd').replace(/\\/g, '/')}"\n`);
const data = join(scratch, 'data');
const env = userdataEnv(data);
for (const k of USERDATA_VARS) mkdirSync(env[k], { recursive: true });

// ---------------------------------------------------------------- run
const lines = [];
const t0 = Date.now();
const gameLog = createWriteStream(join(scratch, 'stdout.log'));
// --frames=<huge> is main's own switch for a scripted run: here it only skips the How to play card, which would hold the match. It does not skip the flashing notice: a locked build refuses the words that
// would (UiHud.bypass_allowed, RL-206), and a headless run never raises the notice at all (UiHud.notice_auto_allowed). The setup's "I understand, start" is pressed by the probe, by pad.
// --resolution: a headless window is tiny by itself, and the list of modes (the Rail) needs 1000 by 600 or more (docs/ui/menus-a1.md section 5)
const args = ['--headless', '--resolution', '1920x1080', '--max-fps', '60', '--', '--frames=2000000000', `--smoke-speed=${speed}`, `--smoke-play-wall=${playWall}`, `--smoke-step-wall=${stepWall}`, ...(modesArg ? [`--smoke-modes=${modesArg}`] : [])];
console.log(`mode smoke: ${program.split(/[\\/]/).pop()}, build ${commit8}, ${platform}, clock x${speed}; scratch ${scratch}`);
const child = spawn(program, args, { cwd: gameDir, env, stdio: ['ignore', 'pipe', 'pipe'], windowsHide: true });
try { setPriority(child.pid, osConstants.priority.PRIORITY_BELOW_NORMAL); } catch { /* gone */ }
const onLine = (l) => { lines.push(l); if (l.startsWith('SMOKE') && !l.startsWith('SMOKE_JSON')) console.log('  ' + l); };
const streams = [child.stdout, child.stderr].map((stream) => { const cut = splitter(onLine); stream.setEncoding('utf8'); stream.on('data', (d) => { gameLog.write(d); cut.take(d); }); return cut; });
let hung = false;
const killTree = () => { try { if (process.platform === 'win32') spawnSync('taskkill', ['/PID', String(child.pid), '/T', '/F'], { windowsHide: true }); else child.kill('SIGKILL'); } catch { /* gone */ } };
const limit = setTimeout(() => { hung = true; killTree(); }, limitSeconds * 1000);
for (const sig of ['SIGINT', 'SIGTERM']) process.on(sig, () => { killTree(); process.exit(1); });
const exit = await new Promise((done) => { child.on('close', (code, signal) => done({ code, signal })); child.on('error', (e) => done({ code: -1, signal: null, error: String(e) })); });
clearTimeout(limit);
for (const s of streams) s.end();
await new Promise((r) => gameLog.end(r));
const wall = (Date.now() - t0) / 1000;

// ---------------------------------------------------------------- what it left
const walk = (d, acc = []) => { if (!existsSync(d)) return acc; for (const n of readdirSync(d)) { const f = join(d, n); if (statSync(f).isDirectory()) walk(f, acc); else acc.push(f); } return acc; };
const files = walk(data);
const markers = files.filter((f) => /run-marker-\d+\.txt$/.test(f));
const tally = (re) => { const m = new Map(); for (const l of lines) if (re.test(l)) { const k = l.trim().slice(0, 200); m.set(k, (m.get(k) || 0) + 1); } return [...m.entries()].sort((a, b) => b[1] - a[1]); };
const scriptErrors = tally(/SCRIPT ERROR/);
const errors = tally(/^\s*ERROR:/).filter(([l]) => !/leaked at exit|still in use at exit/.test(l));   // the engine's exit-time leak lines are printed by every headless run and are not this check's
const jsonLine = lines.find((l) => l.startsWith('SMOKE_JSON '));
let probe = null;
try { probe = JSON.parse(jsonLine.slice(11)); } catch { /* none */ }
const planLine = lines.find((l) => l.startsWith('SMOKE plan'));
const modes = probe ? probe.modes.filter((m) => m.id !== 'quit') : [];
const stepOk = (m, name) => { const s = m.steps.filter((x) => x.step === name); return s.length > 0 && s.every((x) => x.ok); };

const checks = [];
const refusal = lines.find((l) => l.startsWith('SMOKE refused'));
if (refusal) checks.push(['the probe ran (it refuses a display that is not headless)', false, refusal.replace('SMOKE ', '')]);
checks.push(['the probe found the game, read the list of modes and had a mode to run', !!planLine && modes.length > 0, planLine ? planLine.replace('SMOKE ', '') : 'no plan line']);
for (const m of modes) {
  const names = [['list', 'opened the list of modes with the pad'], ['pick', 'lit the mode and pressed A: the setup opened'], ['setup', 'set Easy and no intros, lit Start'], ['start', 'the match began with the right number of people'], ['result', 'played to a result'], ['over_list', 'the match-over list opened'], ['rematch', 'Play again began a new match'], ['rematch_play', 'the rematch ran'], ['left', 'Main menu brought the list of modes back']];
  const missing = names.filter(([k]) => !stepOk(m, k)).map(([, w]) => w);
  const res = m.result ? `${m.result} at ${m.result_T} s of play, ${m.result_wall} s of wall clock` : 'no result';
  checks.push([`mode "${m.id}" (${m.label}): started from the menu with a pad, played to a result, rematched, left`, missing.length === 0 && !m.fail, missing.length || m.fail ? `${m.fail || ''} ${missing.length ? 'not seen: ' + missing.join('; ') : ''}`.trim() : res]);
}
const coming = probe ? probe.coming : [];
for (const c of coming) {
  const l = lines.find((x) => x.startsWith(`SMOKE step - coming `) && x.includes(` ${c.id} `));
  checks.push([`Coming row "${c.id}": A on it changes nothing`, !!l && / ok /.test(l), l ? l.replace('SMOKE step - coming ', '') : 'not seen']);
}
checks.push(['Quit asked and Close the game pressed, and the program ended by itself', !hung && exit.code === 0 && !exit.signal && !!probe && probe.code === 0 && probe.quit_pressed, `exit ${exit.code}${exit.signal ? ' signal ' + exit.signal : ''}${hung ? ', stopped by the time limit (a hang)' : ''}${probe ? `; probe: ${probe.why}` : '; no summary line'}`]);
checks.push(['the run marker is gone after the close', markers.length === 0, markers.length ? `${markers.length} left` : 'none left']);
checks.push(['no SCRIPT ERROR line printed', scriptErrors.length === 0, scriptErrors.length ? `${scriptErrors.reduce((a, e) => a + e[1], 0)} lines, ${scriptErrors.length} kinds` : 'none']);
checks.push(['no ERROR line printed (the exit-time leak lines left out)', errors.length === 0, errors.length ? `${errors.reduce((a, e) => a + e[1], 0)} lines, ${errors.length} kinds` : 'none']);

const sum = { program: program.split(/[\\/]/).pop(), build, platform: process.platform, speed, wallSeconds: Math.round(wall), exit, hung, probe, scriptErrors: scriptErrors.slice(0, 20), errors: errors.slice(0, 20), checks: checks.map(([name, ok, detail]) => ({ name, ok, detail })) };
const md = [];
md.push(`# Mode smoke (${platform}; build ${commit8}, version ${build.version || 'unknown'}), ${Math.round(wall)} s of wall clock at clock x${speed}`, '');
md.push('| Check | Result | Detail |', '| :--- | :--- | :--- |', ...checks.map(([n, ok, d]) => `| ${n} | ${ok ? 'PASS' : 'FAIL'} | ${String(d).replace(/\|/g, '/')} |`), '');
if (modes.length) {
  md.push('| Mode | People | Seed | Result | Rematch seed |', '| :--- | ---: | ---: | :--- | ---: |', ...modes.map((m) => `| ${m.id} | ${m.players ?? ''} | ${m.seed ?? ''} | ${m.result ?? 'none'} | ${m.rematch_seed ?? ''} |`), '');
}
md.push('Headless: no picture, no sound and no real controller were involved (pad events stand in for the pad, the keys are the layout\'s own). The list was reached through the pause list\'s Main menu, because a headless run never raises the first screen. Not read here: the flashing notice\'s look, the screen\'s fit, a real pad.');
if (probe && probe.code !== 0) md.push('', `Probe's last word: ${probe.why}`);
for (const [title, list] of [['SCRIPT ERROR', scriptErrors], ['ERROR', errors]]) if (list.length) md.push('', `${title} lines, most common first:`, ...list.slice(0, 8).map(([l, n]) => `- ${n}x \`${l.replace(/`/g, "'")}\``));

const clean = (s) => cleanPaths(s);
const out = resolve(opt('--out', record ? join(REPO, 'docs', 'qa', 'runs', commit8, `modes-${platform}`) : join(tmpdir(), 'orb-modes-' + new Date().toISOString().replace(/[:.]/g, '-'))));
mkdirSync(out, { recursive: true });
// the record, scanned before it is written: no account name, PC name or user path (RL-341)
const record_ = { 'summary.md': clean(md.join('\n')) + '\n', 'summary.json': clean(JSON.stringify(sum, null, 1)) + '\n', 'stdout.log': clean(lines.filter((l) => !l.startsWith('SMOKE_JSON')).join('\n')) + '\n' };
const found = Object.entries(record_).flatMap(([name, text]) => scanText(text, machineNames()).map((x) => `${name} line ${x.line}: ${x.rule}`));
if (found.length) {
  console.error(`mode smoke: FAIL, the record would hold a name or a path and is not written (${found.length} finding(s), not printed): ${found.slice(0, 5).join('; ')}`);
  console.log(`mode smoke: scratch kept at ${scratch}`);
  process.exit(1);
}
for (const [name, text] of Object.entries(record_)) writeFileSync(join(out, name), text);
console.log(clean(md.join('\n')));
console.log(`\nmode smoke: written to ${out}`);
const passed = checks.every((c) => c[1]);
if (!keep && passed) { try { rmSync(scratch, { recursive: true, force: true }); } catch { /* left for the OS */ } }
else console.log(`mode smoke: scratch kept at ${scratch}${passed ? '' : ' (a check failed)'}`);
process.exit(passed ? 0 : 1);
