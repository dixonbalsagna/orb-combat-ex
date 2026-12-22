// What a rule costs. Counts the hash draws, noise reads and blow distances one point asks for, by running the real rule on a copy of the lab with counters in it.
// node research/planet-ground/cost.mjs [kind ...]   Prints the mean and the worst point: near four overlapping blows, and far from any.
import fs from 'node:fs'; import os from 'node:os'; import path from 'node:path'; import { fileURLToPath, pathToFileURL } from 'node:url';
const here = path.dirname(fileURLToPath(import.meta.url)), tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'ground-cost-')), lab = path.join(tmp, 'research', 'planet-ground'), det = path.join(tmp, 'research', 'planet-gen', 'lib');
process.on('exit', () => fs.rmSync(tmp, { recursive: true, force: true }));
for (const d of ['lib', 'kinds', 'rules']) fs.cpSync(path.join(here, d), path.join(lab, d), { recursive: true });
fs.cpSync(path.join(here, '..', 'planet-gen', 'lib'), det, { recursive: true }); fs.cpSync(path.join(here, '..', '..', 'sim', 'core'), path.join(tmp, 'sim', 'core'), { recursive: true });
const f = path.join(lab, 'lib', 'world.mjs'); let s = fs.readFileSync(f, 'utf8'); const swap = (a, b) => { if (s.split(a).length !== 2) throw Error('cost.mjs is out of step with world.mjs: ' + a); s = s.replace(a, () => b); };
swap('export const h1 = (s, a) =>', 'export const C = { hash: 0, noise: 0, blow: 0 };\nexport const h1 = (s, a) => C.hash++ &&'); swap('export const h2 = (s, a, b) =>', 'export const h2 = (s, a, b) => (C.hash += 2) &&'); swap('export const h3 = (s, a, b, c) =>', 'export const h3 = (s, a, b, c) => (C.hash += 3) &&');
swap('export const noise2 = (u, v, scale, s) =>', 'export const noise2 = (u, v, scale, s) => C.noise++ >= 0 &&'); swap('export function inBlow(b, u, v) {', 'export function inBlow(b, u, v) { C.blow++;'); swap("C.hash++ &&", "++C.hash &&");
fs.writeFileSync(f, s);
const { makeWorld, blow, C } = await import(pathToFileURL(f)), names = process.argv.slice(2).length ? process.argv.slice(2) : fs.readdirSync(path.join(lab, 'kinds')).filter((x) => x.endsWith('.mjs') && !x.startsWith('_')).map((x) => x.slice(0, -4));
const recs = [blow('bigslam', 0, 0, { n: 1 }), blow('slam', 300, 120, { n: 2 }), blow('trench', -400, 200, { n: 3, dir: 0.6 }), blow('beam', 200, -300, { n: 4, dir: 2 })];
console.log('one point near four overlapping blows; mean / worst. A hash is one round of the whole-number mixer (about 6 steps), a noise read about 90, a blow distance about 14.\n');
console.log('kind         hash rounds    noise reads    blow distances   steps, about        far away: steps');
for (const name of names) {
  const kind = await import(pathToFileURL(path.join(lab, 'kinds', name + '.mjs'))), run = (R, off) => {
    const W = makeWorld({ kind, seed: 7, records: R, climate: { cold: 0.4, wet: 0.6 } }); W.at(0, 0); let n = 0, S = [0, 0, 0, 0], M = [0, 0, 0, 0];
    for (let i = 0; i < 60; i++) for (let j = 0; j < 60; j++) { C.hash = C.noise = C.blow = 0; W.at(off + (i - 30) * 31.7, (j - 30) * 31.7); const c = [C.hash, C.noise, C.blow, C.hash * 6 + C.noise * 90 + C.blow * 14]; n++; c.forEach((x, k) => { S[k] += x; if (x > M[k]) M[k] = x; }); }
    return { S: S.map((x) => Math.round(x / n)), M };
  }, a = run(recs, 0), b = run(recs, 9000), p = (k) => `${a.S[k]} / ${a.M[k]}`;
  console.log(`${name.padEnd(12)} ${p(0).padEnd(14)} ${p(1).padEnd(14)} ${p(2).padEnd(16)} ${p(3).padEnd(19)} ${b.S[3]}`);
}
