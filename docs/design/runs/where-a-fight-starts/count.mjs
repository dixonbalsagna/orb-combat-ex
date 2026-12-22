// For docs/design/where-a-fight-starts.md: what lies near a random start on Research's plates planets. No engine, about a second.
// Run: node docs/design/runs/where-a-fight-starts/count.mjs
// 12 planets, 160 random dry spots each, a random straight line through each, read every 512 units (6.8 bh). It leaves out the game's own town and slope rules.
import { ROCKS, rockAt } from '../../../../research/planet-gen/gen/rocks.mjs';
import { randUnit } from '../../../../research/planet-gen/lib/det.mjs';
import { makePlates, plateGround } from '../../../../research/planet-gen/gen/plates.mjs';
import { withPoles } from '../../../../research/planet-gen/gen/poles.mjs';
const LAP = 153600, BH = 75, STEP = 512, N = 160, SEEDS = [7, 11, 23, 42, 101, 2026, 3, 12, 13, 17, 21, 30];
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]], nrm = (a) => { const l = Math.hypot(...a); return a.map((v) => v / l); };
const planets = SEEDS.map((seed) => {
  const S = makePlates(seed), g = withPoles((s, x, y, z) => plateGround(S, x, y, z)), list = [];
  for (let k = 0; list.length < N; k++) {
    const p = randUnit(seed, 777, k), q = randUnit(seed, 778, k); if (g(seed, ...p) < 70) continue;
    const here = rockAt(S.why, S.volc), t = nrm(cross(p, q)), line = [];
    for (let d = -300 * BH; d <= 300 * BH; d += STEP) { const a = 2 * Math.PI * d / LAP, P = p.map((v, i) => v * Math.cos(a) + t[i] * Math.sin(a)); line.push([d / BH, g(seed, ...P) > 0 ? rockAt(S.why, S.volc) : -1]); }
    list.push({ here, line });
  } return list; });
const all = planets.flat(), pct = (f) => Math.round(100 * all.filter(f).length / all.length) + '%';
const wide = (l, ks, r) => STEP / BH * l.line.filter(([x, k]) => ks.includes(k) && Math.abs(x) <= r).length, sea = (l, r = 100) => { const p = l.line.filter(([x]) => Math.abs(x) <= r); return p.filter(([, k]) => k <= 0).length / p.length; };
const change = (l, r, s) => new Set(l.line.filter(([x, k]) => k > 0 && x * s >= 0 && Math.abs(x) <= r).map(([, k]) => k)).size >= 2;
const SETS = { lava: [1], rift: [2], 'lava or rift': [1, 2], 'folded range': [3], 'any of the three': [1, 2, 3] };
console.log('the rock under the start:', ROCKS.slice(1).map((n, i) => n + ' ' + pct((l) => l.here === i + 1)).join(', '));
for (const r of [100, 30]) console.log(`at least 20 bh of it within ${r} bh on the line:`, Object.entries(SETS).map(([n, ks]) => n + ' ' + pct((l) => wide(l, ks, r) >= 20)).join(', '));
console.log('the same rock under two random starts running:', Math.round(100 * ROCKS.reduce((s, _, k) => s + (all.filter((l) => l.here === k).length / all.length) ** 2, 0)) + '%');
const kinds = (l, r) => new Set(l.line.filter(([x, k]) => k > 0 && Math.abs(x) <= r).map(([, k]) => k)).size;
console.log('three kinds of rock or more, within 100 and 150 bh:', pct((l) => kinds(l, 100) >= 3), pct((l) => kinds(l, 150) >= 3), ' sea a third or less within 150 bh:', pct((l) => sea(l, 150) <= 1 / 3));
let r32 = 1; const rnd = () => (r32 = (r32 * 48271) % 2147483647) / 2147483647, far = Array.from({ length: 40000 }, () => { let x = 0, m = 0; for (let i = 0; i < 4; i++) { x += (rnd() < 0.5 ? -1 : 1) * (20 + 100 * rnd()); m = Math.max(m, Math.abs(x)); } return m; });
console.log('four sends of 20 to 120 bh, either way at random, never farther from the start than 100, 150, 200 bh:', [100, 150, 200].map((d) => Math.round(100 * far.filter((m) => m <= d).length / far.length) + '%').join(' '));
console.log('rock changes within 50 bh on one side at least:', pct((l) => change(l, 50, 1) || change(l, 50, -1)), ' sea over a third within 100 bh:', pct((l) => sea(l) > 1 / 3));
for (const r of [100, 30]) for (const M of [24, 48, 96]) console.log(`planets' first ${M} spots hold one (within ${r} bh, sea a third or less):`, Object.entries(SETS).slice(0, 4).map(([n, ks]) => { let hit = 0, tot = 0; for (const list of planets) for (let s = 0; s + M <= N; s += 24) { tot++; if (list.slice(s, s + M).some((l) => sea(l) <= 1 / 3 && wide(l, ks, r) >= 20)) hit++; } return n + ' ' + Math.round(100 * hit / tot) + '%'; }).join(', '));
