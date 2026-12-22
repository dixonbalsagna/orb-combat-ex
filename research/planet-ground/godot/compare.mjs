// Is the GDScript port of the bedded-rock rule (block.gd) still the lab's rule? 4,000 places in a big slam's hole and 4,000 in a tier 4 hole, worked out here and asked again in Godot. Prints how many differ, and the time of one read, of filling the 16-unit grid and of looking a cell up.
// node research/planet-ground/godot/compare.mjs     exit 0: every place agrees. It waits its turn in the Godot queue. Times mean something only on a quiet PC.
import fs from 'node:fs'; import os from 'node:os'; import path from 'node:path'; import { spawnSync } from 'node:child_process'; import { fileURLToPath } from 'node:url';
import { makeWorld, blow, h2 } from '../lib/world.mjs'; import * as K from '../kinds/layered.mjs';
const here = path.dirname(fileURLToPath(import.meta.url)), root = path.join(here, '..', '..', '..'), fwd = (p) => p.split('\\').join('/'), tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'ground-port-'));
process.on('exit', () => fs.rmSync(tmp, { recursive: true, force: true }));
const sets = []; for (const [R, D] of [[480, 106], [1095, 240]]) {
  const W = makeWorld({ kind: K, seed: 7, records: [blow('full', 0, 0, { n: 1, R, D })] }), b = W.records[0], pts = [];
  for (let k = 0; k < 4000; k++) { const u = (h2(3, k, 1) - 0.5) * 2.2 * b.R, v = (h2(3, k, 2) - 0.5) * 2.2 * b.R; pts.push([u, v, K.read(W, u, v)]); } sets.push({ R: b.R, D: b.D, pts });
}
fs.writeFileSync(path.join(tmp, 'want.json'), JSON.stringify(sets)); fs.writeFileSync(path.join(tmp, 'rules.json'), JSON.stringify(K.P)); fs.writeFileSync(path.join(tmp, 'project.godot'), 'config_version=5\n[application]\nconfig/name="ground-port"\n'); fs.copyFileSync(path.join(here, 'block.gd'), path.join(tmp, 'block.gd'));
const bash = process.platform === 'win32' ? 'C:/Program Files/Git/bin/bash.exe' : 'bash', r = spawnSync(bash, [fwd(path.join(root, 'tools', 'godot-run.sh')), '--class', 'short', '--time-limit', '120', '--path', fwd(tmp), '--script', fwd(path.join(tmp, 'block.gd')), '--', fwd(tmp)], { encoding: 'utf8', cwd: root });
const said = (r.stdout || '').split('\n').filter((l) => /places|grid of|ERROR/.test(l)), ok = r.status === 0 && said.filter((l) => / 0 differ /.test(l)).length === sets.length;
console.log(said.join('\n') || r.stderr); console.log(ok ? 'pass  the port gives the lab\'s answer at every place' : 'FAIL  exit ' + r.status); process.exitCode = ok ? 0 : 1;
