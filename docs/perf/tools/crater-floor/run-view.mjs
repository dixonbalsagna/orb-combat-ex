// The game's own frame, headless, on a scratch tree hooked with hook-count.mjs --view: how many flattened-crater reads each frame makes, who makes them, and what they cost (Performance and Platform).
//   node docs/perf/tools/crater-floor/run-view.mjs --tree <hooked scratch tree> --out <folder> [--jobs 2] [--frames 7200] [--case p12-s5-big] [--rep 1] [--report-only]
// --case and --rep run one of the batch, so that two trees can be taken in turn (before, after, before, ...) rather than one whole batch after the other.
// Each case runs twice (the counts must agree; the time of a frame is the smaller of the two), at below-normal priority, through tools/godot-run.sh with its data in --out.
// Headless: the picture's own work is run but nothing is drawn. 1280x720.
import { spawn } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { constants, cpus, setPriority } from 'node:os';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const REPO = resolve(fileURLToPath(new URL('../../../..', import.meta.url)));
const argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const fwd = (p) => resolve(p).split('\\').join('/');
const TREE = opt('--tree'), OUT = opt('--out'), JOBS = Number(opt('--jobs', 2)), FRAMES = Number(opt('--frames', 7200));
const CASE = opt('--case'), REP = Number(opt('--rep', 0));
const BASH = process.env.ORB_BASH || 'C:/Program Files/Git/bin/bash.exe';
const cases = [[7, 77], [12, 5], [3, 77]].flatMap(([p, s]) => [0, 60].map((b) => ({ p, s, b, name: `p${p}-s${s}-${b ? 'big' : 'plain'}` })));
const file = (c, r) => join(OUT, `${c.name}-r${r}.json`);
const snap = () => cpus().reduce((t, c) => ({ idle: t.idle + c.times.idle, all: t.all + c.times.user + c.times.nice + c.times.sys + c.times.irq + c.times.idle }), { idle: 0, all: 0 });

if (!argv.includes('--report-only')) {
  if (!argv.includes('--normal-priority')) setPriority(0, constants.priority.PRIORITY_BELOW_NORMAL);   // normal only in a quiet window, when the EP asks for it
  mkdirSync(OUT, { recursive: true });
  const queue = [1, 2].flatMap((r) => cases.map((c) => ({ c, r }))).filter(({ c, r }) => !existsSync(file(c, r)) && (!CASE || c.name === CASE) && (!REP || r === REP));
  const loads = [];
  let last = snap();
  const tick = setInterval(() => { const n = snap(); loads.push(Math.round(100 * (1 - (n.idle - last.idle) / (n.all - last.all)))); last = n; }, 5000);
  const worker = async (slot) => {
    for (let job = queue.shift(); job; job = queue.shift()) {
      const { c, r } = job;
      const t0 = Date.now();
      const args = ['--path', fwd(TREE), '--fixed-fps', '60', '--resolution', '1280x720', '--', `--seed=${c.s}`, `--planet=${c.p}`, '--bench', `--frames=${FRAMES}`, '--vpw=1280', '--vph=720', `--pfout=${fwd(file(c, r))}`];
      if (c.b) args.push(`--big=${c.b}`);
      const code = await new Promise((ok) => {
        const p = spawn(BASH, [fwd(join(REPO, 'tools', 'godot-run.sh')), ...args], { env: { ...process.env, ORB_RUN_DATA: fwd(join(OUT, `data-${slot}`)) }, stdio: ['ignore', 'pipe', 'pipe'] });
        let text = '';
        p.stdout.on('data', (d) => { text += d; });
        p.stderr.on('data', (d) => { text += d; });
        const limit = setTimeout(() => { try { process.kill(p.pid); } catch { /* gone */ } }, 1800000);
        p.on('exit', (x) => { clearTimeout(limit); writeFileSync(file(c, r).replace('.json', '.log'), text); ok(x); });
      });
      console.log(`${c.name} r${r}: exit ${code}, ${Math.round((Date.now() - t0) / 1000)} s${existsSync(file(c, r)) ? '' : ' NO RESULT'}`);
    }
  };
  await Promise.all(Array.from({ length: JOBS }, (_, i) => worker(i)));
  clearInterval(tick);
  loads.sort((a, b) => a - b);
  const loadText = `machine load over the batch, percent, every 5 s: min ${loads[0]}, median ${loads[loads.length >> 1]}, max ${loads[loads.length - 1]} (${JOBS} of these jobs included)\n`;
  if (!CASE && !REP) writeFileSync(join(OUT, 'load.txt'), loadText);
  else process.stdout.write(loadText);   // one run of a batch: the caller keeps the line
}

const pct = (a, q) => { const s = [...a].sort((x, y) => x - y); return s[Math.min(s.length - 1, Math.floor(q * s.length))]; };
const sum = (a) => a.reduce((x, y) => x + y, 0);
const out = [];
for (const c of cases) {
  if (![1, 2].every((r) => existsSync(file(c, r)))) { out.push(`${c.name}: missing`); continue; }
  const [a, b] = [1, 2].map((r) => JSON.parse(readFileSync(file(c, r), 'utf8')));
  const same = a.rows.length === b.rows.length && a.rows.every((x, i) => x[0] === b.rows[i][0]);
  const n = Math.min(a.rows.length, b.rows.length);
  const col = (j) => Array.from({ length: n }, (_, i) => Math.min(a.rows[i][j], b.rows[i][j]));
  const flat = col(0), us = col(1), simFlat = col(2), simUs = col(3), view = col(4);
  const pic = us.map((v, i) => Math.max(0, v - simUs[i]));
  const over = (v, ms) => v.filter((x) => x >= ms * 1000).length;
  const worst = pic.indexOf(Math.max(...pic));
  out.push(`${c.name} | ${n} frames | counts ${same ? 'agree' : 'differ'} | flat reads ${sum(flat)} (sim step ${sum(simFlat)}) | us per read ${(sum(us) / Math.max(1, sum(flat))).toFixed(1)}`);
  out.push(`    picture: ms/frame mean ${(sum(pic) / n / 1000).toFixed(3)} p95 ${(pct(pic, 0.95) / 1000).toFixed(2)} p99 ${(pct(pic, 0.99) / 1000).toFixed(2)} worst ${(pic[worst] / 1000).toFixed(2)} (frame ${worst}, ${flat[worst] - simFlat[worst]} reads) | frames >=1 ms ${over(pic, 1)} >=4 ms ${over(pic, 4)} | view update ms mean ${(sum(view) / n / 1000).toFixed(2)} p99 ${(pct(view, 0.99) / 1000).toFixed(1)}`);
  out.push(`    who (reads, ms in all): ${a.tags.map((t, i) => `${t} ${a.tagFlat[i]}, ${Math.round(Math.min(a.tagUs[i], b.tagUs[i]) / 1000)}`).join(' | ')}`);
}
const text = `${existsSync(join(OUT, 'load.txt')) ? readFileSync(join(OUT, 'load.txt'), 'utf8') : ''}${out.join('\n')}\n`;
writeFileSync(join(OUT, 'table.txt'), text);
console.log(text);
