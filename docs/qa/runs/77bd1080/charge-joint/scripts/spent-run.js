// Classifies every hold the sim spent on a planned exchange, a few matches an arm. node spent-run.js <repo> <joint> [matches=3]
'use strict';
const fs = require('fs'), os = require('os'), path = require('path');
const { spawn } = require('child_process');
const [repo, joint, matches] = process.argv.slice(2);
const { runEnv, engineFromEnv } = require(path.join(repo, 'qa/lib/userdata'));
const godot = engineFromEnv() || path.join(process.env.LOCALAPPDATA || '', 'Programs', 'Godot', '4.7.2', 'Godot_v4.7.2-stable_win64_console.exe');
try { os.setPriority(os.constants.priority.PRIORITY_BELOW_NORMAL); } catch (e) { /* stays */ }
const todo = [];
for (const place of ['plain', 'room', 'close']) for (const hand of ['b', 'stick']) todo.push({ place, hand });
function next() {
  const u = todo.shift();
  if (!u) return;
  const c = spawn(godot, ['--headless', '--path', path.join(joint, 'F'), '--script', 'res://qa/godot/spent_probe.gd', '--', String(matches || 3), '11', `--hand=${u.hand}`, `--place=${u.place}`, '--level=medium'], { env: runEnv(), stdio: ['ignore', 'pipe', 'pipe'] });
  try { os.setPriority(c.pid, os.constants.priority.PRIORITY_BELOW_NORMAL); } catch (e) { /* inherits */ }
  let buf = '';
  c.stdout.on('data', d => buf += d); c.stderr.on('data', d => buf += d);
  c.on('close', code => { fs.writeFileSync(path.join(joint, 'logs', `spent_${u.place}_${u.hand}.log`), buf.replace(/\r/g, '')); console.log(u.place, u.hand, 'exit', code); next(); });
}
next(); next();
