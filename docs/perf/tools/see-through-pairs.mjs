#!/usr/bin/env node
// The see-through bench: main against the park, plain and with the course turned (page args gturn=1), in a quiet window only.
//   node see-through-pairs.mjs --main <site> --park <site> --out <NEW folder> [--reps 2] [--wait-min 180]
// Each run is one frame-bench.mjs run (Tools' guarded browser). VALID only if no Godot process was up before, during or after it (looked every 5 s)
// and frame-bench's own load rule held. An invalid run is taken again while the wait lasts.
import { spawn, spawnSync } from 'node:child_process';
import { appendFileSync, mkdirSync, readFileSync, existsSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { cpus } from 'node:os';

const argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const SITES = { main: opt('--main'), park: opt('--park') };
const OUT = opt('--out');
const REPS = Number(opt('--reps', 2));
if (!SITES.main || !SITES.park || !OUT || existsSync(OUT)) { console.error('usage: node see-through-pairs.mjs --main <site> --park <site> --out <NEW folder>'); process.exit(2); }
mkdirSync(OUT, { recursive: true });
const deadline = Date.now() + Number(opt('--wait-min', 180)) * 60000;
const bench = join(dirname(fileURLToPath(import.meta.url)), 'frame-bench.mjs');
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const godots = () => (spawnSync('tasklist', ['/FO', 'CSV', '/NH'], { encoding: 'utf8' }).stdout || '').split('\n').filter((l) => /^"godot/i.test(l)).length;
const snap = () => cpus().map((c) => c.times);
const load = async () => { const a = snap(); await sleep(3000); const b = snap(); let t = 0, i = 0; b.forEach((x, k) => { const d = (y) => y.user + y.nice + y.sys + y.idle + y.irq; t += d(x) - d(a[k]); i += x.idle - a[k].idle; }); return 100 * (1 - i / (t || 1)); };
const log = (s) => { console.log(s); appendFileSync(join(OUT, 'runs.txt'), s + '\n'); };

async function quiet() {
  while (Date.now() < deadline) {
    if (godots() === 0 && (await load()) < 35) { await sleep(20000); if (godots() === 0) return true; }
    await sleep(15000);
  }
  return false;
}

async function once(name, site, extra) {
  const file = join(OUT, name + '.json');
  let seen = godots();
  const p = spawn(process.execPath, [bench, '--site', site, '--scene', 'mashcity', '--width', '1280', '--height', '720', '--seed', '12345', '--ticks', '600', '--warm', '120', '--warm-tick', '100', '--label', name, '--out', file, ...extra], { stdio: 'ignore' });
  const watch = setInterval(() => { seen = Math.max(seen, godots()); }, 5000);
  const code = await new Promise((r) => p.on('close', r));
  clearInterval(watch);
  seen = Math.max(seen, godots());
  let j = null;
  try { j = JSON.parse(readFileSync(file, 'utf8')); } catch { /* no result */ }
  const valid = !!j && j.valid !== false && !j.error && seen === 0;
  log(`${name}: exit ${code} | load ${j?.loadBefore?.all}%/${j?.loadAfter?.all}%, Godot seen ${seen} | ${valid ? 'VALID' : 'INVALID'}` + (j ? ` | frame p50 ${j.frame_ms?.p50} p95 ${j.frame_ms?.p95} p99 ${j.frame_ms?.p99} | view p50 ${j.view_ms?.p50} | draws ${j.draws?.p50} | ${j.gpu}` : ''));
  return valid;
}

for (let rep = 1; rep <= REPS; rep++) {
  for (const [scene, extra] of [['plain', []], ['gturn', ['--page-args', 'gturn=1']]]) {
    for (const who of rep % 2 ? ['main', 'park'] : ['park', 'main']) {
      for (let attempt = 1; attempt <= 10; attempt++) {
        if (!(await quiet())) { log(`${who}-${scene}-r${rep}: no quiet window before the wait ended`); process.exit(1); }
        if (await once(`${who}-${scene}-r${rep}${attempt > 1 ? `-try${attempt}` : ''}`, SITES[who], extra)) break;
      }
    }
  }
}
log('done');
