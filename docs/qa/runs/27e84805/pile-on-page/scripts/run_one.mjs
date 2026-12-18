// One probe run of the project's own main scene (scratch), at below-normal priority (children inherit it), in a fresh run-data folder whose path holds the probe's token.
//   node run_one.mjs <repo> <tree> <logfile> <case> <limitSeconds> <dataFolder>
import { spawn } from 'node:child_process';
import { createWriteStream, mkdirSync } from 'node:fs';
import os from 'node:os';
const [repo, tree, log, kase, limit, data] = process.argv.slice(2);
try { os.setPriority(0, os.constants.priority.PRIORITY_BELOW_NORMAL); } catch (e) { /* stays */ }
mkdirSync(data, { recursive: true });
const out = createWriteStream(log);
const t0 = Date.now();
const c = spawn('bash', ['tools/godot-run.sh', '--time-limit', String(limit), '--path', tree, '--', `--q-case=${kase}`, '--q-token=page-chk'], { cwd: repo, env: { ...process.env, ORB_RUN_DATA: data }, stdio: ['ignore', 'pipe', 'pipe'] });
c.stdout.on('data', d => out.write(d));
c.stderr.on('data', d => out.write(d));
c.on('close', code => { out.end(`EXIT ${code} wall ${Math.round((Date.now() - t0) / 1000)} s\n`); console.log(`${kase} exit ${code} wall ${Math.round((Date.now() - t0) / 1000)} s`); });
