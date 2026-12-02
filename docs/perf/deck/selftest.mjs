#!/usr/bin/env node
// Self-test of the Steam Deck bench kit (Performance and Platform, A2): packs the kit, unpacks it inside a game folder whose name has a space, starts it the way Steam does, headless and
// short, and checks the one result file. On Linux it runs the exported Linux program itself (CI or a Linux machine); on Windows it can run an exported Windows program through tools/godot-run.sh,
// which proves the kit's logic but not Linux.
// Then both ways a person quits (at the warning; from pause, part-way): the game must start once only and the file must say it stopped (RL-319 (4)).
//   node docs/perf/deck/selftest.mjs --game <exported program> [--work <new scratch folder>] [--quit-only] [--runner <another run-bench.sh, to show a case fails without a fix>]
import { spawnSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { chmodSync, copyFileSync, existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { hostname, homedir, tmpdir, userInfo } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const repo = resolve(here, '..', '..', '..');
const argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const GAME = opt('--game');
if (!GAME || !existsSync(GAME)) { console.error('usage: node docs/perf/deck/selftest.mjs --game <exported program> [--work <folder>]'); process.exit(2); }
const WIN = process.platform === 'win32';
const SH = WIN ? 'C:/Program Files/Git/bin/sh.exe' : 'sh';
const fwd = (p) => p.split('\\').join('/');
const QUIT_ONLY = argv.includes('--quit-only'), RUNNER = opt('--runner');
const work = opt('--work') ? resolve(opt('--work')) : mkdtempSync(join(tmpdir(), 'deck-selftest-'));
const game = join(work, 'game folder');
mkdirSync(game, { recursive: true });
let failed = 0;
const ok = (c, m) => { console.log(`${c ? 'ok  ' : 'FAIL'} ${m}`); if (!c) failed++; };

// pack and unpack
const built = spawnSync(process.execPath, [join(here, 'build-deck-bench.mjs'), '--out', work], { encoding: 'utf8' });
ok(built.status === 0, 'the kit packs');
const un = spawnSync(SH, ['-c', 'tar -xzf ../orb-deck-bench.tar.gz'], { cwd: game, encoding: 'utf8' });
ok(un.status === 0 && existsSync(join(game, 'orb-deck-bench', 'run-bench.sh')), 'the kit unpacks into the game folder');
const kit = join(game, 'orb-deck-bench');
ok(readdirSync(kit).sort().join(' ') === 'README.txt ocx_bench.gd run-bench.sh', `the kit holds one way in and nothing else (${readdirSync(kit).sort().join(', ')})`);
if (RUNNER) copyFileSync(resolve(RUNNER), join(kit, 'run-bench.sh'));
ok(/^100755|rwx/.test(spawnSync(SH, ['-c', 'ls -l run-bench.sh'], { cwd: kit, encoding: 'utf8' }).stdout.replace(/^-/, '')), 'run-bench.sh keeps its executable bit');

// without a game beside it, it says so in the file
const lone = spawnSync(SH, ['./run-bench.sh'], { cwd: kit, encoding: 'utf8', timeout: 60000 });
const loneText = existsSync(join(kit, 'orb-bench-result.txt')) ? readFileSync(join(kit, 'orb-bench-result.txt'), 'utf8') : '';
ok(lone.status === 1 && /STOPPED: the game was not found/.test(loneText), 'no game beside it: the file says so');

const prog = join(game, 'orb-combat-ex.x86_64');
copyFileSync(GAME, prog);
chmodSync(prog, 0o755);
const sha = () => createHash('sha256').update(readFileSync(prog)).digest('hex');
const before = sha();

// how a program is started here: headless always; on Windows only through the launcher, so nothing real is touched
const wrap = join(work, 'start.sh');
const starts = fwd(join(work, 'starts.log'));   // one line for every time the game is started
writeFileSync(wrap, WIN
  ? `#!/bin/sh\necho start >> "${starts}"\nexec bash "${fwd(join(repo, 'tools', 'godot-run.sh'))}" --program "$@"\n`
  : `#!/bin/sh\necho start >> "${starts}"\np="$1"; shift\nexec "$p" --headless "$@"\n`);
const started = () => (existsSync(starts) ? readFileSync(starts, 'utf8').split('\n').filter(Boolean).length : 0);

// started as Steam starts it: the launcher itself, from some other folder (on Linux by its own first line and executable bit; Windows has neither, so through sh)
const [START, START_ARGS] = WIN ? [SH, [fwd(join(kit, 'run-bench.sh'))]] : [join(kit, 'run-bench.sh'), []];

const env = { ...process.env, ORB_BENCH_SELFTEST: '1', ORB_BENCH_LAUNCH: `sh ${fwd(wrap)}`, ORB_RUN_DATA: fwd(join(work, 'run-data')) };
if (!QUIT_ONLY) {
const t0 = Date.now();
const run = spawnSync(START, START_ARGS, { cwd: work, env, encoding: 'utf8', timeout: 900000 });
console.log(`     the run took ${Math.round((Date.now() - t0) / 1000)} s, exit ${run.status}; ${(run.stdout || '').trim().split('\n').join(' | ')}`);
ok(run.status === 0, 'the bench ends by itself with success');
ok(started() === 2, `a finished run starts the game twice (started ${started()})`);
const file = join(kit, 'orb-bench-result.txt');
const text = existsSync(file) ? readFileSync(file, 'utf8') : '';
if (text) writeFileSync(join(work, 'full-result.txt'), text);   // the quit cases below overwrite the kit's own file
for (const [re, what] of [[/^build: /m, 'the build'], [/^system: /m, 'the system'], [/^processor: /m, 'the processor'], [/^graphics: /m, 'the graphics'],
  [/^loading, launch to the menu on screen: [\d.]+ s$/m, 'a launch loading time'], [/^loading, Start to match loaded: [\d.]+ s$/m, 'the Start-to-loaded time'], [/^loading, Start to control .*: [\d.]+ s$/m, 'the Start-to-control time'],[/^loading, a new match \(seed 12345\) to loaded: [\d.]+ s$/m, 'a match loading time'],
  [/^-- as played/m, 'the as-played pass'], [/^-- uncapped/m, 'the uncapped pass'], [/^frame ms: mean /m, 'frame times'], [/^READ 30 held: (YES|NO)/m, 'the 30 read'],
  [/^READ 40 within reach: (YES|NO|CAN'T TELL)/m, 'the 40 read'], [/== second start/, 'the second start']]) ok(re.test(text), `the file has ${what}`);
ok(!/STOPPED|\(unfinished/.test(text), 'nothing in the file says it stopped');
ok((text.match(/^loading, launch to the menu on screen/gm) || []).length === 2, 'both starts timed their launch');
// RL-336's two lines: match time only, and yes or no about the bench's own cache folder
ok((text.match(/^slowest second began at match time \d+:[0-5]\d$/gm) || []).length === 2, 'both passes say when their slowest second began, as a match time');
const caches = [...text.matchAll(/^bench shader cache folder empty at the start: (yes|no)$/gm)].map((m) => m[1]);
ok(caches.length === 2 && caches[0] === 'yes', `both starts say whether the bench's cache folder was empty, the first yes (${caches.join(', ')})`);
const private_ = [homedir(), fwd(homedir()), userInfo().username, hostname(), fwd(work), work].filter((s) => s && s.length > 2);
const leaked = private_.filter((s) => text.toLowerCase().includes(s.toLowerCase()));
ok(leaked.length === 0, 'no user name, machine name or folder path in the file');
ok(text.length < 20000, `the file is small (${text.length} bytes)`);
ok(!readdirSync(kit).some((f) => f.startsWith('work.')), 'the work folder is gone');
ok(!existsSync(join(game, 'override.cfg')) && !existsSync(join(kit, 'override.cfg')), 'no settings file is left beside the game');
ok(sha() === before, 'the game program is unchanged');
console.log('\n----- the result file -----\n' + text);
}
// both ways out: the game starts once, never again, and the file says it stopped
for (const [kind, words] of [['warning', 'Quit at the warning'], ['pause', 'Quit from the pause menu, part-way']]) {
  rmSync(starts, { force: true });
  rmSync(join(kit, 'orb-bench-result.txt'), { force: true });
  const q = spawnSync(START, START_ARGS, { cwd: work, env: { ...env, ORB_BENCH_SELFTEST_QUIT: kind }, encoding: 'utf8', timeout: 600000 });
  const t = existsSync(join(kit, 'orb-bench-result.txt')) ? readFileSync(join(kit, 'orb-bench-result.txt'), 'utf8') : '';
  ok(started() === 1, `${words}: the game is not started again (started ${started()} time(s))`);
  ok(q.status === 1 && /^STOPPED/m.test(t), `${words}: the file says it stopped`);
  ok(!/== second start/.test(t), `${words}: no second start in the file`);
  if (kind === 'warning') ok(!/^loading, Start to/m.test(t), `${words}: Start was never chosen`);
  else ok(/^loading, Start to control/m.test(t) && !/^READ 30/m.test(t), `${words}: it quit during the match`);
  ok(!readdirSync(kit).some((f) => f.startsWith('work.')), `${words}: the work folder is gone`);
}
console.log(failed ? `${failed} check(s) FAILED (scratch: ${work})` : `all checks passed (scratch: ${work})`);
process.exit(failed ? 1 : 0);
