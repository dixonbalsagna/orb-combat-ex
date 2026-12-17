// The rear-third read: one seed a process, both arms of a seed before the next, resumable. node rear-run.js <repo> <rr folder> [aloneSeeds=32] [twoSeeds=16]
// A file named STOP in <rr>/out stops it (the unfinished runs are played again next time).
'use strict';
const fs = require('fs'), os = require('os'), path = require('path');
const { spawn, spawnSync } = require('child_process');
const [repo, rr, alone = '32', two = '16'] = process.argv.slice(2);
const { runEnv, engineFromEnv } = require(path.join(repo, 'qa/lib/userdata'));
const godot = engineFromEnv() || path.join(process.env.LOCALAPPDATA || '', 'Programs', 'Godot', '4.7.2', 'Godot_v4.7.2-stable_win64_console.exe');
const out = path.join(rr, 'out');
fs.mkdirSync(out, { recursive: true });
try { os.setPriority(os.constants.priority.PRIORITY_BELOW_NORMAL); } catch (e) { /* stays */ }
const done = f => fs.existsSync(f) && /^EXIT 0$/m.test(fs.readFileSync(f, 'utf8'));
const todo = [];
for (let k = 0; k < Math.max(+alone, +two); k++) for (const n of [1, 2]) for (const arm of ['on', 'off']) {
  if (k >= (n === 1 ? +alone : +two)) continue;
  const f = path.join(out, `${arm}_${n}_${1001 + k}.out`);
  if (!done(f)) todo.push({ arm, n, seed: 1001 + k, f });
}
console.log(`${todo.length} runs to play, 3 at a time`);
const kids = new Set(); let stopping = false, failed = 0, left = todo.length;
const stopFile = path.join(out, 'STOP');
const watch = setInterval(() => { if (fs.existsSync(stopFile) && !stopping) { stopping = true; for (const c of kids) spawnSync('taskkill', ['/PID', String(c.pid), '/T', '/F'], { stdio: 'ignore' }); } }, 2000);
function next() {
  const u = stopping ? null : todo.shift();
  if (!u) { if (!kids.size) { clearInterval(watch); console.log(stopping ? 'stopped' : failed ? `${failed} run(s) FAILED` : 'done'); process.exitCode = failed || stopping ? 1 : 0; } return; }
  const args = ['--headless', '--path', path.join(rr, u.arm), '--script', 'res://qa/godot/qa_rear.gd', '--', '--level=medium', '--pad=mixed', '--seeds=1', `--base=${u.seed}`];
  if (u.n === 2) args.push('--two');
  const c = spawn(godot, args, { env: runEnv(), stdio: ['ignore', 'pipe', 'pipe'] });
  try { os.setPriority(c.pid, os.constants.priority.PRIORITY_BELOW_NORMAL); } catch (e) { /* inherits */ }
  kids.add(c);
  let buf = '';
  for (const s of [c.stdout, c.stderr]) { s.setEncoding('utf8'); s.on('data', d => { buf += d; }); }
  const limit = setTimeout(() => spawnSync('taskkill', ['/PID', String(c.pid), '/T', '/F'], { stdio: 'ignore' }), 900000);
  c.on('close', code => {
    clearTimeout(limit);
    kids.delete(c);
    const lines = buf.replace(/\r/g, '').split('\n');
    const errs = lines.filter(l => /^SCRIPT ERROR|Parse Error/.test(l));
    const got = lines.filter(l => l.startsWith('PILE {'));
    const ok = code === 0 && !errs.length && got.length === 1 && !stopping;
    fs.writeFileSync(u.f, [...got, ...errs, ok ? 'EXIT 0' : `FAIL ${code} errors ${errs.length}`, ''].join('\n'));
    left--;
    if (!ok && !stopping) failed++;
    console.log(`${new Date().toTimeString().slice(0, 8)} ${u.arm} ${u.n === 2 ? 'two' : 'alone'} ${u.seed}: ${ok ? 'ok' : 'FAILED'} (${left} left)`);
    next();
  });
}
next(); next(); next();
