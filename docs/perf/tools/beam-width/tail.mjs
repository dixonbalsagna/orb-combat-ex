#!/usr/bin/env node
// The 1-in-20 frame of about 33 ms on main at the flight frame (Performance and Platform, 2026-12-01; the EP's follow-up). Six short runs on the built-in graphics at High keeping every frame time:
// main and park at 720p, then window sizes that move each arm's frame time towards or away from 16.7 ms (one 60 Hz refresh). Waits for a quiet machine before each run (the matrix's rule).
//   node docs/perf/tools/beam-width/tail.mjs --park <site> --main <site> --out <folder> [--max-wait-h 3]
//   node docs/perf/tools/beam-width/tail.mjs --read <folder>      the table again from saved runs
import { spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, readdirSync, readFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { cpuLoad } from '../../../../tools/machine/browser.mjs';

const here = dirname(fileURLToPath(import.meta.url));
const repo = resolve(here, '..', '..', '..', '..');
const argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const READ = opt('--read'), OUT = READ || opt('--out'), PARK = opt('--park'), MAIN = opt('--main'), MAXH = Number(opt('--max-wait-h', 3));
if (!OUT || (!READ && (!PARK || !MAIN))) { console.error('usage: tail.mjs --park <site> --main <site> --out <folder> | --read <folder>'); process.exit(2); }
const RUNS = [['main', '1280x720', 1], ['park', '1280x720', 1], ['main', '1600x900', 1], ['main', '1152x648', 1], ['park', '1152x648', 1], ['main', '1280x720', 2]];
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

if (!READ) {
  mkdirSync(OUT, { recursive: true });
  const godots = () => Number((spawnSync('powershell', ['-NoProfile', '-Command', '(Get-Process Godot* -ErrorAction SilentlyContinue | Measure-Object).Count'], { encoding: 'utf8', timeout: 30000 }).stdout || '0').trim()) || 0;
  const captures = () => { try { return JSON.parse(spawnSync(process.execPath, [join(repo, 'tools', 'machine', 'captures.mjs'), '--json'], { encoding: 'utf8', timeout: 90000 }).stdout).length; } catch { return -1; } };
  const start = Date.now();
  const quiet = async () => {
    let good = 0;
    for (;;) {
      const g = godots(), c = await cpuLoad(3000), k = captures();
      good = g < 8 && c <= 50 && k === 0 ? good + 1 : 0;
      if (good >= 2) return true;
      if (Date.now() - start > MAXH * 3600e3) return false;
      await sleep(good ? 1000 : 60000);
    }
  };
  for (const [arm, size, round] of RUNS) {
    const name = `tail-${arm}-${size}-r${round}`, out = join(OUT, `${name}.json`);
    const valid = () => existsSync(out) && JSON.parse(readFileSync(out, 'utf8')).valid === true;
    for (let attempt = 0; attempt < 3 && !valid(); attempt++) {
      if (!(await quiet())) { console.log(`gave up waiting for a quiet machine at ${name}`); process.exit(3); }
      const x = spawnSync(process.execPath, [join(here, 'measure.mjs'), '--site', resolve(arm === 'main' ? MAIN : PARK), '--label', name, '--scene', 'bwflight', '--gap', '3000', '--q', '2', '--igpu', '--size', size, '--raw', '--out', out], { encoding: 'utf8', timeout: 900000 });
      console.log((x.stdout || x.stderr || '').trim().split('\n').pop().slice(0, 400));
    }
  }
}

// A "long" frame is over 28 ms. before/after: the average interval next to a long one (short neighbours mean the frames were delivered unevenly, not that more work was done). apart: frames between long ones.
console.log('run | valid | mean | p50 | long (>28 ms) | short (<12 ms) | before a long | after a long | apart (median, min, max)');
const avg = (a) => (a.length ? (a.reduce((s, x) => s + x, 0) / a.length).toFixed(1) : '-');
for (const f of readdirSync(OUT).filter((f) => f.startsWith('tail-') && f.endsWith('.json')).sort()) {
  const j = JSON.parse(readFileSync(join(OUT, f), 'utf8')), t = j.paused?.rtt;
  if (!t) { console.log(`${f}: no frame times (${j.failure || ''})`); continue; }
  const long = t.map((x, i) => (x > 28 ? i : -1)).filter((i) => i >= 0);
  const gaps = long.slice(1).map((i, k) => i - long[k]).sort((a, b) => a - b);
  console.log(`${f.slice(5, -5)} | ${j.valid} | ${j.paused.frame_ms.mean} | ${j.paused.frame_ms.p50} | ${long.length} of ${t.length} | ${t.filter((x) => x < 12).length} | ${avg(long.filter((i) => i > 0).map((i) => t[i - 1]))} | ${avg(long.filter((i) => i + 1 < t.length).map((i) => t[i + 1]))} | ${gaps.length ? `${gaps[gaps.length >> 1]}, ${gaps[0]}, ${gaps[gaps.length - 1]}` : '-'}`);
}
