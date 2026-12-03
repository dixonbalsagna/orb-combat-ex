// Runs count_match.gd over planets, seeds and both stagings, each case twice, N at a time at below-normal priority, then tables it (Performance and Platform).
//   node docs/perf/tools/crater-floor/run.mjs --tree <hooked scratch tree> --out <folder> [--jobs 2] [--ticks 10800] [--report-only]
// The tree must carry World's crater-flatten diffs and hook-count.mjs, with count_match.gd copied to its root. Each run starts through tools/godot-run.sh with its data in --out.
// The reads are deterministic, so the two repeats must agree on every count; times are the smaller of the two for each tick.
import { spawn } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { constants, cpus, setPriority } from 'node:os';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const REPO = resolve(fileURLToPath(new URL('../../../..', import.meta.url)));
const argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const fwd = (p) => resolve(p).split('\\').join('/');
const TREE = opt('--tree'), OUT = opt('--out'), JOBS = Number(opt('--jobs', 2)), TICKS = Number(opt('--ticks', 10800));
const BASH = process.env.ORB_BASH || 'C:/Program Files/Git/bin/bash.exe';
const PLANETS = [7, 12, 3], SEEDS = [77, 5], BIG = [0, 60], REPS = [1, 2];
const cases = PLANETS.flatMap((p) => SEEDS.flatMap((s) => BIG.map((b) => ({ p, s, b, name: `p${p}-s${s}-${b ? 'big' : 'plain'}` }))));
const file = (c, r) => join(OUT, `${c.name}-r${r}.json`);

const snap = () => cpus().reduce((t, c) => ({ idle: t.idle + c.times.idle, all: t.all + c.times.user + c.times.nice + c.times.sys + c.times.irq + c.times.idle }), { idle: 0, all: 0 });

if (!argv.includes('--report-only')) {
  setPriority(0, constants.priority.PRIORITY_BELOW_NORMAL); // children inherit it
  mkdirSync(OUT, { recursive: true });
  const queue = REPS.flatMap((r) => cases.map((c) => ({ c, r }))).filter(({ c, r }) => !existsSync(file(c, r)));
  const loads = [];
  let last = snap();
  const tick = setInterval(() => { const n = snap(); loads.push(Math.round(100 * (1 - (n.idle - last.idle) / (n.all - last.all)))); last = n; }, 5000);
  const worker = async (slot) => {
    for (let job = queue.shift(); job; job = queue.shift()) {
      const { c, r } = job;
      const t0 = Date.now();
      const code = await new Promise((ok) => {
        const p = spawn(BASH, [fwd(join(REPO, 'tools', 'godot-run.sh')), '--path', fwd(TREE), '--script', 'res://count_match.gd', '--', `--planet=${c.p}`, `--seed=${c.s}`, `--ticks=${TICKS}`, `--big=${c.b}`, `--out=${fwd(file(c, r))}`],
          { env: { ...process.env, ORB_RUN_DATA: fwd(join(OUT, `data-${slot}`)) }, stdio: ['ignore', 'pipe', 'pipe'] });
        let text = '';
        p.stdout.on('data', (d) => { text += d; });
        p.stderr.on('data', (d) => { text += d; });
        const limit = setTimeout(() => { try { process.kill(p.pid); } catch { /* gone */ } }, 900000);
        p.on('exit', (x) => { clearTimeout(limit); writeFileSync(file(c, r).replace('.json', '.log'), text); ok(x); });
      });
      console.log(`${c.name} r${r}: exit ${code}, ${Math.round((Date.now() - t0) / 1000)} s${existsSync(file(c, r)) ? '' : ' NO RESULT'}`);
    }
  };
  await Promise.all(Array.from({ length: JOBS }, (_, i) => worker(i)));
  clearInterval(tick);
  loads.sort((a, b) => a - b);
  writeFileSync(join(OUT, 'load.txt'), `machine load over the batch, percent, every 5 s: min ${loads[0]}, median ${loads[loads.length >> 1]}, max ${loads[loads.length - 1]} (${JOBS} of these jobs included)\n`);
}

const pct = (a, q) => { const s = [...a].sort((x, y) => x - y); return s[Math.min(s.length - 1, Math.floor(q * s.length))]; };
const sum = (a) => a.reduce((x, y) => x + y, 0);
const rows = [];
for (const c of cases) {
  if (!REPS.every((r) => existsSync(file(c, r)))) { rows.push(`${c.name}: missing`); continue; }
  const [a, b] = REPS.map((r) => JSON.parse(readFileSync(file(c, r), 'utf8')));
  const same = a.ticks === b.ticks && a.flat.every((v, i) => v === b.flat[i]) && a.calls.every((v, i) => v === b.calls[i]);
  const us = a.us.map((v, i) => Math.min(v, b.us[i])), fus = a.fus.map((v, i) => Math.min(v, b.fus[i] ?? v));
  const hit = a.flat.filter((v) => v > 0).length;
  const over = (ms) => fus.filter((v) => v >= ms * 1000).length;
  const worst = fus.indexOf(Math.max(...fus));
  rows.push([c.name, `${a.ticks} ticks`, `counts ${same ? 'agree' : 'DIFFER'}`, `store reads ${sum(a.calls)}`, `flat reads ${sum(a.flat)}`, `ticks with any ${hit}`,
    `us per flat read ${(sum(fus) / Math.max(1, sum(a.flat))).toFixed(1)}`, `flat ms/tick mean ${(sum(fus) / a.ticks / 1000).toFixed(3)} p99 ${(pct(fus, 0.99) / 1000).toFixed(2)} worst ${(fus[worst] / 1000).toFixed(2)} (tick ${worst}: ${a.flat[worst]} reads in a ${(us[worst] / 1000).toFixed(1)} ms tick)`,
    `ticks with flat >=1 ms ${over(1)} >=4 ms ${over(4)}`, `tick mean ${(sum(us) / a.ticks / 1000).toFixed(2)} p99 ${(pct(us, 0.99) / 1000).toFixed(1)} worst ${(Math.max(...us) / 1000).toFixed(1)} ms`,
    c.b ? `a fighter in the big bowl ${a.inbig.filter((n) => n > 0).length} ticks` : '', a.end].filter(Boolean).join(' | '));
}
const text = `${existsSync(join(OUT, 'load.txt')) ? readFileSync(join(OUT, 'load.txt'), 'utf8') : ''}${rows.join('\n')}\n`;
writeFileSync(join(OUT, 'table.txt'), text);
console.log(text);
