// Self-test of tools/ci-local.mjs: it finds the steps it should, skips what cannot run on a PC, and includes the launch lint that the data job does not hold.
import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { DEFAULT_JOBS, stepsOf } from './ci-local.mjs';
let ran = 0, failed = 0;
const check = (name, ok, extra) => { ran++; if (!ok) { failed++; console.log(`FAIL ${name}${extra ? ': ' + extra : ''}`); } };
const t = readFileSync(join(dirname(fileURLToPath(import.meta.url)), '..', '.github', 'workflows', 'ci.yml'), 'utf8');
const { run, skipped } = stepsOf(t);
check('the default jobs are read and give dozens of node-only steps', DEFAULT_JOBS.join() === 'data,flash-selftests,qa,sim' && run.length > 60 && run.every((s) => s.cmd.startsWith('node ')), String(run.length));
check('the launch lint (a step of flash-selftests, not of data) is among them', run.some((s) => s.job === 'flash-selftests' && /lint-godot-launch\.mjs/.test(s.cmd)) && !run.some((s) => s.job === 'data' && /lint-godot-launch\.mjs/.test(s.cmd)));
check('what needs Godot, a browser, a variable or the network is skipped, not run', skipped.length > 0 && run.every((s) => !/--require-browser|\$GODOT|\$\{|\$\(|capture\.mjs|gate\.mjs --/.test(s.cmd)));
const sample = "jobs:\n  data:\n    steps:\n      - run: x\n        run: node a.mjs && node b.mjs\n  other:\n    steps:\n        run: node c.mjs\n  flash-selftests:\n        run: 'node d.mjs --require-browser'\n        run: node e.mjs --x";
const r = stepsOf(sample);
check('a made-up workflow: only the named jobs, only single-line node steps, a browser step skipped', JSON.stringify(r.run.map((s) => s.job + ':' + s.cmd)) === '["data:node a.mjs && node b.mjs","flash-selftests:node e.mjs --x"]' && r.skipped.length === 1 && stepsOf(sample, ['other']).run.length === 1);
console.log(failed ? `ci-local self-test FAILED: ${failed} of ${ran}` : `ci-local self-test ok: ${ran} checks`);
process.exit(failed ? 1 : 0);
