#!/usr/bin/env node
// The partner strip in a network Pile-On (Performance and Platform, 2026-12-21; docs/perf/partner-strip-scene.md).
//   node strip-bench.mjs prepare --dir <NEW scratch folder> [--rev HEAD] [--set file:key.path=value]...   any time: the next copy's rows go in as --set
//   node strip-bench.mjs run --dir <that> --out <NEW folder> [--window] [--reps 3] [--wait-min 15]        the quiet window, about 12 minutes
//   node strip-bench.mjs read <out folder>
// Arms, one match each and the same match in all: shut, live (the one that matters: the strip is meant to be live) and still (today's build). --window goes through
// tools/machine/window-guard.mjs with --staged-bench (Tools' flag); without it the run is headless, the processor's side only, and is reported as PART.
import { spawnSync } from 'node:child_process';
import { appendFileSync, existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { constants, setPriority } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const repo = resolve(here, '..', '..', '..', '..');
const [cmd, ...argv] = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const fwd = (p) => resolve(p).split('\\').join('/');
const ARMS = ['shut', 'live', 'still'];
const PAIRS = [['live', 'shut', 'the strip live'], ['still', 'shut', 'the strip held still, as the build does under Reduce flashing today']];

if (cmd === 'prepare') {
  const sets = argv.flatMap((x, i) => (x === '--set' ? ['--set', argv[i + 1]] : []));
  const r = spawnSync('node', [join(here, 'prepare.mjs'), '--out', opt('--dir'), '--rev', opt('--rev', 'HEAD'), '--orb-state', '--frame', '--city', '--strip', '--export', '--below-normal', ...sets], { stdio: 'inherit' });
  process.exit(r.status ?? 1);
} else if (cmd === 'run') {
  const DIR = opt('--dir'), OUT = opt('--out'), REPS = Number(opt('--reps', 3)), WINDOW = argv.includes('--window');
  if (!DIR || !OUT || existsSync(OUT)) { console.error('--dir <prepared> and --out <NEW folder> are needed'); process.exit(2); }
  mkdirSync(OUT, { recursive: true });
  setPriority(0, constants.priority.PRIORITY_BELOW_NORMAL);
  const sleep = (ms) => Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, ms);
  const state = () => {
    const r = spawnSync('powershell', ['-NoProfile', '-Command', "(Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average; @(Get-Process | Where-Object { $_.ProcessName -like '*godot*' -or $_.ProcessName -like 'orb-combat-ex*' }).Count"], { encoding: 'utf8' });
    const [load, jobs] = r.stdout.trim().split(/\s+/).map(Number);
    return { load, jobs };
  };
  const deadline = Date.now() + Number(opt('--wait-min', 15)) * 60000;
  const quiet = () => { const s = state(); return s.load <= 45 && s.jobs < 8; };
  const waitQuiet = () => { while (Date.now() < deadline && !quiet()) sleep(15000); };
  const exe = fwd(join(DIR, 'tree', 'build', 'win', 'orb-combat-ex.exe'));
  const env = { ...process.env, ORB_RUN_DATA: fwd(join(DIR, 'data')) };
  writeFileSync(join(OUT, 'runs.txt'), `started ${new Date().toISOString()} ${WINDOW ? 'windowed' : 'headless'}\n`);
  for (let i = 1; i <= REPS; i++) {
    for (const arm of i % 2 ? ARMS : ARMS.slice().reverse()) {
      const name = `${arm}-r${i}`;
      const args = [`--out=${fwd(join(OUT, `${name}.csv`))}`, '--seconds=60', '--mode=brawl', '--stage=city', '--lan', '--apart=6000', `--strip=${arm}`];
      waitQuiet();
      const before = state();
      const r = WINDOW
        ? spawnSync('node', [join(repo, 'tools', 'machine', 'window-guard.mjs'), '--limit', '300', '--proof', fwd(join(DIR, `proof-${name}.json`)), '--', '--program', exe, '--', ...args, '--screen=2560x1440', '--staged-bench'], { cwd: repo, env, encoding: 'utf8', maxBuffer: 1 << 26, timeout: 400000 })
        : spawnSync('bash', [fwd(join(repo, 'tools', 'godot-run.sh')), '--program', exe, '--', ...args], { env, encoding: 'utf8', maxBuffer: 1 << 26, timeout: 400000 });
      const after = state();
      writeFileSync(join(OUT, `${name}.log`), (r.stdout || '') + (r.stderr || ''));
      const valid = before.load <= 60 && after.load <= 60 && before.jobs < 8 && after.jobs < 8 && existsSync(join(OUT, `${name}.csv`));
      const line = `${name}: exit ${r.status} | load ${before.load}%/${after.load}%, Godot ${before.jobs}/${after.jobs} | ${valid ? 'VALID' : 'INVALID'}`;
      console.log(line);
      appendFileSync(join(OUT, 'runs.txt'), line + '\n');
    }
  }
  report(OUT);
} else if (cmd === 'read') report(argv[0]);
else { console.error('usage: strip-bench.mjs prepare|run|read'); process.exit(2); }

