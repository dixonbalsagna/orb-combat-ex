#!/usr/bin/env node
// The second beam-width reading (Performance and Platform, 2026-12-01): the wide beams have landed, so the question is what VFX's cut (beam-width-cost) and carry-on look (carryon-look) leave. Four web
// builds of one commit (prepare2.mjs): off (wide beams not drawn, a scratch stand-in for "main without them"), wide (main as it is), cost (+ beam-width-cost), carry (+ cost + carryon-look). Only in a quiet window
// the EP names. Each run waits for a quiet machine (under 8 Godot jobs, load at most 50%, no capture browser) and is repeated (up to twice) if it comes out invalid. One browser at a time.
//   node docs/perf/tools/beam-width/matrix-cost.mjs --off <site> --wide <site> --cost <site> [--carry <site>] --out <folder> [--only substring] [--list] [--max-wait-h 6]
// Groups (names: <group>-<igpu|dgpu>-q<level>-r<round>-<flight|struggle>-<arm>):
//   a      the ask: the built-in graphics at three levels, card High; off, wide, cost; two rounds on the built-in graphics with the order turned round
//   lay3, lay5, lay6, lay0   BeamView's prisms left out of the picture (bits: 1 sheath, 2 body, 4 core): 3 = no core, 5 = no body, 6 = no sheath, 0 = none; wide and cost, built-in High, flight
//   hid    BeamView hidden altogether (the beam's whole share); wide and cost, built-in High, flight and struggle
//   str    the beam as a stream (the trial's second switch); off, wide, cost; built-in High
//   car    the carry-on frame (the beam 0.7 s old, its front stopped); cost and carry; built-in High and card High
import { spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, appendFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { cpuLoad } from '../../../../tools/machine/browser.mjs';

const here = dirname(fileURLToPath(import.meta.url));
const repo = resolve(here, '..', '..', '..', '..');
const argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const SITES = { off: opt('--off'), wide: opt('--wide'), cost: opt('--cost'), carry: opt('--carry') };
const OUT = opt('--out'), ONLY = opt('--only'), MAXH = Number(opt('--max-wait-h', 6)), LIST = argv.includes('--list');
const GAP = { flight: '3000', struggle: '6000' };
if (!LIST && (!OUT || !SITES.off || !SITES.wide || !SITES.cost)) { console.error('usage: matrix-cost.mjs --off <site> --wide <site> --cost <site> [--carry <site>] --out <folder>'); process.exit(2); }
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

const plan = [];
const add = ({ group, igpu = true, q = 2, round = 1, scene, arm, extra = [] }) => {
  const name = `${group}-${igpu ? 'igpu' : 'dgpu'}-q${q}-r${round}-${scene}-${arm}`;
  plan.push({ name, arm, args: ['--label', name, '--scene', `bw${scene}`, '--gap', GAP[scene], '--q', String(q), ...(igpu ? ['--igpu'] : []), ...extra] });
};
const order = (arms, round) => (round % 2 ? arms : [...arms].reverse());
const both = (o, arms) => { for (const arm of order(arms, o.round || 1)) add({ ...o, arm }); };
const SCENES = ['flight', 'struggle'];
// the ask
for (const q of [2, 1, 0]) for (const scene of SCENES) both({ group: 'a', q, scene }, ['off', 'wide', 'cost']);
for (const scene of SCENES) both({ group: 'a', igpu: false, scene }, ['off', 'wide', 'cost']);
for (const q of [2, 1, 0]) for (const scene of SCENES) both({ group: 'a', q, round: 2, scene }, ['off', 'wide', 'cost']);
// where the cost sits
for (const mask of [3, 5, 6, 0]) both({ group: `lay${mask}`, scene: 'flight', extra: ['--layers', String(mask)] }, ['wide', 'cost']);
for (const scene of SCENES) both({ group: 'hid', scene, extra: ['--hide', '1'] }, ['wide', 'cost']);
for (const scene of SCENES) both({ group: 'str', scene, extra: ['--seg', '1'] }, ['off', 'wide', 'cost']);
// the carry-on (runs only with --carry): the beam 0.7 s old, its front stopped
if (SITES.carry || LIST) {
  both({ group: 'car', scene: 'flight', extra: ['--t', '0.7'] }, ['cost', 'carry']);
  both({ group: 'car', igpu: false, scene: 'flight', extra: ['--t', '0.7'] }, ['cost', 'carry']);
  both({ group: 'car', round: 2, scene: 'flight', extra: ['--t', '0.7'] }, ['cost', 'carry']);
}

if (LIST) { for (const r of plan) console.log(r.name, r.args.slice(2).join(' ')); console.log(`${plan.length} runs`); process.exit(0); }
mkdirSync(OUT, { recursive: true });
const site = Object.fromEntries(Object.entries(SITES).filter(([, v]) => v).map(([k, v]) => [k, resolve(v)]));
const godots = () => Number((spawnSync('powershell', ['-NoProfile', '-Command', '(Get-Process Godot* -ErrorAction SilentlyContinue | Measure-Object).Count'], { encoding: 'utf8', timeout: 30000 }).stdout || '0').trim()) || 0;
const captures = () => { try { return JSON.parse(spawnSync(process.execPath, [join(repo, 'tools', 'machine', 'captures.mjs'), '--json'], { encoding: 'utf8', timeout: 90000 }).stdout).length; } catch { return -1; } };
const log = (m) => { console.log(m); appendFileSync(join(OUT, 'matrix.log'), `${new Date().toISOString()} ${m}\n`); };
async function quiet() {
  let good = 0;
  const start = Date.now();   // the limit is for one wait, not for the whole batch
  for (;;) {
    const g = godots(), c = await cpuLoad(3000), k = captures();
    if (g < 8 && c <= 50 && k === 0) good++; else good = 0;
    if (good >= 2) return true;
    if (!good && Date.now() - start > MAXH * 3600e3) return false;
    await sleep(good ? 1000 : 60000);
  }
}
for (const r of plan) {
  if (ONLY && !r.name.includes(ONLY)) continue;
  if (!site[r.arm]) { log(`${r.name}: no site for the arm, skipped`); continue; }
  const out = join(OUT, `${r.name}.json`);
  const valid = () => { try { return JSON.parse(readFileSync(out, 'utf8')).valid === true; } catch { return false; } };
  if (existsSync(out) && valid()) { log(`${r.name}: already valid`); continue; }
  for (let attempt = 0; attempt < 3 && !valid(); attempt++) {
    if (!(await quiet())) { log(`gave up waiting for a quiet machine at ${r.name}`); process.exit(3); }
    const shot = ['a-', 'car', 'lay', 'hid'].some((g) => r.name.startsWith(g)) ? ['--shot', join(OUT, 'frames', `${r.name}.png`)] : [];
    const x = spawnSync(process.execPath, [join(here, 'measure.mjs'), '--site', site[r.arm], ...r.args, ...shot, '--out', out], { encoding: 'utf8', timeout: 900000 });
    log(`${r.name} :: ${(x.stdout || x.stderr || '').trim().split('\n').pop().slice(0, 500)}`);
  }
}
log(`beam-width cost runs done: ${plan.length} in the plan`);
