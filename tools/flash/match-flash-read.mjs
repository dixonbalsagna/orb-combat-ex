// A flash reading of one window of a SAVED MATCH, in the web build (Tools, 2026-12-01; the EP's brief for Camera's levers; docs/tools/match-flash-read.md).
//   node tools/flash/match-flash-read.mjs --file <match.json> --from <tick> --to <tick> --out <folder>
//        [--rev <commit>] [--patch <lever.patch>] [--lead 150] [--sizes 960x540,1024x768] [--normal] [--words <page words>] [--build <folder made by an earlier run>] [--prepare-only] [--repo <the project's folder>]
// Run it straight: it puts itself (and what it starts) below normal priority, so it needs no wrapper. A copy of it outside the project says so and asks for --repo (the match's commit is unpacked from there).
// 1 exports the tree of the match's commit (or --rev) into <out>/tree, applies --patch (Camera's lever: render-side only), puts the playback into that copy's capture hook, and exports the web build;
// 2 checks headless that the file replays there to its own final state, and takes the sim's state at tick --to;
// 3 captures every tick from (from - lead) to `to` at each size, Reduce flashing ON (--normal for off), one browser at a time through the guarded launcher; the page's state at `to` must equal step 2's,
//   or the capture is of another match and the run fails;
// 4 reads the frames with the analyser at both scales and prints the worst.
// Compare readings of the web build with each other only (with a lever and without). This is not a gate, a release record or the desktop's picture.
import { spawnSync } from 'node:child_process';
import { copyFileSync, existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { basename, dirname, join, resolve } from 'node:path';
import { constants as osConstants, setPriority } from 'node:os';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { exportRevision } from './head-export.mjs';
import { captureWindow, patchCapture } from './record-hook.mjs';
import { exportProblems, refusal } from '../lib/export-guard.mjs';

const HERE = dirname(fileURLToPath(import.meta.url));
const ROOT = resolve(HERE, '..', '..');
const V = createRequire(import.meta.url)('./verdict.js');

/** The record of a saved match file's text (a match file, or the "match record:" line of a log). Throws when it is not one. Pure. */
export function readRecord(text) {
  const j = JSON.parse(String(text).trim().replace(/^.*?match record: /s, ''));
  if (j.replayExact === false) throw new Error(`it was made with Orb's dev dials moved (replayExact false), so it does not play back on the data; settings: ${j.settings ?? '?'}`);
  const rp = j.replay || j;
  if (!(Number.isInteger(rp.seed) && Number.isInteger(rp.ticks) && Array.isArray(rp.inputs) && Array.isArray(rp.toggles) && rp.ai)) throw new Error('not a saved match: it needs seed, ticks, inputs, toggles and ai');
  return rp;
}

/** The commit a record names ("3c783a0 2026-12-01" gives "3c783a0"), or ''. Pure. */
export const recordCommit = (rp) => (/^([0-9a-f]{7,40})\b/.exec(String(rp.build || '')) || [])[1] || '';

/** The state record_check.gd printed, or throws with what it said. Pure. */
export function checkedHash(output, tick) {
  const m = new RegExp(`^record check: replays to its final state; state at tick ${tick}: ([0-9a-f]+)`, 'm').exec(String(output));
  if (!m) throw new Error((String(output).split(/\r?\n/).find((l) => l.startsWith('record check:')) || 'the check said nothing').slice(0, 300));
  return m[1];
}

/** The project folder the match's commit is unpacked from: --repo, else the folder this tool sits in. Throws, in plain words, when it is not a git checkout or does not hold the commit. */
export function repoFor(given, own, rev) {
  const dir = resolve(given || own);
  const git = (...a) => spawnSync('git', ['-C', dir, ...a], { encoding: 'utf8', timeout: 60000 });
  if (git('rev-parse', '--git-dir').status !== 0) throw new Error(`${dir} is not a git checkout, so the match's commit cannot be unpacked from it${given ? '' : ' (this copy of the tool is outside the project)'}: give --repo <the project\'s folder>`);
  if (rev && git('cat-file', '-e', `${rev}^{commit}`).status !== 0) throw new Error(`the commit ${rev} is not in ${dir}: fetch it, or give --rev`);
  return dir;
}

function run(cmd, args, opts = {}) {
  const r = spawnSync(cmd, args, { encoding: 'utf8', maxBuffer: 1 << 26, timeout: 3600000, ...opts });
  return { code: r.status, out: `${r.stdout || ''}${r.stderr || ''}${r.error ? r.error.message : ''}` };
}

function main(argv) {
  const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
  if (opt('--session')) process.env.MERIDIAN_SESSION = opt('--session');   // the captures this starts inherit the owner's name
  const file = opt('--file'), out = opt('--out') && resolve(opt('--out'));
  const from = Number(opt('--from')), to = Number(opt('--to'));
  if (!file || !out || !from || !to) { console.error('usage: node tools/flash/match-flash-read.mjs --file <match.json> --from <tick> --to <tick> --out <folder> [--rev <commit>] [--patch <lever.patch>] [--lead 150] [--sizes 960x540,1024x768] [--normal] [--words <page words>] [--build <folder of an earlier run>] [--prepare-only] [--repo <project folder>]'); return 2; }
  const rp = readRecord(readFileSync(file, 'utf8'));
  const win = captureWindow(from, to, Number(opt('--lead', 150)));
  if (to > rp.ticks) throw new Error(`the match is ${rp.ticks} ticks long: there is no tick ${to}`);
  const rev = opt('--rev', recordCommit(rp));
  if (!rev) throw new Error('the record names no commit: give --rev');
  const reduced = !argv.includes('--normal');
  const repo = opt('--build') ? null : repoFor(opt('--repo'), ROOT, rev);   // asked before anything is made, so a wrong folder fails at once
  try { setPriority(process.pid, osConstants.priority.PRIORITY_BELOW_NORMAL); } catch { /* already as low, or not allowed */ }
  mkdirSync(out, { recursive: true });
  const record = join(out, 'match.json');
  writeFileSync(record, JSON.stringify(rp));
  const built = opt('--build') ? resolve(opt('--build')) : out;
  const tree = join(built, 'tree'), site = join(built, 'site');
  const godot = (args) => run(process.platform === 'win32' ? 'C:/Program Files/Git/bin/bash.exe' : 'bash', [join(ROOT, 'tools', 'godot-run.sh').split('\\').join('/'), ...args], { env: { ...process.env, MSYS_NO_PATHCONV: '1', ORB_RUN_DATA: join(built, 'run-data').split('\\').join('/') } });
  if (!opt('--build')) {
    if (existsSync(tree)) throw new Error(`${tree} is there already: give a new --out, or --build ${out} to use it`);
    console.log(`[match-read] the tree of ${rev}`);
    const ex = exportRevision(repo, tree, rev);
    if (!ex.ok) throw new Error(ex.message);
    if (opt('--patch')) {
      const p = run('git', ['-c', 'core.autocrlf=false', '-c', 'core.eol=lf', 'apply', resolve(opt('--patch'))], { cwd: tree, env: { ...process.env, GIT_DIR: join(tree, '.no-git') } });
      if (p.code !== 0) throw new Error(`the lever patch does not apply on ${rev}: ${p.out.slice(0, 300)}`);
      console.log(`[match-read] applied ${basename(opt('--patch'))}`);
    }
    const hook = join(tree, 'render', 'tools', 'flash_capture.gd');
    writeFileSync(hook, patchCapture(readFileSync(hook, 'utf8')));
    mkdirSync(join(tree, 'tools', 'flash'), { recursive: true });
    copyFileSync(join(HERE, 'record_check.gd'), join(tree, 'tools', 'flash', 'record_check.gd'));
    console.log('[match-read] import and web export');
    godot(['--path', tree, '--import']);
    mkdirSync(site, { recursive: true });
    const e = godot(['--path', tree, '--export-release', 'Web', join(site, 'index.html')]);
    if (e.code !== 0 || !existsSync(join(site, 'index.html'))) throw new Error(`the web export failed: ${e.out.split('\n').slice(-8).join('\n')}`);
    const bad = e.out.split(/\r?\n/).filter((l) => /Parse Error|SCRIPT ERROR/.test(l));
    if (bad.length) throw new Error(`the export has script errors: ${bad.slice(0, 3).join(' | ')}`);
    const broken = exportProblems(join(site, 'index.html'), e.out);
    if (broken.length) throw new Error(refusal(broken));
  }
  console.log(`[match-read] replaying the file headless (the whole match, then to tick ${to})`);
  const c = godot(['--path', tree, '--script', 'res://tools/flash/record_check.gd', '--', `--file=${record.split('\\').join('/')}`, `--at=${to}`]);
  const want = checkedHash(c.out, to);
  console.log(`[match-read] it replays to its final state; state at tick ${to}: ${want}`);
  if (argv.includes('--prepare-only')) { console.log(`[match-read] prepared. Capture later with --build ${built}`); return 0; }

  const words = opt('--words', '');
  const rows = [];
  for (const size of opt('--sizes', '960x540,1024x768').split(',')) {
    const [w, h] = size.split('x').map(Number);
    const dir = join(out, `frames-${size}`);
    console.log(`[match-read] capturing ticks ${win.start} to ${to} at ${size}, Reduce flashing ${reduced ? 'on' : 'off'}`);
    const cap = run(process.execPath, [join(HERE, 'capture-web.mjs'), '--dir', site, '--path', `/index.html?flashcap=1${words ? '&' + words : ''}`, '--scenario', 'record', '--record', record, '--check-tick', String(to), '--skip', String(win.skip), '--ticks', String(win.ticks), ...(reduced ? ['--reduced'] : []), '--width', String(w), '--height', String(h), '--out', dir, '--timeout', '3600'], { env: { ...process.env, MSYS_NO_PATHCONV: '1' }, timeout: 5400000 });
    if (cap.code !== 0) throw new Error(`the capture failed: ${cap.out.split('\n').slice(-6).join('\n')}`);
    const meta = JSON.parse(readFileSync(join(dir, 'clip.json'), 'utf8'));
    if (meta.recordHash !== want) throw new Error(`the page's state at tick ${to} (${meta.recordHash || 'none reported'}) is not the headless replay's (${want}): this is a capture of another match`);
    console.log(`[match-read] the page's state at tick ${to} is the headless replay's: it is the match that was played`);
    for (const scale of [1, 2]) {
      const json = join(out, `analysis-${size}-s${scale}.json`);
      run(process.execPath, [join(HERE, 'analyse-frames.js'), dir, '--scale', String(scale), '--json', json]);
      const r = JSON.parse(readFileSync(json, 'utf8'))[0].result;
      rows.push({ size, scale, r, fps: meta.framesPerSecond });
    }
  }
  const worst = rows.reduce((a, b) => (a.r.combined.primary > b.r.combined.primary || (a.r.combined.primary === b.r.combined.primary && a.r.combined.lower >= b.r.combined.lower) ? a : b));
  const lines = [`match ${basename(file)}: seed ${rp.seed}, commit ${rev}${opt('--patch') ? `, with ${basename(opt('--patch'))}` : ''}; ticks ${from}-${to} (read from ${win.start}); Reduce flashing ${reduced ? 'on' : 'off'}; the web build; state at tick ${to} equals the headless replay's`,
    `${'size'.padEnd(10)} scale ${V.HEADER}`, ...rows.map((x) => `${x.size.padEnd(10)} ${String(x.scale).padStart(5)} ${V.columns(x.r)}`),
    `worst: ${worst.size} scale ${worst.scale}: primary ${worst.r.combined.primary}, area 15% lower ${worst.r.combined.lower}, two-second ${worst.r.combined.stricter}, red ${worst.r.red.flashes}; ticks of its worst second about ${worst.r.general.worstSecond.length ? `${win.start + worst.r.general.worstSecond[0].tick - 1}-${win.start + worst.r.general.worstSecond.at(-1).tick - 1}` : '-'}`,
    'A reading of the web build, for comparing with and without a change. Not a gate, not the desktop package.'];
  console.log(lines.join('\n'));
  writeFileSync(join(out, 'reading.txt'), lines.join('\n') + '\n');
  return 0;
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) {
  try { process.exit(main(process.argv.slice(2))); } catch (e) { console.error(`[match-read] FAILED: ${e.message}`); process.exit(1); }
}
