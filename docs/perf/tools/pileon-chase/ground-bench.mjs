#!/usr/bin/env node
// The ground bench (Performance and Platform, 2026-12-21; docs/perf/planet-ground-budget.md): what a new ground piece costs, off against on. Headless release programs, Orb's
// state: the processor's side only (nothing is drawn).
//   node ground-bench.mjs prepare --dir <NEW scratch folder> [--rev HEAD] [--on data/file.json:key.path=<json>]... [--on-patch <file>]...   any time
//        without --on or --on-patch there is one arm, "off" (today), which is the crater baseline
//   node ground-bench.mjs run --dir <that> --out <NEW folder> [--only bones,crater,fly,load] [--reps 2] [--wait-min 15]     the quiet window
//   node ground-bench.mjs read <out folder>
// bones (first): World's column and bed reads on their own (bones_bench.gd), if the tree has them. crater: in open ground and in the densest city, a crater of 600, 1,700, 3,000, 6,100 (the meteor) and 8,320 in turn every 4 s. fly: flat out round the planet, medium and
// big. load: launch to a built match and process memory, small, medium, big, twice each (cold, then cached). All-arms runs take about 30 minutes of quiet (an estimate).
import { spawnSync } from 'node:child_process';
import { appendFileSync, copyFileSync, existsSync, mkdirSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { constants, setPriority } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const repo = resolve(here, '..', '..', '..', '..');
const [cmd, ...argv] = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const all = (n) => argv.flatMap((x, i) => (x === n ? [argv[i + 1]] : []));
const fwd = (p) => resolve(p).split('\\').join('/');
const RADII = '600,1700,3000,6100,8320';

if (cmd === 'read') report(argv[0]);
else if (cmd === 'prepare') {
  const DIR = opt('--dir');
  if (!DIR) usage();
  const on = [...all('--on').flatMap((s) => ['--set', s]), ...all('--on-patch').flatMap((p) => ['--patch', resolve(p)])];
  for (const [name, extra] of on.length ? [['off', []], ['on', on]] : [['off', []]]) {
    const r = spawnSync('node', [join(here, 'prepare.mjs'), '--out', join(DIR, name), '--rev', opt('--rev', 'HEAD'), '--orb-state', '--frame', '--city', '--ground', '--export', '--below-normal', ...extra], { stdio: 'inherit' });
    if (r.status) process.exit(r.status ?? 1);
  }
} else if (cmd === 'run') {
  const DIR = opt('--dir'), OUT = opt('--out'), REPS = Number(opt('--reps', 2)), ONLY = opt('--only', 'bones,crater,fly,load').split(',');
  if (!DIR || !OUT || existsSync(OUT)) usage();
  mkdirSync(OUT, { recursive: true });
  setPriority(0, constants.priority.PRIORITY_BELOW_NORMAL);
  const arms = ['off', 'on'].filter((a) => existsSync(join(DIR, a)));
  const sleep = (ms) => Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, ms);
  const state = () => {
    const r = spawnSync('powershell', ['-NoProfile', '-Command', "(Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average; @(Get-Process | Where-Object { $_.ProcessName -like '*godot*' -or $_.ProcessName -like 'orb-combat-ex*' }).Count"], { encoding: 'utf8' });
    const [load, jobs] = r.stdout.trim().split(/\s+/).map(Number);
    return { load, jobs };
  };
  const deadline = Date.now() + Number(opt('--wait-min', 15)) * 60000;
  const waitQuiet = () => { while (Date.now() < deadline) { const s = state(); if (s.load <= 45 && s.jobs < 8) return; sleep(15000); } };
  const log = (line) => { console.log(line); appendFileSync(join(OUT, 'runs.txt'), line + '\n'); };
  const match = (arm, name, args) => {
    waitQuiet();
    const before = state();
    const r = spawnSync('bash', [fwd(join(repo, 'tools', 'godot-run.sh')), '--program', fwd(join(DIR, arm, 'tree', 'build', 'win', 'orb-combat-ex.exe')), '--', `--out=${fwd(join(OUT, `${name}.csv`))}`, ...args], { env: { ...process.env, ORB_RUN_DATA: fwd(join(DIR, arm, 'data')) }, encoding: 'utf8', maxBuffer: 1 << 26, timeout: 600000 });
    const after = state();
    writeFileSync(join(OUT, `${name}.log`), (r.stdout || '') + (r.stderr || ''));
    const valid = before.load <= 60 && after.load <= 60 && before.jobs < 8 && after.jobs < 8 && existsSync(join(OUT, `${name}.csv`));
    log(`${name}: exit ${r.status} | load ${before.load}%/${after.load}%, Godot ${before.jobs}/${after.jobs} | ${valid ? 'VALID' : 'INVALID'}`);
  };
  log(`started ${new Date().toISOString()}`);
  if (ONLY.includes('bones')) for (const arm of arms) {   // first: the question every other piece waits on (run from the arm's scratch tree)
    const tree = join(DIR, arm, 'tree');
    copyFileSync(join(here, 'bones_bench.gd'), join(tree, 'bones_bench.gd'));
    waitQuiet();
    const before = state();
    const r = spawnSync('bash', [fwd(join(repo, 'tools', 'godot-run.sh')), '--path', fwd(tree), '--script', 'res://bones_bench.gd'], { env: { ...process.env, ORB_RUN_DATA: fwd(join(DIR, arm, 'data')) }, encoding: 'utf8', maxBuffer: 1 << 26, timeout: 600000 });
    const after = state();
    writeFileSync(join(OUT, `bones-${arm}.log`), (r.stdout || '') + (r.stderr || ''));
    for (const line of (r.stdout || '').split(/\r?\n/).filter((l) => l.startsWith('BONES'))) log(`${arm}: ${line}`);
    log(`bones-${arm}: exit ${r.status} | load ${before.load}%/${after.load}% | ${before.load <= 60 && after.load <= 60 ? 'VALID' : 'INVALID'}`);
  }
  // load first: the other scenes leave each arm's planet cache filled, and a cold start must find it empty
  if (ONLY.includes('load')) for (const size of ['small', 'medium', 'big']) for (const arm of arms) for (const pass of ['cold', 'cached']) {
    waitQuiet();
    const json = join(OUT, `load-${size}-${arm}-${pass}.json`);
    if (pass === 'cold') rmSync(join(DIR, arm, 'data'), { recursive: true, force: true });
    const r = spawnSync('node', [join(here, 'size-mem.mjs'), '--folder', join(DIR, arm), '--size', size, '--out', json, '--seconds', '20', '--wait-min', '5'], { encoding: 'utf8', timeout: 900000 });
    log(`load-${size}-${arm}-${pass}: exit ${r.status}`);
  }
  for (let i = 1; i <= REPS; i++) {
    const order = i % 2 ? arms : arms.slice().reverse();
    if (ONLY.includes('crater')) for (const stage of ['open', 'city']) for (const arm of order) {
      match(arm, `crater-${stage}-${arm}-r${i}`, ['--seconds=60', '--mode=brawl', `--stage=${stage}`, '--swing-every=100000000', '--steadyfill', `--crater=${RADII}`]);
    }
    if (ONLY.includes('fly')) for (const size of ['medium', 'big']) for (const arm of order) {
      match(arm, `fly-${size}-${arm}-r${i}`, ['--seconds=60', '--mode=fly', `--size=${size}`, '--steadyfill']);
    }
  }
  report(OUT);
} else usage();

