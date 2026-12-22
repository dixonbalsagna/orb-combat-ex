#!/usr/bin/env node
// The beam-width cost runs (Performance and Platform, 2026-11-30): main against VFX's park, side by side (the order swapped every round), the most wanted numbers first. Only in a quiet window the
// EP names. Each run waits for a quiet machine (under 4 Godot jobs, load at most 50%, no capture browser) and is run again (up to twice) if it comes out invalid. One browser at a time.
//   node docs/perf/tools/beam-width/matrix.mjs --park <site> --main <site> --out <folder> [--gap-flight N] [--gap-struggle N] [--max-wait-h 6] [--only substring] [--list]
import { spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, appendFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { cpuLoad } from '../../../../tools/machine/browser.mjs';

const here = dirname(fileURLToPath(import.meta.url));
const repo = resolve(here, '..', '..', '..', '..');
const argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const PARK = opt('--park'), MAIN = opt('--main'), OUT = opt('--out'), ONLY = opt('--only'), MAXH = Number(opt('--max-wait-h', 6)), LIST = argv.includes('--list');
const GAP = { flight: opt('--gap-flight', '3000'), struggle: opt('--gap-struggle', '6000') };
if (!LIST && (!PARK || !MAIN || !OUT)) { console.error('usage: matrix.mjs --park <site> --main <site> --out <folder>'); process.exit(2); }
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

const plan = [];
const add = ({ group, igpu = true, q = 2, round = 1, scene, arm, extra = [] }) => {
  const name = `${group}-${igpu ? 'igpu' : 'dgpu'}-q${q}-r${round}-${scene}-${arm}`;
  plan.push({ name, arm, args: ['--label', name, '--scene', `bw${scene}`, '--gap', GAP[scene], '--q', String(q), ...(igpu ? ['--igpu'] : []), ...extra] });
};
const pair = (round) => (round % 2 ? ['main', 'park'] : ['park', 'main']);
const both = (o) => { for (const arm of pair(o.round || 1)) add({ ...o, arm }); };
const SCENES = ['flight', 'struggle'];
// 1. the ask: the built-in graphics at three levels, card High; two rounds
for (const scene of SCENES) both({ group: 'a', q: 2, scene });
for (const q of [1, 0]) for (const scene of SCENES) both({ group: 'a', q, scene });
for (const scene of SCENES) both({ group: 'a', igpu: false, scene });
for (const q of [2, 1, 0]) for (const scene of SCENES) both({ group: 'a', q, round: 2, scene });
for (const scene of SCENES) both({ group: 'a', igpu: false, round: 2, scene });
// 2. what BeamView's whole picture costs in the same frame (it hidden), so the added milliseconds can be set beside the beam's own
for (const scene of SCENES) both({ group: 'hidden', scene, extra: ['--hide', '1'] });
// 3. the beam as a stream (Orb's build has that switch too), a bigger window, normal flashing, and tier 2 (where today's beams are thinner)
for (const round of [1, 2]) {
  for (const scene of SCENES) both({ group: 'stream', round, scene, extra: ['--seg', '1'] });
  for (const scene of SCENES) both({ group: '1080p', round, scene, extra: ['--size', '1920x1080'] });
}
both({ group: 'normal', scene: 'flight', extra: ['--normal'] });
both({ group: 'tier2', scene: 'flight', extra: ['--tier', '2'] });

if (LIST) { for (const r of plan) console.log(r.name, r.args.slice(2).join(' ')); console.log(`${plan.length} runs`); process.exit(0); }
mkdirSync(OUT, { recursive: true });
const site = { main: resolve(MAIN), park: resolve(PARK) };
const godots = () => Number((spawnSync('powershell', ['-NoProfile', '-Command', '(Get-Process Godot* -ErrorAction SilentlyContinue | Measure-Object).Count'], { encoding: 'utf8', timeout: 30000 }).stdout || '0').trim()) || 0;
const captures = () => { try { return JSON.parse(spawnSync(process.execPath, [join(repo, 'tools', 'machine', 'captures.mjs'), '--json'], { encoding: 'utf8', timeout: 90000 }).stdout).length; } catch { return -1; } };
const log = (m) => { console.log(m); appendFileSync(join(OUT, 'matrix.log'), `${new Date().toISOString()} ${m}\n`); };
const start = Date.now();
async function quiet() {
  let good = 0;
  for (;;) {
    const g = godots(), c = await cpuLoad(3000), k = captures();
    if (g < 8 && c <= 50 && k === 0) good++; else good = 0;
    if (good >= 2) return true;
    if (Date.now() - start > MAXH * 3600e3) return false;
    await sleep(good ? 1000 : 60000);
  }
}
for (const r of plan) {
  if (ONLY && !r.name.includes(ONLY)) continue;
  const out = join(OUT, `${r.name}.json`);
  const valid = () => { try { return JSON.parse(readFileSync(out, 'utf8')).valid === true; } catch { return false; } };
  if (existsSync(out) && valid()) { log(`${r.name}: already valid`); continue; }
  for (let attempt = 0; attempt < 3 && !valid(); attempt++) {
    if (!(await quiet())) { log(`gave up waiting for a quiet machine at ${r.name}`); process.exit(3); }
    const shot = r.name.endsWith('-main') || r.name.endsWith('-park') ? ['--shot', join(OUT, 'frames', `${r.name}.png`)] : [];
    const x = spawnSync(process.execPath, [join(here, 'measure.mjs'), '--site', site[r.arm], ...r.args, ...shot, '--out', out], { encoding: 'utf8', timeout: 900000 });
    log(`${r.name} :: ${(x.stdout || x.stderr || '').trim().split('\n').pop().slice(0, 500)}`);
  }
}
log(`beam-width runs done: ${plan.length} in the plan`);
