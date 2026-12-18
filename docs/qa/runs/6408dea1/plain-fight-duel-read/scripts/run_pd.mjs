// QA's runner for the plain_fight duel read (scratch). Chunks of plain_duel.gd through tools/godot-run.sh, at most JOBS at once, the runner itself at below-normal priority
// so every child inherits it. Each chunk gets its own fresh run-data folder. A chunk past its time limit is stopped by its own pid.
//   node run_pd.mjs <repo> <tree> <outDir> <seedsPerCell> <chunk> [JOBS=3]
// Cells: level (medium, hard) x variant (off; on at guardFill 0.002 (the data's); on at 0.001; on at 0.004).
import { spawn, execFileSync } from 'node:child_process';
import { createWriteStream, mkdirSync } from 'node:fs';
import os from 'node:os';
import { join } from 'node:path';

try { os.setPriority(0, os.constants.priority.PRIORITY_BELOW_NORMAL); } catch (e) { /* stays */ }
const [repo, tree, outDir, perCell, chunk, jobsArg] = process.argv.slice(2);
const JOBS = Number(jobsArg || 3);
const TIME_LIMIT_S = 3600;
mkdirSync(outDir, { recursive: true });
const variants = [
  { name: 'off', args: ['--plain=0'] },
  { name: 'on', args: ['--plain=1'] },
  { name: 'on_half', args: ['--plain=1', '--gf=0.001'] },
  { name: 'on_double', args: ['--plain=1', '--gf=0.004'] },
];
const tasks = [];
for (const level of ['medium', 'hard']) for (const v of variants)
  for (let s = 1; s <= Number(perCell); s += Number(chunk)) tasks.push({ level, v, seed: s, n: Math.min(Number(chunk), Number(perCell) - s + 1) });
let running = 0, next = 0, done = 0;
const kids = new Set();
function fresh() { return execFileSync('bash', ['tools/godot-run.sh', '--fresh', '--where'], { cwd: repo, encoding: 'utf8' }).trim(); }
function start(t) {
  running++;
  const tag = `${t.level}_${t.v.name}_${String(t.seed).padStart(3, '0')}`;
  const out = createWriteStream(join(outDir, tag + '.out'));
  const env = { ...process.env, ORB_RUN_DATA: fresh() };
  const c = spawn('bash', ['tools/godot-run.sh', '--path', tree, '--script', 'res://plain_duel.gd', '--', String(t.n), String(t.seed), `--level=${t.level}`, ...t.v.args], { cwd: repo, env, stdio: ['ignore', 'pipe', 'pipe'] });
  kids.add(c);
  const timer = setTimeout(() => { try { c.kill(); } catch (e) { /* gone */ } }, TIME_LIMIT_S * 1000);
  c.stdout.on('data', (d) => out.write(d));
  c.stderr.on('data', (d) => { const s = String(d); if (s.includes('SCRIPT ERROR')) out.write(s); });
  c.on('close', (code) => {
    clearTimeout(timer); kids.delete(c);
    out.end(`EXIT ${code} ${tag}\n`);
    running--; done++;
    console.log(`${new Date().toISOString()} done ${tag} exit ${code} (${done}/${tasks.length})`);
    pump();
  });
}
function pump() {
  while (running < JOBS && next < tasks.length) start(tasks[next++]);
  if (running === 0 && next >= tasks.length) process.exit(0);
}
process.on('SIGINT', () => { for (const c of kids) { try { c.kill(); } catch (e) { /* gone */ } } process.exit(1); });
console.log(`${tasks.length} chunks, ${JOBS} at once`);
pump();
