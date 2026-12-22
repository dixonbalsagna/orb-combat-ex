// Two questions for whoever ports a rule. How long does a big slam's whole patch take to work out once, in plain JavaScript on one core? And if a graphics chip reads a place
// a hair off (32-bit numbers far from the planet's middle are good to about 0.01 units), how much of the ground comes out different? node research/planet-ground/precision.mjs [kind ...]
import fs from 'node:fs';
import { makeWorld, blow, h2 } from './lib/world.mjs';
const SITE = { layered: 'highland', column: 'highland', rock: 'highland', sand: 'desert', ice: 'seaice', permafrost: 'tundra', wet: 'wetland', forest: 'forest', volcanic: 'volcanic', city: 'plain' };
const names = process.argv.slice(2).length ? process.argv.slice(2) : Object.keys(SITE);
for (const name of names) {
  const kind = await import(`./kinds/${name}.mjs`), site = JSON.parse(fs.readFileSync(new URL(`./sites/${SITE[name]}.json`, import.meta.url), 'utf8')), W = makeWorld({ kind, site, seed: 7, climate: { cold: 0.4, wet: 0.5 }, records: [blow('bigslam', 0, 0, { n: 1 }), blow('trench', -500, 200, { n: 2, dir: 0.5 })] });
  for (let i = 0; i < 20000; i++) W.at(h2(1, i, 1) * 2400 - 1200, h2(1, i, 2) * 2400 - 1200);
  const t = process.hrtime.bigint(); let n = 0; for (let u = -1200; u < 1200; u += 4) for (let v = -1200; v < 1200; v += 4) { W.at(u, v); n++; } const ms = Number(process.hrtime.bigint() - t) / 1e6;
  let off = 0, m = 0; for (let i = 0; i < 60000; i++) { const u = h2(2, i, 1) * 1600 - 800, v = h2(2, i, 2) * 1600 - 800, a = W.at(u, v).h, b = W.at(u + 0.01 * (h2(2, i, 3) - 0.5) * 2, v + 0.01 * (h2(2, i, 4) - 0.5) * 2).h; m++; if (Math.abs(a - b) > 1) off++; }
  console.log(name.padEnd(11), `${n} points in ${ms.toFixed(0)} ms, ${(ms * 1000 / n).toFixed(2)} millionths of a second each;`, `a place read 0.01 units off differs by more than 1 unit at ${(off / m * 100).toFixed(3)}% of points`);
}
