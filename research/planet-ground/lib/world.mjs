// A broken patch of ground as a pure function of the place, the seed and the list of blows. Local frame: u east, v north, z up, in game units, round the site's centre.
//   1. H0(u, v)   the healthy ground: the site's heights from the planet generator (sites/*.json) plus the kind's own small relief.
//   2. cut(u, v)  how deep the blows go there: a smooth sum over the records. Every term is >= 0, so it only ever grows, and the order of the blows does not matter.
//   3. a kind (kinds/*.mjs) turns H0 and cut into the ground that is left. It may only take away.
import { fm, vn } from '../../planet-gen/lib/det.mjs';
import { BLOWS } from './names.mjs';

// ---- whole-number draws in [0, 1)
export const h1 = (s, a) => fm((s ^ a) >>> 0) / 4294967296;
export const h2 = (s, a, b) => fm((fm((s ^ a) >>> 0) ^ b) >>> 0) / 4294967296;
export const h3 = (s, a, b, c) => fm((fm((fm((s ^ a) >>> 0) ^ b) >>> 0) ^ c) >>> 0) / 4294967296;
export const clamp = (x, a, b) => (x < a ? a : x > b ? b : x);
export const mix = (a, b, t) => a + (b - a) * t;
export const smooth = (t) => { t = clamp(t, 0, 1); return t * t * (3 - 2 * t); };
export const noise2 = (u, v, scale, s) => vn(u / scale, v / scale, 0.5, s) * 2 - 1;   // -1 to 1, one octave

// A cell on a line with uneven steps: boundary i sits at S (i + jit), jit within +-j/2. Returns [index, low edge, high edge].
export function cell1(x, S, j, s) {
  let i = Math.floor(x / S);
  const b = (k) => S * (k + j * (h1(s, k) - 0.5));
  let lo = b(i), hi;
  if (x < lo) { i--; hi = lo; lo = b(i); } else { hi = b(i + 1); if (x >= hi) { i++; lo = hi; hi = b(i + 1); } }
  return [i, lo, hi];
}

// ---- a blow: b.type, at (b.u, b.v), pointing b.dir (radians), size b.R and b.D (depth in units)
export function blow(type, u = 0, v = 0, o = {}) {
  const B = BLOWS[type], R = (o.R || B.R) * (o.size || 1), D = (o.D || B.D * R), dir = o.dir || 0;
  return { type, shape: B.shape, u, v, dir, cx: Math.cos(dir), sy: Math.sin(dir), R, D, len: (o.len || B.len || 0) * R, hot: B.hot || 0, n: o.n || 0 };
}
// Where a point is in a blow's own frame: q = distance from it in R (1 is the lip), along = 0 to 1 down a long blow, k = how deep the blow is there (0 to 1).
export function inBlow(b, u, v) {
  const x = u - b.u, y = v - b.v;
  if (b.shape === 'round') return { q: Math.sqrt(x * x + y * y) / b.R, along: 0, k: 1 };
  const a = x * b.cx + y * b.sy, c = -x * b.sy + y * b.cx;
  const t = clamp(a / b.len, 0, 1), e = a - t * b.len;
  if (b.shape === 'skid') {   // a scoop twice as wide where the body touched, a trench that narrows and shoals as it slows, a blunt end. q = the nearer of the two
    const hw = b.R * (1 - t / 3), qe = Math.abs(e) < b.R * 0.67 ? Math.abs(e) * 1.5 / b.R : 1 + (Math.abs(e) / b.R - 0.67) * 0.55, qt = Math.sqrt(qe * qe + c * c / (hw * hw)), qs = Math.sqrt(a * a * 0.8 + c * c) / (b.R * 1.9);
    const k = t < 0.12 ? 0.78 + 0.22 * smooth(t / 0.12) : 1 - 0.58 * Math.pow((t - 0.12) / 0.88, 1.2);
    return { q: Math.min(qt, qs), along: t, k, across: c / b.R, past: e / b.R, a };
  }
  if (b.shape === 'line') return { q: Math.sqrt(e * e + c * c) / b.R, along: t, k: 0.8 + 0.2 * Math.sin(t * Math.PI) };
  const w = 1 - 0.55 * t, k = (1 - t) * (1 - t) * 0.75 + 0.25 * (1 - t);   // body: it narrows and shoals as it slides
  return { q: Math.sqrt(e * e + c * c) / (b.R * w), along: t, k };
}
// The bowl: 1 at the middle, 0 at the lip. steep 1 is the game's own (1 - u^2)^2; above 1 a flatter floor and steeper wall (sim/world/crater.gd, craters.json).
export function bowl(q, steep) { if (q >= 1) return 0; const w = 1 - Math.pow(q * q, steep); return w * w; }

