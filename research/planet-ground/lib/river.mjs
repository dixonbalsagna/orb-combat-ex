// Water that joins in. A blow that opens a river, or digs below standing water, fills; if its lowest lip is lower than the water, it spills and the river takes the new way down.
// Worked out ONCE when the blow lands, from a fixed number of heights: the answer is one level and at most 24 points on the record. Drawing and wading read those.
import fs from 'node:fs';
import { clamp, noise2, NONE } from './world.mjs';
export const P = JSON.parse(fs.readFileSync(new URL('../rules/river.json', import.meta.url), 'utf8'));
// The site's river as a smooth line: the generator's river points, averaged along their own direction, with a surface that only ever goes down.
export function riverOf(site, base) {
  const p = site.riverPts; if (!p.length) return null;
  // walk the points: start at one end, step by the mean of what is within reach
  const cu = p.reduce((a, q) => a + q[0], 0) / p.length, cv = p.reduce((a, q) => a + q[1], 0) / p.length; let suu = 0, suv = 0, svv = 0; for (const q of p) { const x = q[0] - cu, y = q[1] - cv; suu += x * x; suv += x * y; svv += y * y; }
  const a = 0.5 * Math.atan2(2 * suv, suu - svv), c = Math.cos(a), s = Math.sin(a), B = 160, bins = new Map();
  for (const q of p) { const t = Math.round(((q[0] - cu) * c + (q[1] - cv) * s) / B), e = bins.get(t) || [0, 0, 0]; e[0] += q[0]; e[1] += q[1]; e[2]++; bins.set(t, e); }
  let line = [...bins.entries()].sort((x, y) => x[0] - y[0]).map(([, e]) => [e[0] / e[2], e[1] / e[2]]); for (let k = 0; k < 3; k++) line = line.map((q, i) => i && i < line.length - 1 ? [(line[i - 1][0] + 2 * q[0] + line[i + 1][0]) / 4, (line[i - 1][1] + 2 * q[1] + line[i + 1][1]) / 4] : q);
  let z = line.map((q) => base(q[0], q[1])); if (z[0] < z[z.length - 1]) { line.reverse(); z.reverse(); }
  for (let i = 1; i < z.length; i++) z[i] = Math.min(z[i], z[i - 1] - 1);                                              // downhill all the way
  return { line, z: z.map((q) => q - P.below) };
}
// Distance to a line of points, and its water height there.
export function toLine(L, u, v) {
  let best = 1e9, z = 0, t0 = 0; for (let i = 0; i < L.line.length - 1; i++) { const [a, b] = L.line[i], [c, d] = L.line[i + 1], x = c - a, y = d - b, t = clamp(((u - a) * x + (v - b) * y) / (x * x + y * y || 1), 0, 1), e = Math.hypot(u - a - x * t, v - b - y * t); if (e < best) { best = e; z = L.z[i] + (L.z[i + 1] - L.z[i]) * t; t0 = i + t; } }
  return { d: best, z, t: t0 };
}
const bed = (d, half, deep) => { const q = d / half; return q >= 1.6 ? 0 : q < 1 ? deep * (1 - 0.55 * q * q) : deep * 0.45 * (1 - (q - 1) / 0.6); };
// What a blow does to the water: H the healthy ground, R the river. Reads 17 points down the blow and 32 round its lip.
export function waterOf(H, river, b, cutAt) {
  const ax = b.shape === 'round' ? 0 : b.len, hit = []; let level = -1e9;
  for (let i = 0; i <= 16; i++) { const t = b.shape === 'round' ? (i / 16 - 0.5) * 2 * b.R * 0.95 : i / 16 * ax, u = b.u + b.cx * t, v = b.v + b.sy * t, r = toLine(river, u, v); if (r.d < P.half + b.R * 0.5 && r.z > level && H(u, v) - cutAt(u, v) < r.z) { level = r.z; hit.push(r.t); } }
  if (level < -1e8) return null;
  let lip = 1e9, at = null;                                                                                              // the lowest point of the lip, away from the river itself
  for (let i = 0; i < 32; i++) {
    const g = i / 32 * Math.PI * 2, ex = b.shape === 'round' ? 0 : (Math.cos(g) > 0 ? ax : 0), x = ex + Math.cos(g) * b.R * 1.02, y = Math.sin(g) * b.R * 1.02, u = b.u + x * b.cx - y * b.sy, v = b.v + x * b.sy + y * b.cx, r = toLine(river, u, v), h = H(u, v);
    if (r.d > P.half * 1.8 && h < lip) { lip = h; at = [u, v]; }
  }
  const W = { b, level: Math.min(level, lip), spill: null, taken: 1e9, from: Math.min(...hit) };
  if (lip < level - P.spillBy) {                                                                                        // lower than the river: it runs out there, straight downhill, 24 steps
    W.level = lip; const line = [[b.u + b.cx * ax * 0.5, b.v + b.sy * ax * 0.5], at], z = [lip, lip - 1]; let [u, v] = at, du = u - b.u - b.cx * ax * 0.5, dv = v - b.v - b.sy * ax * 0.5, l = Math.hypot(du, dv) || 1; du /= l; dv /= l;
    for (let k = 0; k < 24; k++) { const e = 60, gu = H(u - e, v) - H(u + e, v), gv = H(u, v - e) - H(u, v + e), m = Math.hypot(gu, gv) || 1; du = du * 0.45 + gu / m * 0.55; dv = dv * 0.45 + gv / m * 0.55; l = Math.hypot(du, dv) || 1; du /= l; dv /= l; u += du * P.step; v += dv * P.step; line.push([u, v]); z.push(Math.min(z[z.length - 1] - 1, H(u, v) - 6)); if (toLine(river, u, v).d < P.half) break; }
    W.spill = { line, z }; W.taken = W.from;                                                                            // below here the old bed runs nearly dry
  }
  return W;
}
// Lays the river into a world, and what the blows did to it.
export function withRiver(W, river, records) {
  const raw = W.raw, at = W.at, rise = W.rise, H = (u, v) => raw(u, v) + W.rise(u, v).L; let wat = [];   // raw: the healthy ground without the river
  const own = (h, u, v) => { const r = toLine(river, u, v); return h - (r.d < P.half * 1.6 ? bed(r.d + P.wander * noise2(u, v, 90, 71), P.half, P.deep) + Math.max(0, h - P.below - r.z) * clamp(1.6 - r.d / P.half, 0, 1) : 0); };
  wat = records.map((b) => waterOf((u, v) => own(raw(u, v), u, v), river, b, W.cut)).filter(Boolean); W.water = wat;
  const dry = Math.min(1e9, ...wat.map((w) => w.taken));
  const carve = (u, v) => { let c = 0, z = null; for (const w of wat) if (w.spill) { if (W.inBlow(w.b, u, v).q < 0.96) continue; const r = toLine(w.spill, u, v), k = r.d + P.wander * noise2(u, v, 70, 73); if (k < P.newHalf * 1.5) { c = Math.max(c, bed(k, P.newHalf, P.newDeep)); if (k < P.newHalf) z = r.z; } } return { c, z }; };
  W.rise = (u, v, m) => (toLine(river, u, v).d < P.half * 1.7 || carve(u, v).c > 0 ? NONE : rise(u, v, m));               // running water carries off what is thrown into it: no raised edge in a river bed
  const bank = (u, v) => own(raw(u, v), u, v), H1 = (u, v) => bank(u, v) + W.rise(u, v).L; W.raw = (u, v) => bank(u, v) - carve(u, v).c; W.H0 = (u, v) => W.raw(u, v) + W.rise(u, v).L;                                                            // the new way down cuts its own small channel: ground only goes down
  W.old = H1;
  W.at = (u, v) => {
    const r = at(u, v), q = toLine(river, u, v), left = q.t > dry + 0.4 ? P.leftOver : 0; let w = r.wet === undefined || r.wet === null ? -1e9 : r.wet;
    if (q.d < P.half * 1.7 && q.z - left > r.h) w = Math.max(w, q.z - left);
    for (const x of wat) { const f = W.inBlow(x.b, u, v); if (f.q < 1.02 && x.level > r.h) w = Math.max(w, x.level); }
    const n = carve(u, v); if (n.z !== null) { const z = W.H0(u, v) + 5; if (z > r.h) w = Math.max(w, z); }
    if (q.d < P.half * 1.9 && W.cut(u, v) < 0.5 && r.h < H(u, v) - 2) r.mat = [152, 142, 122];                            // the river's own gravel
    r.wet = w > -1e8 ? w : null; return r;
  };
  return W;
}
