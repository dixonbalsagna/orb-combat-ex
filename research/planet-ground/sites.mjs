// Takes patches from the planet generator (research/planet-gen, approach C: plates, climate, erosion, rivers) and saves them, so the lab runs in seconds.
//   node research/planet-ground/sites.mjs [seed] [name ...]      writes sites/<name>.json: heights on a 128-unit lattice (the sim's own), biome, temperature, rain, slope, river
import fs from 'node:fs';
import { APPROACHES } from '../planet-gen/gen/index.mjs';
import { B, NAME } from '../planet-gen/lib/biomes.mjs';
import { R, randUnit, unit3, draw } from '../planet-gen/lib/det.mjs';
const seed = Number(process.argv[2] || 7), A = APPROACHES.C, t0 = Date.now(), st = A.init(seed); console.log('planet', seed, 'built in', Date.now() - t0, 'ms');
const N = 65, STEP = 128;
const frame = (p) => { const l = Math.hypot(p[2], p[0]), e = [p[2] / l, 0, -p[0] / l], n = [p[1] * e[2] - p[2] * e[1], p[2] * e[0] - p[0] * e[2], p[0] * e[1] - p[1] * e[0]]; return { e, n }; };
const at = (p, f, u, v) => unit3(p[0] + (f.e[0] * u + f.n[0] * v) / R, p[1] + (f.e[1] * u + f.n[1] * v) / R, p[2] + (f.e[2] * u + f.n[2] * v) / R);
const S = (q) => A.sample(st, q[0], q[1], q[2]);
function look(p) { const f = frame(p), c = S(p), a = S(at(p, f, 600, 0)), b = S(at(p, f, 0, 600)), d = S(at(p, f, -600, 0)), g = S(at(p, f, 0, -600)); return { h: c[0], b: c[1], r: c[2], slope: Math.hypot(a[0] - d[0], b[0] - g[0]) / 1200, land: a[0] > 0 && b[0] > 0 && d[0] > 0 && g[0] > 0 }; }
const count = {}; const pool = []; for (let i = 0; i < 9000; i++) { const p = randUnit(seed, 900, i), q = look(p); q.p = p; q.i = i; count[NAME[q.b]] = (count[NAME[q.b]] || 0) + 1; pool.push(q); }
console.log(JSON.stringify(count));
const WANT = {
  highland: (q) => q.land && q.h > 500 && q.slope > 0.03 && q.slope < 0.1 && !q.r && (q.b === B.ROCK || q.b === B.BADLANDS || q.b === B.DESERT || q.b === B.GRASSLAND || q.b === B.STEPPE),
  slope: (q) => q.land && q.slope > 0.32 && q.slope < 0.5 && !q.r,
  desert: (q) => q.land && q.b === B.DESERT && q.slope < 0.06 && !q.r,
  seaice: (q) => q.b === B.SEA_ICE,
  tundra: (q) => q.land && q.b === B.TUNDRA && q.slope < 0.08,
  river: (q) => q.r === 1 && q.h > 40 && q.slope < 0.12 && q.b !== B.ICE_SHEET && q.b !== B.SNOW,
  wetland: (q) => q.land && q.b === B.WETLAND && q.slope < 0.15,
  forest: (q) => q.land && (q.b === B.TEMP_FOREST || q.b === B.BOREAL) && q.slope < 0.12 && !q.r,
  volcanic: (q) => q.b === B.VOLCANIC && q.slope < 0.2,
  plain: (q) => q.land && q.b === B.GRASSLAND && q.slope < 0.03 && !q.r,
  coast: (q) => !q.land && q.h > 5 && q.h < 90 && q.slope < 0.25,
};
// a true ridge: the ground falls away on both sides and runs level along it
const ridge = (q) => { const f = frame(q.p); let best = -1e9, dir = 0; for (let k = 0; k < 12; k++) { const a = k / 12 * Math.PI, c = Math.cos(a), n = Math.sin(a), z = (u, v) => S(at(q.p, f, u, v))[0], s = Math.min(q.h - z(-n * 600, c * 600), q.h - z(n * 600, -c * 600)) - 0.5 * (Math.abs(q.h - z(c * 600, n * 600)) + Math.abs(q.h - z(-c * 600, -n * 600))); if (s > best) { best = s; dir = a; } } return [best, dir]; };
WANT.ridge = () => false; const names = process.argv.slice(3);
for (const [name, ok] of Object.entries(WANT)) {
  if (names.length && !names.includes(name)) continue;
  let q = pool.find((x) => { try { return ok(x); } catch { return false; } });
  if (name === 'ridge') { let top = -1e9; for (const x of pool) if (x.land && x.h > 900 && x.slope < 0.3) { const [s, dir] = ridge(x); if (s > top) { top = s; q = x; q.dir = dir; } } console.log('ridge score', Math.round(top)); } if (!q) { console.log(name, 'none'); continue; }
  const f = frame(q.p), h = [], b = [], r = [], half = (N - 1) * STEP / 2; let kinds = {};
  for (let j = 0; j < N; j++) for (let i = 0; i < N; i++) { const s = S(at(q.p, f, i * STEP - half, j * STEP - half)); h.push(Math.round(s[0] * 10) / 10); b.push(s[1]); r.push(s[2]); kinds[NAME[s[1]]] = (kinds[NAME[s[1]]] || 0) + 1; }
  const cl = st.clim.sample(seed, q.p[0], q.p[1], q.p[2], q.h);
  // the river near the middle, as a fine mask of its centre: points on a 32-unit lattice that are river
  const riv = []; for (let v = -1600; v <= 1600; v += 32) for (let u = -1600; u <= 1600; u += 32) if (S(at(q.p, f, u, v))[2]) riv.push([u, v]);
  fs.writeFileSync(new URL(`./sites/${name}.json`, import.meta.url), JSON.stringify({ name, seed, p: q.p, biome: NAME[q.b], tempC: Math.round(cl[2] * 10) / 10, rainMm: Math.round(cl[3]), slope: Math.round(q.slope * 1000) / 1000, ...(q.dir === undefined ? {} : { ridgeDir: Math.round(q.dir * 1000) / 1000 }), height: Math.round(q.h), n: N, step: STEP, near: kinds, riverPts: riv, h }) + '\n');
  console.log(name.padEnd(9), NAME[q.b], 'height', Math.round(q.h), 'slope', q.slope.toFixed(3), 'C', cl[2].toFixed(1), 'mm', Math.round(cl[3]), 'river points', riv.length);
}
