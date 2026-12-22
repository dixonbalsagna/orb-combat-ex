// What a planet with plates knows about the rock under each place, counted on six planets: how much land each kind covers, how often a flight round the planet meets a new one, and whether the valleys cut deep enough to show it.
//   node research/planet-gen/history.mjs
import { APPROACHES } from './gen/index.mjs'; import { ROCKS, rockAt, bent } from './gen/rocks.mjs'; import { randUnit, NC, COL } from './lib/det.mjs'; import { makePlates, plateGround } from './gen/plates.mjs'; import { withPoles } from './gen/poles.mjs'; import { pickRing, ringPoint } from './lib/render.mjs'; import { readErosion } from './gen/erosion.mjs';
const SEEDS = [7, 11, 23, 42, 101, 2026], med = (a) => a.slice().sort((x, y) => x - y)[a.length >> 1], share = SEEDS.map(() => ROCKS.map(() => 0)), kinds = [], changes = [], runs = [], cut = [];
SEEDS.forEach((seed, si) => {
  const S = makePlates(seed), g = withPoles((s, x, y, z) => plateGround(S, x, y, z)), B = APPROACHES.B, st = B.init(seed); let land = 0;
  const rock = (p) => { const h = g(seed, ...p); return [h, rockAt(S.why, S.volc), bent(S.why)]; };
  for (let i = 0; i < 20000; i++) { const [h, r] = rock(randUnit(seed, 910, i)); if (h > 0) { land++; share[si][r]++; } } share[si] = share[si].map((n) => 100 * n / land);
  const { ring } = pickRing(seed, (x, y, z) => B.sample(st, x, y, z)), seen = new Set(); let was = -1, run = 0, n = 0;
  for (let i = 0; i < NC; i++) { const [h, r] = rock(ringPoint(ring, i)); if (h <= 0) { if (run > 4) runs.push(run * COL); run = 0; was = -1; continue; } if (r !== was) { if (was >= 0) n++; if (run > 4) runs.push(run * COL); run = 0; was = r; } run++; seen.add(r); } if (run > 4) runs.push(run * COL); kinds.push(seen.size); changes.push(n);
  const C = APPROACHES.C.init(seed); for (let i = 0; i < 20000; i++) { const p = randUnit(seed, 910, i); if (g(seed, ...p) > 0) cut.push(-readErosion(C.E, ...p)[0]); }
});
console.log('share of the land, % (middle of six planets, lowest to highest)'); ROCKS.forEach((n, k) => { const a = share.map((s) => s[k]); console.log('  ' + n.padEnd(24), med(a).toFixed(0).padStart(3), `  ${Math.min(...a).toFixed(0)} to ${Math.max(...a).toFixed(0)}`); });
console.log('kinds a flight round the planet crosses on land:', kinds.join(' '), '  changes of rock:', changes.join(' ')); runs.sort((a, b) => a - b); console.log('how long one kind lasts along it, units: middle', runs[runs.length >> 1], ' a tenth are under', runs[Math.floor(runs.length / 10)], ' a tenth over', runs[Math.floor(runs.length * 0.9)]);
cut.sort((a, b) => a - b); const at = (d) => (100 * cut.filter((c) => c > d).length / cut.length).toFixed(1); console.log('land cut down by rivers by more than one bed (60 units):', at(60) + '%', ' more than three beds:', at(180) + '%', ' more than a tier 4 hole (240):', at(240) + '%');
