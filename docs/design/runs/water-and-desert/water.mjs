// For docs/design/water-and-desert.md: what each step of the water setting gives, today and with the plates on. Paper: Research's port of the planet, 12 seeds, no engine.
//   node docs/design/runs/water-and-desert/water.mjs '[["name", plates 0|1, {"seaShift":0.15} or {"landShare":0.8}, {"moist":{"bias":0.2}}], ...]'
import fs from 'node:fs'; import { syncBuiltinESMExports } from 'node:module';
const ROOT = new URL('../../../../', import.meta.url).href;
const { randUnit } = await import(ROOT + 'research/planet-gen/lib/det.mjs');
const LAP = 2048, SEEDS = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12], REACH = 150, T = 1 / 3;   // body heights
const real = fs.readFileSync; let CL = {};
fs.readFileSync = (p, ...a) => { const s = real(p, ...a); if (!String(p).endsWith('climate.json')) return s; const j = JSON.parse(s); for (const [k, v] of Object.entries(CL)) j[k] = Array.isArray(v) ? v : { ...j[k], ...v }; return JSON.stringify(j); }; syncBuiltinESMExports();
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]], nrm = (a) => { const l = Math.hypot(...a); return a.map((v) => v / l); }, dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
const cfgs = JSON.parse(process.argv[2]); let q = 0;
console.log('setting'.padEnd(24), 'land (least to most) | desert savanna  grass forest  cold  high | wet lines  desert lines | spots left  side: any  ruled (planets)');
for (const [name, on, num, cl] of cfgs) {
  CL = cl || {}; const { planet, JAGGED } = await import(ROOT + 'research/planet-gen/gen/game.mjs?' + ++q), { CFG } = await import(ROOT + 'research/planet-gen/gen/base.mjs'); CFG.seaShift = num.seaShift ?? 0.15;
  const n = new Array(15).fill(0), lands = []; let N = 0, wetL = 0, dryL = 0, L = 0, spots = 0, ok = 0, any = 0, best = 0, bn = 0; const have = new Set();
  for (const seed of SEEDS) {
    const P = planet(seed, !!on, on ? JAGGED : null, on ? num : {}), at = (p) => P.sample(...p)[1], wetB = (b) => b === 0 || b === 6, globe = []; let land = 0;
    for (let i = 0; i < 2500; i++) { const p = randUnit(77, 5, i), b = at(p); n[b]++; N++; if (!wetB(b)) land++; globe.push([p, wetB(b)]); } lands.push(100 * land / 2500);
    const pass = []; for (let i = 0, g = 0; g < 100; i++) { const p = randUnit(78, 6, i), b = at(p); if (wetB(b) || b === 5) continue; g++; spots++;
      const t = nrm(cross(p, randUnit(79, 7, i))), u = cross(p, t), go = (d, a) => { const w = 2 * Math.PI * d / LAP; return p.map((v, k) => v * Math.cos(w) + (t[k] * Math.cos(a) + u[k] * Math.sin(a)) * Math.sin(w)); };
      let w = 0, s = 0, m = 0, dd = 0; for (let d = -REACH; d <= REACH; d += 10) { const c = at(go(d, 0)); m++; w += wetB(c); dd += c === 3; } let r = 0, rn = 0; for (const f of [0.1, 0.3, 0.5, 0.7, 0.9]) for (let a = 0; a < 12; a++) { rn++; r += wetB(at(go(REACH * Math.sqrt(f), a * Math.PI / 6 + f))); }
      L++; if (w / m > T) wetL++; if (dd / m > 0.5) dryL++; const side = globe.filter(([v]) => dot(v, p) > 0), sh = side.filter(([, z]) => z).length / side.length; any += sh; if (w / m <= T && r / rn <= T) { ok++; pass.push(sh); have.add(seed); } }
    for (let i = 0; i + 3 <= pass.length; i += 3) { best += Math.min(pass[i], pass[i + 1], pass[i + 2]); bn++; }
  }
  const land = N - n[0] - n[6], pc = (a, b) => (100 * a / Math.max(1, b)).toFixed(0).padStart(5), of = (...k) => pc(k.reduce((s, i) => s + n[i], 0), land);
  console.log(name.padEnd(24), pc(land, N), ('(' + Math.min(...lands).toFixed(0) + ' to ' + Math.max(...lands).toFixed(0) + ')').padStart(11), '     |', of(3), of(8), '  ', of(1), of(2, 7, 11), of(5, 9, 10), of(4, 13, 14), '|', [pc(wetL, L), pc(dryL, L), '     |', pc(ok, spots), pc(any, spots), pc(best, bn), '(' + have.size + ')'].join('  '));
}