function usage() { console.error('usage: ground-bench.mjs prepare --dir <new> | run --dir <d> --out <new> | read <out>'); process.exit(2); }

function report(dir) {
  const ms = (us) => (us / 1000).toFixed(1);
  const pct = (a, p) => (a.length ? a.slice().sort((x, y) => x - y)[Math.min(a.length - 1, Math.floor((p / 100) * a.length))] : 0);
  const bad = existsSync(join(dir, 'runs.txt')) ? readFileSync(join(dir, 'runs.txt'), 'utf8').split('\n').filter((l) => l.includes('INVALID')).map((l) => l.split(':')[0]) : [];
  const load = (f) => {
    const [head, ...lines] = readFileSync(join(dir, f), 'utf8').trim().split('\n');
    const keys = head.split(',');
    return lines.map((l) => { const v = l.split(','); return Object.fromEntries(keys.map((k, i) => [k, Number(v[i])])); }).slice(120);   // the first two seconds are the warm-up's tail
  };
  const files = readdirSync(dir).filter((f) => f.endsWith('.csv') && !bad.includes(f.replace('.csv', '')));
  const PARTS = ['k_dig', 'k_dmg', 'k_clear', 'k_marks', 'k_waits', 'k_gfield', 'k_visitb', 'k_profile', 'k_vfx', 't_sim', 'f_view'];
  const craters = {};   // "stage arm radius" -> the worst frame of each crater and its 30 after
  for (const f of files.filter((x) => x.startsWith('crater-'))) {
    const [, stage, arm] = f.split('-');
    const rows = load(f);
    const med = pct(rows.map((r) => r.f_all), 50);
    rows.forEach((r, i) => {
      if (!r.k_crater_r) return;
      const win = rows.slice(i, i + 31);
      const worst = win.reduce((a, b) => (b.f_all > a.f_all ? b : a));
      const key = `${stage} ${arm} ${String(r.k_crater_r).padStart(5)}`;
      (craters[key] ||= []).push({ worst: worst.f_all, over: win.reduce((s, x) => s + Math.max(0, x.f_all - med), 0), med, down: r.k_crater_down, got: r.k_crater_got, parts: Object.fromEntries(PARTS.map((p) => [p, Math.max(...win.map((x) => x[p] || 0))])) });
    });
  }
  if (Object.keys(craters).length) {
    console.log('\n== craters (ms): the worst frame in the 31 from the dig, p50 over the craters; time over the median frame summed; each part\'s own worst frame');
    console.log(`stage arm radius   n  worst  worst-max  over-sum  fell  ${PARTS.join('  ')}`);
    for (const k of Object.keys(craters).sort()) {
      const c = craters[k];
      console.log(`${k.padEnd(18)} ${String(c.length).padStart(2)}  ${ms(pct(c.map((x) => x.worst), 50)).padStart(5)}  ${ms(Math.max(...c.map((x) => x.worst))).padStart(9)}  ${ms(pct(c.map((x) => x.over), 50)).padStart(8)}  ${String(pct(c.map((x) => x.down), 50)).padStart(4)}  ${PARTS.map((p) => ms(pct(c.map((x) => x.parts[p]), 50)).padStart(p.length)).join('  ')}`);
    }
  }
  const fly = {};
  for (const f of files.filter((x) => x.startsWith('fly-'))) {
    const [, size, arm] = f.split('-');
    (fly[`${size} ${arm}`] ||= []).push(...load(f));
  }
  if (Object.keys(fly).length) {
    console.log('\n== flying (ms), fill pinned: for off against on only, not what a player gets');
    for (const k of Object.keys(fly).sort()) {
      const r = fly[k];
      console.log(`${k.padEnd(12)} ` + ['f_all', 'f_view', 'v_tiles', 't_sim'].map((p) => `${p} p50 ${ms(pct(r.map((x) => x[p]), 50))} p95 ${ms(pct(r.map((x) => x[p]), 95))} p99 ${ms(pct(r.map((x) => x[p]), 99))}`).join(' | '));
    }
  }
  const loads = readdirSync(dir).filter((f) => /^load-.*\.json$/.test(f)).sort();
  if (loads.length) {
    console.log('\n== load: launch to a built match (s), process private memory when built and at its highest (MB)');
    for (const f of loads) {
      const j = JSON.parse(readFileSync(join(dir, f), 'utf8'));
      console.log(`${f.replace('.json', '').padEnd(28)} ${j.launchToBuiltMs ? (j.launchToBuiltMs / 1000).toFixed(1) : '?'} s  ${j.atBuiltPrivateMB ?? '?'} MB  max ${j.maxPrivateMB} MB${j.valid ? '' : '  INVALID'}`);
    }
  }
}
