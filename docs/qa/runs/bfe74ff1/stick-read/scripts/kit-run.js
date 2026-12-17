// The kit player on each tree, in chunks, resumable. node kit-run.js <repo> <joint folder> <arms, e.g. F,N,H> [matches=100]
// Seeds go round every arm before the next chunk, so a stopped run has the same seeds in each. A file named STOP in <joint>/kit stops it.
'use strict';
const fs = require('fs'), os = require('os'), path = require('path');
const { spawn, spawnSync } = require('child_process');
const [repo, joint, armList, matches] = process.argv.slice(2);
const { runEnv, engineFromEnv } = require(path.join(repo, 'qa/lib/userdata'));
const godot = engineFromEnv() || path.join(process.env.LOCALAPPDATA || '', 'Programs', 'Godot', '4.7.2', 'Godot_v4.7.2-stable_win64_console.exe');
const out = path.join(joint, 'kit');
fs.mkdirSync(out, { recursive: true });
try { os.setPriority(os.constants.priority.PRIORITY_BELOW_NORMAL); } catch (e) { /* stays */ }
const arms = armList.split(','), n = Number(matches || 100), per = 10, procs = 2;
const done = f => fs.existsSync(f) && /^EXIT 0$/m.test(fs.readFileSync(f, 'utf8'));
const todo = [];
for (let k = 0; k * per < n; k++) for (const a of arms) { const f = path.join(out, `${a}_${k}.out`); if (!done(f)) todo.push({ a, k, f }); }
console.log(`${todo.length} chunks to play, ${procs} at a time`);
const kids = new Set(); let stopping = false, failed = 0;
const stopFile = path.join(out, 'STOP');
const watch = setInterval(() => { if (fs.existsSync(stopFile) && !stopping) { stopping = true; for (const c of kids) spawnSync('taskkill', ['/PID', String(c.pid), '/T', '/F'], { stdio: 'ignore' }); } }, 2000);
function next() {
  const u = stopping ? null : todo.shift();
  if (!u) { if (!kids.size) { clearInterval(watch); console.log(stopping ? 'stopped' : failed ? `${failed} chunk(s) FAILED` : 'done'); process.exitCode = failed || stopping ? 1 : 0; } return; }
  const o = fs.openSync(u.f, 'w'), t0 = Date.now();
  const c = spawn(godot, ['--headless', '--path', path.join(joint, u.a), '--script', 'res://qa/godot/orbs_player.gd', '--', String(per), String(1 + u.k * per), '--solo', '--combat', '--mode=kit', '--level=medium', '--wall=3600', '--budget=100000'], { env: runEnv(), stdio: ['ignore', 'pipe', 'pipe'] });
  try { os.setPriority(c.pid, os.constants.priority.PRIORITY_BELOW_NORMAL); } catch (e) { /* inherits */ }
  kids.add(c);
  let errs = 0;
  for (const s of [c.stdout, c.stderr]) { let rest = ''; s.setEncoding('utf8'); s.on('data', d => { rest += d; const parts = rest.split('\n'); rest = parts.pop(); for (const l of parts) { if (/^(CMB|ORBS) /.test(l)) fs.writeSync(o, l.replace(/\r$/, '') + '\n'); else if (/^SCRIPT ERROR/.test(l)) { errs++; fs.writeSync(o, l.replace(/\r$/, '') + '\n'); } } }); }
  c.on('close', code => {
    kids.delete(c);
    const ok = code === 0 && !errs && !stopping;
    if (ok) fs.writeSync(o, 'EXIT 0\n'); else if (!stopping) { failed++; fs.writeSync(o, `FAIL ${code} errors ${errs}\n`); }
    fs.closeSync(o);
    console.log(`${new Date().toTimeString().slice(0, 8)} ${u.a} chunk ${u.k}: ${ok ? 'ok' : 'FAILED'} in ${Math.round((Date.now() - t0) / 1000)} s (${todo.length} left)`);
    next();
  });
}
for (let i = 0; i < procs; i++) next();
