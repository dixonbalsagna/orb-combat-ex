#!/usr/bin/env node
// A scratch tree for the Pile-On chase (Performance and Platform, 2026-12-10): one commit, the switches Orb's private LAN build of fdc0ed4d carried (its build record), the chase
// scripts, imported through tools/godot-run.sh. Never touches the working tree.
//   node docs/perf/tools/pileon-chase/prepare.mjs --out <NEW scratch folder> [--rev fdc0ed4dc] [--patch <file>]... [--export]
// --export also makes the release program (as Orb's build is) with an override.cfg beside it that runs the chase: run it with
//   bash tools/godot-run.sh --program <out>/tree/build/win/orb-combat-ex.exe -- --out=<file> [--ticks=N]
import { spawnSync } from 'node:child_process';
import os from 'node:os';
import { copyFileSync, existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const repo = resolve(here, '..', '..', '..', '..');
const argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const OUT = opt('--out'), REV = opt('--rev', 'fdc0ed4dc');
if (!OUT) { console.error('usage: prepare.mjs --out <new folder> [--rev <commit>]'); process.exit(2); }
const out = resolve(OUT), tree = join(out, 'tree');
if (existsSync(tree)) { console.error('--out must be new'); process.exit(2); }
mkdirSync(tree, { recursive: true });
if (argv.includes('--below-normal')) os.setPriority(0, os.constants.priority.PRIORITY_BELOW_NORMAL);   // the children (import, export) inherit it: other sessions' gates keep their time
const a = spawnSync(`git -C "${repo}" -c core.autocrlf=false archive ${REV} | tar -x`, { cwd: tree, shell: true, encoding: 'utf8' });
if (a.status) throw new Error('git archive failed: ' + a.stderr);

let ROWS = ['reduced_pan_cap', 'brawl_hits', 'reduced_layout_calm', 'music', 'landmark_swing', 'look_profiles', 'beam_trial', 'grab_charge', 'ballistic_shots', 'flee_rules', 'beam_segments', 'well', 'fast_settle'];
const table = JSON.parse(readFileSync(join(tree, 'tools', 'trial-switches.json'), 'utf8')).rows;
// --all-rows: every row of the trial table at this commit (Orb's build of e3e70894 has them all on); --off a,b: all but these (the rooftop switches off, say)
if (argv.includes('--all-rows')) ROWS = table.map((r) => r.id).filter((id) => !(opt('--off', '').split(',')).includes(id));
const flip = (file, path, to) => {
  const f = join(tree, file), j = JSON.parse(readFileSync(f, 'utf8'));
  let o = j;
  for (const k of path.slice(0, -1)) o = o[k];
  o[path[path.length - 1]] = to;
  writeFileSync(f, JSON.stringify(j, null, 2));
};
// --orb-state: Orb's full state as Tools' tools/orb-state.mjs sets it (every trial row plus --lan's rows), run from the repo's own copy on the scratch tree; the rev must be one whose trial list that copy reads (HEAD)
if (argv.includes('--orb-state')) {
  const s = spawnSync('node', [join(repo, 'tools', 'orb-state.mjs'), tree], { encoding: 'utf8' });
  if (s.status) throw new Error('orb-state failed: ' + s.stdout + s.stderr);
  console.log((s.stdout || '').trim().split('\n').pop());
  ROWS = [];
}
for (const id of ROWS) {
  const r = table.find((x) => x.id === id);
  if (!r) throw new Error('no switch row ' + id);
  flip(r.file, r.path, r.to);
  for (const m of r.more || []) flip(m.file || r.file, m.path, m.to);
}
flip('data/fight/horde.json', ['enabled'], true);
flip('data/biomes/dials.json', ['enabled'], true);
// --set data/file.json:key.path=<json> (repeatable): a switch no trial row holds yet (the crash-through bench turns the walls and the meet on this way)
for (const spec of argv.map((x, i) => (x === '--set' ? argv[i + 1] : '')).filter(Boolean)) {
  const m = spec.match(/^([^:]+):([^=]+)=(.+)$/);
  if (!m) throw new Error('--set wants file:key.path=value, got ' + spec);
  flip(m[1], m[2].split('.'), JSON.parse(m[3]));
}
for (const p of argv.map((x, i) => (x === '--patch' ? argv[i + 1] : '')).filter(Boolean)) {
  const r = spawnSync('git', ['-c', 'core.autocrlf=false', '-c', 'core.eol=lf', 'apply', resolve(p)], { cwd: tree, encoding: 'utf8' });
  if (r.status) throw new Error('patch failed: ' + p + ' ' + r.stderr);
}
for (const p of argv.map((x, i) => (x === '--unpatch' ? argv[i + 1] : '')).filter(Boolean)) {   // a patch taken back out (a landed fix, off)
  const r = spawnSync('git', ['-c', 'core.autocrlf=false', '-c', 'core.eol=lf', 'apply', '-R', resolve(p)], { cwd: tree, encoding: 'utf8' });
  if (r.status) throw new Error('unpatch failed: ' + p + ' ' + r.stderr);
}
for (const n of ['chase_pad.gd', 'chase_bench.gd', 'chase_run.gd', 'chase_auto.gd']) copyFileSync(join(here, n), join(tree, n));
if (argv.includes('--frame')) {   // the frame timers and the driver (hook-frame.mjs, chase_frame.gd)
  const h = spawnSync('node', [join(here, 'hook-frame.mjs'), tree], { encoding: 'utf8' });
  if (h.status) throw new Error('hook-frame failed: ' + h.stderr);
  copyFileSync(join(here, 'chase_frame.gd'), join(tree, 'chase_frame.gd'));
  const c = spawnSync('node', [join(here, 'hook-count.mjs'), tree], { encoding: 'utf8' });   // the work counts (n_*)
  if (c.status) throw new Error('hook-count failed: ' + c.stderr);
  if (argv.includes('--sim')) {   // the sim step split by part, a row a tick (hook-sim.mjs)
    const more = argv.flatMap((x, i) => (x === '--sim-fn' ? ['--fn', argv[i + 1]] : []));
    const k = spawnSync('node', [join(here, 'hook-sim.mjs'), tree, ...more], { encoding: 'utf8' });
    if (k.status) throw new Error('hook-sim failed: ' + k.stderr);
  }
  if (argv.includes('--join')) {   // a second player joining, and the pose bake's timers (hook-join.mjs)
    const k = spawnSync('node', [join(here, 'hook-join.mjs'), tree], { encoding: 'utf8' });
    if (k.status) throw new Error('hook-join failed: ' + k.stderr);
  }
  if (argv.includes('--spike')) {   // the half-second slow frames: timers on the scheduled reads (hook-spike.mjs)
    const k = spawnSync('node', [join(here, 'hook-spike.mjs'), tree], { encoding: 'utf8' });
    if (k.status) throw new Error('hook-spike failed: ' + k.stderr);
  }
  if (argv.includes('--city')) {   // frame drops while turning, a city against open country: staging, asked swings and timers (hook-city.mjs)
    const k = spawnSync('node', [join(here, 'hook-city.mjs'), tree], { encoding: 'utf8' });
    if (k.status) throw new Error('hook-city failed: ' + k.stderr);
  }
  if (argv.includes('--ground')) {   // the ground at a big crater and in flight, and the staged craters (hook-ground.mjs, crater_stage.gd; with --city, not --crash)
    const g = spawnSync('node', [join(here, 'hook-ground.mjs'), tree], { encoding: 'utf8' });
    if (g.status) throw new Error('hook-ground failed: ' + g.stderr);
  }
  if (argv.includes('--strip')) {   // the partner strip forced open in a two-seat Pile-On (hook-strip.mjs, chase_strip.gd; not with --crash)
    const t = spawnSync('node', [join(here, 'hook-strip.mjs'), tree], { encoding: 'utf8' });
    if (t.status) throw new Error('hook-strip failed: ' + t.stderr);
  }
  if (argv.includes('--crash')) {   // the meet's and the walls' cost by piece, and the staged volleys (hook-crash.mjs, crash_volley.gd)
    const k = spawnSync('node', [join(here, 'hook-crash.mjs'), tree], { encoding: 'utf8' });
    if (k.status) throw new Error('hook-crash failed: ' + k.stderr);
  }
  if (argv.includes('--beam')) {   // a stage-6 beam in the pack (hook-beam.mjs; give np-c-beams.patch with --patch), --juggle with the juggle on
    const k = spawnSync('node', [join(here, 'hook-beam.mjs'), tree, ...(argv.includes('--juggle') ? ['--juggle'] : [])], { encoding: 'utf8' });
    if (k.status) throw new Error('hook-beam failed: ' + k.stderr);
  }
  if (argv.includes('--stall')) {   // the stall hook: HUD and audio split three ways, cue ids, sounds rendered on first play (hook-stall.mjs)
    const k = spawnSync('node', [join(here, 'hook-stall.mjs'), tree], { encoding: 'utf8' });
    if (k.status) throw new Error('hook-stall failed: ' + k.stderr);
  }
}
const imp = spawnSync('bash', ['tools/godot-run.sh', '--path', '.', '--import'], { cwd: tree, env: { ...process.env, ORB_RUN_DATA: join(out, 'data').split('\\').join('/') }, encoding: 'utf8', maxBuffer: 1 << 26, timeout: 600000 });
writeFileSync(join(out, 'import.log'), (imp.stdout || '') + (imp.stderr || ''));
console.log(`prepared ${REV} with ${ROWS.length} trial rows, the horde and the dials; import exit ${imp.status}`);
if (argv.includes('--export') && !imp.status) {
  mkdirSync(join(tree, 'build', 'win'), { recursive: true });
  // as the private LAN build: net/ is packed, net/tools/ is not
  const presets = join(tree, 'export_presets.cfg');
  writeFileSync(presets, readFileSync(presets, 'utf8').replaceAll('exclude_filter="net/*, ', 'exclude_filter="net/tools/*, '));
  const exp = spawnSync('bash', ['tools/godot-run.sh', '--path', '.', '--export-release', 'Windows Desktop', 'build/win/orb-combat-ex.exe'], { cwd: tree, env: { ...process.env, ORB_RUN_DATA: join(out, 'data').split('\\').join('/') }, encoding: 'utf8', maxBuffer: 1 << 26, timeout: 900000 });
  writeFileSync(join(out, 'export.log'), (exp.stdout || '') + (exp.stderr || ''));
  const exe = join(tree, 'build', 'win', 'orb-combat-ex.exe');
  if (!existsSync(exe)) { console.error('export failed'); process.exit(1); }
  // the autoload that runs the chase when the program is started: only in this scratch folder
  writeFileSync(join(tree, 'build', 'win', 'override.cfg'), `[autoload]\n\nOcxChase="*${join(tree, argv.includes('--frame') ? 'chase_frame.gd' : 'chase_auto.gd').split('\\').join('/')}"\n`);
  console.log('exported ' + exe);
}
process.exit(imp.status ? 1 : 0);
