// When does the order of the blows matter? Each case is run on the same five blows in all 120 orders and compared at the same points. node research/planet-ground/order.mjs
import { makeWorld, blow, h2, smooth, bowl, inBlow } from './lib/world.mjs';
import * as column from './kinds/column.mjs';
import * as layered from './kinds/layered.mjs';
const perms = (a) => a.length < 2 ? [a] : a.flatMap((x, i) => perms([...a.slice(0, i), ...a.slice(i + 1)]).map((p) => [x, ...p])), ORD = perms([0, 1, 2, 3, 4]), SETS = 12, PTS = 120;
const TYPES = ['slam', 'bigslam', 'skid2', 'beam', 'trench', 'slam', 'bigslam'];
const set = (s) => Array.from({ length: 5 }, (_, i) => blow(TYPES[(s + i * 2) % TYPES.length], (h2(s, i, 1) - 0.5) * 700, (h2(s, i, 2) - 0.5) * 700, { n: i + 1, dir: h2(s, i, 3) * 6.28 }));
const at = (b, u, v) => { const f = inBlow(b, u, v); return f.q < 1 ? b.D * f.k * bowl(f.q, 1) : 0; };
// ---- ways of adding up the depths. Each takes the blows in the order they landed and gives the depth at a point.
const ways = {
  'every blow adds its depth': (B, u, v) => B.reduce((d, b) => d + at(b, u, v), 0),
  'the same, added up in the order of the record numbers': (B, u, v) => [...B].sort((a, b) => a.n - b.n).reduce((d, b) => d + at(b, u, v), 0),
  'the same, each depth rounded to 1/256 unit first': (B, u, v) => B.reduce((d, b) => d + Math.round(at(b, u, v) * 256), 0) / 256,
  'a limit on the total (450)': (B, u, v) => Math.min(450, B.reduce((d, b) => d + at(b, u, v), 0)),
  'bowls add, trenches and beams count only their deepest': (B, u, v) => { let s = 0, g = 0; for (const b of B) { const d = at(b, u, v); if (b.shape === 'round') s += d; else g = Math.max(g, d); } return s + g; },
  'each blow digs less the deeper it already is (share of what is left of 450)': (B, u, v) => B.reduce((d, b) => d + at(b, u, v) * (1 - d / 450), 0),
  'a trench or beam cuts TO its depth, a bowl adds, as they land': (B, u, v) => B.reduce((d, b) => b.shape === 'round' ? d + at(b, u, v) : Math.max(d, at(b, u, v)), 0),
  'the last blow there decides': (B, u, v) => B.reduce((d, b) => at(b, u, v) > 0 ? at(b, u, v) : d, 0),
  'each blow is made smaller by the hole already at its middle': (B, u, v) => { const done = []; let d = 0; for (const b of B) { let m = 0; for (const [c, k] of done) m += k * at(c, b.u, b.v); const k = Math.max(0.2, 1 - m / 150); done.push([b, k]); d += k * at(b, u, v); } return d; },
  'a fresh blow raises an edge; a later one digs through it, or lands inside and raises none': (B, u, v) => B.reduce((h, b, i) => { const f = inBlow(b, u, v), inside = B.slice(0, i).some((c) => inBlow(c, b.u, b.v).q < 1); return h + at(b, u, v) - (!inside && f.q > 1 && f.q < 2 ? b.D * 0.4 * (2 - f.q) : 0); }, 0),
  'edges by the lab\'s rule (W.rise)': (B, u, v) => B.W.H0(u, v) - B.W.cut(u, v),
  'layered rock, the whole rule': (B, u, v) => B.L.at(u, v).h,
  'thawed soil over rock, the whole rule': (B, u, v) => B.C.at(u, v).h,
};
const res = Object.fromEntries(Object.keys(ways).map((k) => [k, { bits: 0, off: 0, worst: 0, n: 0 }]));
for (let s = 1; s <= SETS; s++) {
  const base = set(s), V = ORD.map((o) => { const B = o.map((i) => base[i]); B.W = makeWorld({ kind: { rim: 1 }, seed: s, records: B }); B.L = makeWorld({ kind: layered, seed: s, records: B }); B.C = makeWorld({ kind: column, seed: s, records: B, climate: { cold: 0.1, wet: 0.2 } }); return B; });
  for (let i = 0; i < PTS; i++) { const u = (h2(s, i, 7) - 0.5) * 900, v = (h2(s, i, 8) - 0.5) * 900; for (const [k, f] of Object.entries(ways)) { const r = res[k]; const step = /whole rule/.test(k) ? 7 : 1; let a = null, bits = 0, w = 0; for (let j = 0; j < V.length; j += step) { const d = f(V[j], u, v); if (a === null) a = d; else if (d !== a) { bits = 1; w = Math.max(w, Math.abs(d - a)); } } r.n++; r.bits += bits; if (w > 1e-6) r.off++; r.worst = Math.max(r.worst, w); } }
}
console.log('way of adding'.padEnd(92) + 'points  not bit for bit  really different  worst, units');
for (const [k, r] of Object.entries(res)) console.log(k.padEnd(92) + String(r.n).padEnd(8) + `${(100 * r.bits / r.n).toFixed(1)}%`.padEnd(17) + `${(100 * r.off / r.n).toFixed(1)}%`.padEnd(18) + (r.worst < 1e-6 ? r.worst.toExponential(0) : r.worst.toFixed(1)));