function report(dir) {
  const ms = (us) => (us / 1000).toFixed(1);
  const pct = (a, p) => (a.length ? a.slice().sort((x, y) => x - y)[Math.min(a.length - 1, Math.floor((p / 100) * a.length))] : 0);
  const load = (name) => {
    const f = join(dir, `${name}.csv`);
    if (!existsSync(f)) return null;
    const [head, ...lines] = readFileSync(f, 'utf8').trim().split('\n');
    const keys = head.split(',');
    return lines.map((l) => { const v = l.split(','); return Object.fromEntries(keys.map((k, i) => [k, Number(v[i])])); });
  };
  const bad = existsSync(join(dir, 'runs.txt')) ? readFileSync(join(dir, 'runs.txt'), 'utf8').split('\n').filter((l) => l.includes('INVALID')).map((l) => l.split(':')[0]) : [];
  for (const [open, shut, what] of PAIRS) {
    console.log(`\n== ${open} against ${shut}: ${what}`);
    const all = { f_all: [], f_view: [], wall_us: [] }, base = { f_all: [], f_view: [], wall_us: [] };
    let moved = 0, blocked = 0;
    const same = (x, y) => x.k_camx === y.k_camx && x.k_camy === y.k_camy && x.k_camz === y.k_camz;   // the main camera: a tick that differs is not the same picture
    for (let i = 1; i <= 9; i++) {
      const a = load(`${open}-r${i}`), b = load(`${shut}-r${i}`);
      if (!a || !b || bad.includes(`${open}-r${i}`) || bad.includes(`${shut}-r${i}`)) continue;
      const at = new Map(b.map((r) => [r.tick, r]));   // the same match: frames pair by tick
      const openings = a.filter((r, k) => r.k_open && !(k && a[k - 1].k_open));
      for (const r of a) {
        if (!r.k_open || !at.has(r.tick)) continue;
        if (r.k_blocked) { blocked++; continue; }
        if (!same(r, at.get(r.tick))) { moved++; continue; }
        for (const k of Object.keys(all)) { all[k].push(r[k]); base[k].push(at.get(r.tick)[k]); }
      }
      console.log(`run ${i}: ${openings.length} openings; opening frame (strip's own draw, whole frame against the same tick shut): `
        + openings.map((r) => `${ms(r.k_inset)}, ${ms(r.f_all)} v ${at.has(r.tick) ? ms(at.get(r.tick).f_all) : '?'}`).join(' | '));
    }
    console.log(`open ticks used ${all.f_all.length}; dropped: ${moved} with a different main camera, ${blocked} with the strip refused by the flash register`);
    if (!all.f_all.length) { console.log('no valid pair'); continue; }
    for (const [k, label] of [['f_all', 'processor frame'], ['f_view', 'view update'], ['wall_us', 'frame to frame']]) {
      console.log(`${label.padEnd(16)} while open: p50 ${ms(pct(all[k], 50))} against ${ms(pct(base[k], 50))}, p95 ${ms(pct(all[k], 95))} against ${ms(pct(base[k], 95))}; mean cost ${ms(all[k].reduce((s, v, j) => s + v - base[k][j], 0) / all[k].length)}`);
    }
    const missed = (a) => a.filter((v) => v > 20000).length;   // a frame 20 ms or more after the last: one missed at 60 a second
    console.log(`frames missed at 60 while open: ${missed(all.wall_us)} of ${all.wall_us.length}, against ${missed(base.wall_us)} on the same ticks shut`);
  }
}