export const NONE = { L: 0, x: 0, y: 0, b: null, q: 9 };
// How high one blow throws the ground up at a point, before anything else is taken into account. Heights follow the depth dug, so a harder hit raises a taller edge.
export const RIM = { share: 0.4, inner: 0.86, reach: 2, fade: 0.15, edge: 0.5, heap: 0.8, wedge: 300 };   // share: of the depth. 0.09 of the radius on soil (Game Design); real simple craters about 0.07 to 0.08
export function riseOf(b, f, u, v, seed) {
  if (b.hot || b.shape === 'line' || b.shape === 'body' || b.type === 'stomp') return 0;
  const c = 1 / (RIM.reach * RIM.reach * RIM.reach), q = f.q; if (q <= RIM.inner || q >= RIM.reach) if (b.shape !== 'skid' || q <= RIM.inner || f.past < 0.2) return 0;
  const fall = q < 1 ? smooth((q - RIM.inner) / (1 - RIM.inner)) : clamp((1 / (q * q * q) - c) / (1 - c), 0, 1), uneven = 0.72 + 0.4 * noise2(u + b.n * 331, v - b.n * 173, b.R * 0.55, seed + 211);
  if (b.shape === 'round') return b.D * RIM.share * fall * uneven;
  const s = f.across < 0 ? 1 : 2, w = cell1(f.a - Math.abs(f.across) * b.R * 0.9, RIM.wedge * b.R / 139, 0.6, seed + 223 + s * 31 + b.n * 57), g = (f.a - Math.abs(f.across) * b.R * 0.9 - w[1]) / (w[2] - w[1]);   // the edge comes in wedges that lean out and forward, each lifting toward its front
  const side = b.D * RIM.edge * f.k * (0.25 + 0.75 * smooth(f.along / 0.16)) * fall * (0.55 + 0.75 * g) * (0.75 + 0.5 * h2(seed + 227 + s, w[0], b.n));
  const p = (f.past - 1.0) / 0.95, m = f.across / 1.25, heap = f.past > 0 ? b.D * RIM.heap * Math.max(0, 1 - p * p) * Math.max(0, 1 - m * m) * smooth((q - RIM.inner) / 0.25) * uneven : 0;
  return Math.max(f.past > 0.3 ? side * clamp(1 - (f.past - 0.3) * 2, 0, 1) : side, heap);
}
// Loose stuff along a skid: hardly any at the start, more and bigger toward the end, a jam of it on the heap, then a fan that thins and shrinks the farther it flew. share: chance a cell holds a piece; size: against a crater's
export function looseOf(f) {
  const c = Math.abs(f.across);
  if (f.past > 0.3) {
    if (f.past < 1.9) return c < 1.45 ? { share: 0.8, size: 1.5 - 0.25 * c } : c < 2.3 ? { share: 0.12, size: 0.6 } : null;
    const x = (f.past - 1.9) / 3.4; return x < 1 && c < 0.9 + 0.55 * (f.past - 1) ? { share: 0.62 * (1 - x) * (1 - 0.5 * c / (1 + f.past * 0.5)), size: 1.05 - 0.75 * x } : null;
  }
  if (f.along <= 0) return f.q > 1 && f.q < 1.5 ? { share: 0.03, size: 0.5 } : null;
  if (f.q < 0.8) return { share: 0.05 + 0.2 * f.along * f.along, size: 0.6 };
  return f.q < 1.9 ? { share: (0.1 + 0.6 * f.along) * (f.q < 1.45 ? 1 : 0.4), size: 0.55 + 0.75 * f.along } : null;
}
// Straight scrape lines along a skid's floor: 1 on a line.
export function scrapeOf(b, f, seed) {
  if (b.shape !== 'skid' || f.q > 0.9 || f.along <= 0.01) return 0; const c = f.across * b.R, w = cell1(c, 15, 0.9, seed + 241 + b.n * 7);
  return c - w[1] < 3 && noise2(f.a, w[0] * 37.7, 170, seed + 243) > -0.25 ? 1 : 0;
}
// The two seams of a wedge: 1 in the split between one wedge and the next, out to two half-widths.
export function splitOf(b, f, seed, width) {
  if (b.shape !== 'skid' || f.q < 0.97 || f.q > 1.9 || f.past > 0.2 || f.along < 0.05) return 0;
  const s = f.across < 0 ? 1 : 2, x = f.a - Math.abs(f.across) * b.R * 0.9, w = cell1(x, RIM.wedge * b.R / 139, 0.6, seed + 223 + s * 31 + b.n * 57); return Math.min(x - w[1], w[2] - x) < width * (2 - f.q) ? 1 : 0;
}
// Hard ground takes a round blow narrower and deeper, with the same amount of ground gone (docs/design/ground-that-breaks.md 1.5). A kind says so with hole = { r, d }.
const fit = (b, k, climate) => { const h = typeof k.hole === 'function' ? k.hole(climate) : k.hole; return h && b.shape === 'round' && !b.fitted ? { ...b, R: b.R * h.r, D: b.D * h.d, fitted: true } : b; };
export const STAND = { least: 18.75, slope: 0.6 };
export function makeWorld({ site, seed = 7, kind, records = [], climate = {}, jointDir = 0.35, detail = true }) {
  records = records.map((b) => fit(b, kind, climate));
  const W = { site, seed, kind, records, climate, jointDir, jc: Math.cos(jointDir), js: Math.sin(jointDir) };
  const g = site && site.h, n = g ? site.n : 0, st = g ? site.step : 1, half = (n - 1) * st / 2;
  W.base = (u, v) => {   // the generator's heights, bilinear with a smooth fade
    if (!g) return 0;
    const x = clamp((u + half) / st, 0, n - 1.001), y = clamp((v + half) / st, 0, n - 1.001), i = Math.floor(x), j = Math.floor(y), a = x - i, b = y - j, k = j * n + i;
    const w = (p0, p1, p2, p3, t) => p1 + 0.5 * t * (p2 - p0 + t * (2 * p0 - 5 * p1 + 4 * p2 - p3 + t * (3 * (p1 - p2) + p3 - p0)));
    const at = (ii, jj) => g[clamp(jj, 0, n - 1) * n + clamp(ii, 0, n - 1)], row = (jj) => w(at(i - 1, jj), at(i, jj), at(i + 1, jj), at(i + 2, jj), a);
    return w(row(j - 1), row(j), row(j + 1), row(j + 2), b);
  };
  W.H0 = kind.H0 ? (u, v) => kind.H0(W, u, v) : (u, v) => W.base(u, v) + (kind.relief ? kind.relief(W, u, v) : 0);   // a kind may lay its own healthy ground (a street, a floe)
  const steep = kind.steep || 1, blowAt = (b, u, v) => { const f = inBlow(b, u, v); if (kind.lobe && f.q > 0.02 && f.q < 3) f.q *= kind.lobe(W, b, u, v); return f; };   // lobe: the kind's own outline, as a factor on the distance
  W.inBlow = blowAt;
  W.cut = (u, v, only) => { let d = 0; for (const b of records) if (!only || b.shape === only) { const f = blowAt(b, u, v); if (f.q < 1) d += b.D * f.k * bowl(f.q, steep); } return d; };
  // the blow that matters most at a place: the smallest q, for cracks and pieces outside the lip
  W.near = (u, v) => { let best = null, bq = 1e9, ff = null; for (const b of records) { const f = blowAt(b, u, v); if (f.q < bq) { bq = f.q; best = b; ff = f; } } return best ? { ...ff, b: best, q: bq } : null; };
  // ---- thrown-up ground: a raised edge round a fresh crater, and a skid's edges and heap. Worked out from the whole set of blows, never from which came first: nothing is raised inside any crater, old or new.
  const rimOf = kind.rim || 0; W.raw = W.H0;
  W.rise = (u, v, margin = 0) => {   // margin: keep this far (in units) from every other crater's lip
    if (!rimOf || !records.length) return NONE;
    let f1 = 1, f2 = 1, i1 = -1; const F = [];
    for (let i = 0; i < records.length; i++) { const b = records[i], f = blowAt(b, u, v); if (kind.rimQ) f.q = kind.rimQ(W, b, f, u, v); const k = smooth((f.q - 1 - margin / b.R) / RIM.fade); F.push(f); if (k < f1) { f2 = f1; f1 = k; i1 = i; } else if (k < f2) f2 = k; }
    let L = 0, best = -1; for (let i = 0; i < records.length; i++) { const r = riseOf(records[i], F[i], u, v, seed) * rimOf * (i === i1 ? f2 : f1); if (r > L) { L = r; best = i; } }
    if (best < 0) return NONE; const b = records[best], f = F[best]; let x = u - b.u, y = v - b.v;
    if (b.shape !== 'round') { const s = f.across < 0 ? -1 : 1; if (f.past > 0.3) { x = b.cx; y = b.sy; } else { x = -b.sy * s * 0.75 + b.cx * 0.65; y = b.cx * s * 0.75 + b.sy * 0.65; } }   // a skid's edges lean outward and forward
    const l = Math.hypot(x, y) || 1; return { L, x: x / l, y: y / l, b, q: f.q, heap: b.shape === 'skid' && f.past > 0.3 && f.past < 1.95 && Math.abs(f.across) < 1.2 };
  };
  if (rimOf) W.H0 = (u, v) => W.raw(u, v) + W.rise(u, v).L;
  // How far above what the match reads anything loose may be drawn (the EP, 21 December 2026). On the fighters' line and in front of it: a quarter of a body. Behind it, more with every step back, so when the line turns toward a slab the slab lies lower and lower.
  // W.line = { u, v, a } is the line, set by whoever draws; with no line there is no limit. reach: the slab's own half size, so its nearest corner counts, and the whole slab gets one answer.
  W.stand = (u, v, reach = 0) => { const l = W.line; return l ? STAND.least + STAND.slope * Math.max(0, (v - l.v) * Math.cos(l.a) - (u - l.u) * Math.sin(l.a) - reach) : 1e9; };
  W.at = (u, v) => { const r = kind.breakAt(W, u, v); if (W.line && r.piece) r.piece = Math.min(r.piece, W.stand(u, v, 60)); return r; };   // the backstop, for kinds that do not ask W.stand themselves: it trims a piece point by point
           // { h, mat, crack 0..1, piece: height of a loose piece on top, pmat, wet: water level or null }
  W.mat = (u, v, z) => kind.matAt(W, u, v, z);     // what is under the ground there
  return W;
}
