// Loose dry sand and dunes. The rule: a blow only sets how deep the floor goes. Every wall then runs until it lies at the angle sand can hold, and the ground left is the lowest of all those cones.
// The lowest of several surfaces is never steeper than the steepest of them, and so is the highest: so no wall a blow makes is ever past the angle of repose, wherever holes overlap, with nothing to repeat.
import fs from 'node:fs';
import { h2, h3, cell1, clamp, mix, smooth, noise2, inBlow, bowl } from '../lib/world.mjs';
import { MAT } from '../lib/names.mjs';
export const P = JSON.parse(fs.readFileSync(new URL('../rules/sand.json', import.meta.url), 'utf8'));
export const steep = 1, rim = P.rim.factor;
const holeOf = (b) => P.hole[b.shape === 'skid' ? 'skid' : b.type] || P.hole.slam;
const FRESH = [240, 218, 168], DUST = [234, 208, 154], WALL = [212, 178, 116], TOP = MAT.sand, BED = [[214, 183, 125], [207, 175, 118], [221, 191, 134]], DAMP = [MAT.sandDamp, [165, 133, 88], [178, 146, 100]], SOAKED = [[132, 108, 78], [126, 102, 73], [138, 114, 83]];
const GLASS = [[74, 104, 84], [92, 124, 98], [60, 86, 72]], GLASSEDGE = [176, 204, 172], BAKED = [184, 122, 82], SHORE = [130, 104, 74];
const S = P.slope.repose, SL = P.slope.long, SK = P.slope.skid, wx = Math.cos(P.wind.dir), wy = Math.sin(P.wind.dir);

// ---- the healthy ground: dunes and ripples across the wind. Both only stand on top of the base, so wiping them flat can only lower the ground.
function wave(x, g) { const f = x - Math.floor(x); return f < 1 - g ? [f / (1 - g), 0] : [(1 - f) / g, 1]; }   // long rise into the wind, short steep lee
function dune(W, u, v) {
  const [A, L, g] = P.wind.dune, [t, lee] = wave((u * wx + v * wy + 90 * noise2(u, v, 640, W.seed + 11)) / L, g), a = clamp(0.62 + 0.75 * noise2(u, v, 780, W.seed + 13), 0.08, 1);
  return [A * a * (lee ? t : t * (2 - t)), lee * a * 4 * t * (1 - t)];
}
function ripple(W, u, v, lee) { const [A, L, g] = P.wind.ripple; return A * (1 - lee) * wave((u * wx + v * wy + 26 * noise2(u, v, 170, W.seed + 17)) / L, g)[0]; }
export function relief(W, u, v) { const [d, lee] = dune(W, u, v); return d + ripple(W, u, v, lee); }
const table = (W, B) => Math.max(B - mix(P.damp.table[0], P.damp.table[1], W.climate.wet || 0), Math.min(B - 8, 0));          // ground water; near the sea it is never lower than the sea
const dampTop = (W, B) => Math.max(B - mix(P.damp.depth[0], P.damp.depth[1], W.climate.wet || 0), table(W, B) + 14);

// ---- what one blow sets once, when it lands: its floor, its slips and its fans. A pure function of the record and the seed (kept here only so the lab runs faster).
function hole(W, b) {
  W.sand = W.sand || new Map(); let o = W.sand.get(b); if (o) return o;
  const K = holeOf(b), d = b.D * K.depth, f = b.R * K.floor, C = P.slips, s = W.seed + 211 + b.n * 101, point = b.shape !== 'line' && b.shape !== 'skid';
  o = { b, d, f, s, slips: [], segs: [] };
  if (point && b.type !== 'stomp') {
    const n = Math.round(clamp(C.base + C.grow * b.R / 480, C.base, C.most)), turn = h2(s, 1, 1);
    for (let i = 0; i < n; i++) { const g = ((i + turn + 0.7 * (h2(s, i, 2) - 0.5)) / n) * 6.283185307, c = slip(s, i, 0, b.R, d, f, S); c.ex = Math.cos(g); c.ey = Math.sin(g); o.slips.push(c); }
  }
  if (point) { o.st = stack(W, b, b.u, b.v); o.hd = dune(W, b.u, b.v)[0]; o.z0 = W.base(b.u, b.v) + o.hd - o.st - d; o.far = f + P.stack.far * (d + o.st) / S; }
  if (b.type === 'stomp') { const e = b.R * 0.7, H = (u, v) => W.base(u, v) + dune(W, u, v)[0], gu = (H(b.u + e, b.v) - H(b.u - e, b.v)) / (2 * e), gv = (H(b.u, b.v + e) - H(b.u, b.v - e)) / (2 * e), l = Math.max(1, Math.sqrt(gu * gu + gv * gv) / P.dish.tilt); o.gu = gu / l; o.gv = gv / l; }   // a foot presses square to the slope
  if (b.shape === 'round' || b.shape === 'skid') {                                                                                                     // on a steep slope thrown sand slides away, so the bank is lower: how much of it stays, at six places along the way
    const l = b.shape === 'skid' ? b.len + P.skid.heapAt * b.R : 0, e = 1.3 * b.R; o.reach = l;
    o.ease = (l ? [0, 0.2, 0.4, 0.6, 0.8, 1] : [0]).map((t) => { const u = b.u + b.cx * t * l, v = b.v + b.sy * t * l; let g = 0; for (const [x, y] of DIR.slice(0, 4)) g = Math.max(g, Math.abs(W.base(u + x * e, v + y * e) - W.base(u - x * e, v - y * e)) / (2 * e)); return clamp((S - 1.1 * g) / P.rim.ease, 0.12, 1); });
  }
  o.rays = rays(W, b, s);
  if (b.shape === 'body') { const k = P.skip; k.at.forEach((t, i) => { const at = t * b.len; o.segs.push({ a0: at - 0.05 * b.len, a1: at + 0.05 * b.len, d: d * k.deep[i], f: f * k.wide[i] }); }); }
  if (b.shape === 'skid') { const k = P.skid; o.darts = Array.from({ length: k.darts }, (_, i) => { const g = ((i + 0.15 + 0.7 * h3(s, i, 50, 1)) / k.darts - 0.5) * 2 * k.spread; return { ex: Math.cos(g), ey: Math.sin(g), L: b.R * mix(k.dart[0], k.dart[1], h3(s, i, 50, 2)) * (1 - 0.35 * Math.abs(g) / k.spread), w: b.R * mix(k.dartWide[0], k.dartWide[1], h3(s, i, 50, 3)) }; }); }
  W.sand.set(b, o); return o;
}
// A slip: another cone at the same angle, with its middle off to one side (at), its floor hung part of the way up the wall (up) and its lip past the hole's own lip (past).
// Where it is the lowest, it leaves a crescent bench with a fresh arc of wall above it: a slump scar, across the slope and never down it.
function slip(s, i, side, R, d, f, lim) {
  const C = P.slips, m = lim === S ? 1 : C.linePast, at = R * mix(C.at[0], C.at[1], h3(s, i, side, 3)), up = d * mix(C.up[0], C.up[1], h3(s, i, side, 4)), past = R * m * mix(C.past[0], C.past[1], h3(s, i, side, 5));
  return { at, up, f: Math.max(0, f + up / lim + past - at) };
}
// How deep the other blows have dug at a place, as gentle bowls: the floor of a new hole there lies that much lower. One spot takes the sum. A long floor takes the deepest one only, so that it never dips faster than one bowl does.
function stack(W, b, u, v) {
  let sum = 0, most = 0; for (const c of W.records) if (c !== b) { const q = inBlow(c, u, v), x = q.q / P.stack.wide; if (x < 1) { const d = Math.min(c.D * holeOf(c).depth, P.stack.most * c.R) * q.k * bowl(x, 1); sum += d; if (d > most) most = d; } }
  return b.shape === 'line' || b.shape === 'skid' ? most : sum;
}

// Standing water: one flat level for every group of holes that run into each other. It is the lowest ground water under any of them, and never above their lowest lip. Set once when a blow lands, not per point.
function pools(W) {
  if (W.pool) return W.pool; const R = W.records, pts = (b) => (b.len ? [0, 0.5, 1] : [0]).map((t) => [b.u + b.cx * t * b.len, b.v + b.sy * t * b.len]);
  const L = R.map((b) => { let l = 1e9; for (const [u, v] of pts(b)) { l = Math.min(l, table(W, W.base(u, v))); for (let i = 0; i < 8; i++) l = Math.min(l, W.base(u + DIR[i][0] * b.R, v + DIR[i][1] * b.R) - 6); } return l; });
  const near = (a, b) => pts(a).some(([u, v]) => inBlow(b, u, v).q * b.R < 0.85 * (a.R + b.R));
  for (let k = 0; k < 3; k++) for (let i = 0; i < R.length; i++) for (let j = 0; j < R.length; j++) if (i !== j && (near(R[i], R[j]) || near(R[j], R[i]))) L[i] = L[j] = Math.min(L[i], L[j]);
  return (W.pool = new Map(R.map((b, i) => [b, L[i]])));
}
const DIR = [[1, 0], [0.7, 0.7], [0, 1], [-0.7, 0.7], [-1, 0], [-0.7, -0.7], [0, -1], [0.7, -0.7]];

// ---- the height blow b asks for at a place, and what lies there. du, dv: the way down to the middle of the cone we are on (for the streaks).
function ask(W, b, u, v, Hd) {
  const o = hole(W, b), x = u - b.u, y = v - b.v;
  if (b.type === 'stomp') {
    const D = P.dish, r = Math.sqrt(x * x + y * y), s = D.side, a = b.R * 0.95, h = (s * s * a * a - o.d * o.d) / (2 * o.d), T = D.tilt * 1.5 * b.R, e = Math.min(r, a);
    const dish = o.z0 + clamp(o.gu * x + o.gv * y, -T, T) - h + Math.sqrt(h * h + s * s * e * e) + (S - D.tilt) * (r - e) + 2 * Math.max(0, r - 5 * b.R - o.far);   // round at the bottom, then up at repose like any other wall
    const ring = Hd - o.st - D.deep + D.slope * Math.abs(r - D.at * b.R);
    return dish < ring ? { z: dish, zone: 'dish', du: x, dv: y, up: 0 } : { z: ring, zone: 'ring', du: x, dv: y, up: 0 };
  }
  if (b.shape === 'skid') return askSkid(W, b, o, u, v);
  if (b.shape !== 'line') {
    const r = Math.sqrt(x * x + y * y); let low = S * (r - o.f), zone = 'wall', du = x, dv = y, fan = 0;
    for (const c of o.slips) {
      const p = x - c.ex * c.at, q = y - c.ey * c.at, l = Math.sqrt(p * p + q * q), g = c.up + S * Math.max(0, l - c.f); if (g < low) { low = g; du = p; dv = q; zone = l < c.f ? 'bench' : 'wall'; }
    }
    fan = P.slope.fan * (r - o.f * P.slips.foot);                                                                                                       // sand that ran out over the floor: a low skirt at the foot of the wall
    if (low < 0) { low = 0; zone = 'floor'; du = x; dv = y; } if (fan > low) { low = fan; zone = 'floor'; du = x; dv = y; }
    let best = { z: o.z0 + low + 2 * Math.max(0, r - o.far), zone, du, dv, up: zone === 'floor' ? 0.45 * (r / o.f - 1) : low / o.d };                                                       // the last term: a head wall, far up a slope that is itself past repose
    if (o.segs.length) {
      const a = x * b.cx + y * b.sy, c = -x * b.sy + y * b.cx;
      for (const g of o.segs) { const e = a - clamp(a, g.a0, g.a1), am = (g.a0 + g.a1) / 2, l = S * Math.max(0, Math.sqrt(e * e + c * c) - g.f), zz = W.base(b.u + b.cx * am, b.v + b.sy * am) + 10 - g.d + l; if (zz < best.z) best = { z: zz, zone: l > 0 ? 'wall' : 'floor', du: e * b.cx - c * b.sy, dv: e * b.sy + c * b.cx, up: l / g.d }; }
    }
    return best;
  }
  // a long blow: the same, with the slips along both sides
  const a = x * b.cx + y * b.sy, c = -x * b.sy + y * b.cx + (b.type === 'trench' ? P.weave * b.R * noise2(a, b.n * 77, 1.6 * b.R, W.seed + 45) : 0), t = clamp(a / b.len, 0, 1), e = a - t * b.len, r = Math.sqrt(e * e + c * c), k = 0.8 + 0.2 * Math.sin(t * Math.PI), fu = b.u + b.cx * t * b.len, fv = b.v + b.sy * t * b.len;
  const st = stack(W, b, fu, fv), z0 = W.base(fu, fv) + 10 - st - o.d * k, side = c < 0 ? 1 : 0, G = P.glass; let from = o.f, up = 0;
  if (b.type === 'beam') {                                                                                                                            // the glass stands; the sand above it lies back
    up = o.d * G.stand; from = o.f + up / G.wall;
    if (r < from) { const [pi, lo, hi] = cell1(a, G.plate, 1, o.s + side * 7), cr = Math.min(a - lo, hi - a) < G.crackWidth / 2 ? 1 : 0; return { z: z0 + up, glass: z0 + Math.max(0, r - o.f) * G.wall - cr * G.crackDepth, foot: z0, stand: up, r, zone: 'wall', du: x, dv: y, up: 0, cr, id: pi + side * 5 }; }
  }
  let low = SL * (r - from), zone = 'wall', du = e * b.cx - c * b.sy, dv = e * b.sy + c * b.cx; const dd = o.d - up, every = P.slips.lineEvery * dd / SL, i0 = Math.floor(a / every);
  for (let i = i0 - 1; i <= i0 + 1; i++) {
    const ai = (i + 0.15 + 0.7 * h3(o.s, i, side, 2)) * every; if (ai < 0 || ai > b.len) continue;
    const q = slip(o.s, i, side, from + dd / SL, dd, from, SL), p = a - ai, n = Math.abs(c) - q.at, l = Math.sqrt(p * p + n * n), g = q.up + SL * Math.max(0, l - q.f);
    if (g < low) { low = g; zone = l < q.f ? 'bench' : 'wall'; const m = c < 0 ? -n : n; du = p * b.cx - m * b.sy; dv = p * b.sy + m * b.cx; }
  }
  let fin = 0; if (up && low < 6) { const [pi] = cell1(a, G.plate, 1, o.s + side * 7); fin = G.fin * (h2(o.s + 3, pi, side) - 0.3); }                                                                  // broken plates that still stand above the sand
  return { z: z0 + up + Math.max(0, low) + 2 * Math.max(0, r - from - P.stack.far * (dd + st) / SL), zone: low <= 0 ? 'floor' : zone, du, dv, up: low / dd, id: 0, fin, low, foot: z0, stand: up, r };
}

// A skid's trench: a gentle ramp in, a wide scoop, a groove half as deep as other ground gives, furrows along the floor, slips down both sides, and a blunt end.
function askSkid(W, b, o, u, v) {
  const K = P.skid, x = u - b.u, y = v - b.v, a = x * b.cx + y * b.sy, c = -x * b.sy + y * b.cx, k = inBlow(b, u, v).k, t = clamp(a / b.len, 0, 1), e = a - t * b.len, r = Math.sqrt(e * e + c * c), fu = b.u + b.cx * t * b.len, fv = b.v + b.sy * t * b.len;
  const st = stack(W, b, fu, fv), d = o.d * k, z0 = W.base(fu, fv) + 10 - st - d, F = b.R * K.floor * (1 - t / 3), side = c < 0 ? 1 : 0;
  let low = SK * (r - F), zone = 'wall', du = e * b.cx - c * b.sy, dv = e * b.sy + c * b.cx;
  const p = a - K.scoopAt * b.R, g0 = SK * (Math.sqrt((p < 0 ? 0.6 : 1) * p * p + c * c) - K.scoop * b.R); if (g0 < low) { low = g0; du = p * b.cx - c * b.sy; dv = p * b.sy + c * b.cx; }
  const every = K.slipEvery * b.R, i0 = Math.floor(a / every);
  for (let i = i0 - 1; i <= i0 + 1; i++) {
    const ai = (i + 0.15 + 0.7 * h3(o.s, i, side, 2)) * every; if (ai < b.R || ai > b.len) continue;
    const w = slip(o.s, i, side, b.R * mix(0.7, 1.25, t), o.d * 0.8, F, SK), m = a - ai, n = Math.abs(c) - w.at, l = Math.sqrt(m * m + n * n), g = w.up + SK * Math.max(0, l - w.f);
    if (g < low) { low = g; zone = l < w.f ? 'bench' : 'wall'; const j = c < 0 ? -n : n; du = m * b.cx - j * b.sy; dv = m * b.sy + j * b.cx; }
  }
  const p1 = Math.min(0, a - b.R); low = Math.max(low, K.ramp * (Math.sqrt(p1 * p1 + 0.5 * c * c) - b.R));                                                                              // the way in: the floor comes up behind the landing in one long gentle ramp
  if (low < 0) { const w = cell1(c, K.furrow, 0.9, o.s + 9); low = -Math.min(-low, 0.28 * Math.min(c - w[1], w[2] - c)); zone = 'floor'; }                                                   // furrows: straight lines the body drew
  return { z: z0 + low + 2 * Math.max(0, r - F - P.stack.far * (2 * o.d + st) / SK), zone, du, dv, up: zone === 'floor' ? -0.4 : low / d };
}

// ---- sand thrown up on ground nobody has dug: how high one blow raises it at a place. Every face of it is gentler than sand can hold.
function heapOf(W, b, f, u, v) {
  const R = P.rim;
  if (b.type === 'stomp' || b.shape === 'line' || b.shape === 'body') return 0;
  if (b.shape === 'round') { if (f.q >= R.reach) return 0; const c = 1 / (R.reach * R.reach * R.reach); return rim * R.share * b.D * (0.85 + 0.25 * noise2(u, v, b.R * 0.9, W.seed + 501 + b.n)) * (f.q <= 1 ? 1 : (1 / (f.q * f.q * f.q) - c) / (1 - c)); }
  const K = P.skid, o = hole(W, b), c = Math.abs(f.across) * b.R, a = f.a, t = f.along, e = f.past * b.R, side = f.across < 0 ? 1 : 0, r = Math.sqrt(e * e + c * c); if (c > 5 * b.R || a < -2 * b.R || f.past > 7) return 0;
  const F = b.R * K.floor * (1 - t / 3), hb = rim * b.D * K.bank * mix(0.08, 1, smooth(t / 0.55)) * (0.85 + 0.3 * noise2(a, side * 99, b.R * 1.3, o.s + 3)), lip = F + (o.d * f.k + hb) / SK, x = (r - lip) / (hb * K.toe);
  let L = x >= 1 ? 0 : x <= 0 ? hb : hb * (1 - x) * (1 - x);                                                                                      // the bank: small where the body landed, tall where it stopped
  const every = K.wedgeEvery * b.R, i0 = Math.floor((a - Math.max(0, c - lip) * K.fwd / K.out) / every), N = K.side;
  for (let i = i0 - 1; i <= i0 + 1; i++) {                                                                                                         // long pointed wedges that lean outward and forward
    const at = (i + 0.2 + 0.6 * h3(o.s, i, side, 61)) * every; if (at < 0.6 * b.R || at > b.len) continue;
    const g = at / b.len, l = b.R * mix(K.wedge[0], K.wedge[1], h3(o.s, i, side, 62)) * (0.4 + 0.6 * g), w = b.R * mix(K.wide[0], K.wide[1], h3(o.s, i, side, 63)) * (0.55 + 0.45 * g), y = c - lip * 0.8;
    L = Math.max(L, dart((a - at) * K.fwd + y * K.out, (a - at) * K.out - y * K.fwd, l, w, N));
  }
  const p = a - b.len - K.heapAt * b.R, H = rim * b.D * K.heap, h = 0.4 * H, w0 = p + K.curl * Math.min(c, 1.6 * b.R) * Math.min(c, 1.6 * b.R) / b.R, m = w0 > 0 ? 0.8 * w0 : 1.1 * w0;
  L = Math.max(L, H + h - Math.sqrt(h * h + K.heapSide * K.heapSide * (m * m + 0.4 * c * c)));                                                                                // the big soft bank it stopped against
  if (p > -b.R) for (const q of o.darts) { const y = f.across * b.R; L = Math.max(L, dart((p + 0.5 * b.R) * q.ex + y * q.ey, y * q.ex - (p + 0.5 * b.R) * q.ey, q.L, q.w, K.dartSide)); }           // and the fan past it
  return Math.max(0, L);
}
const easeAt = (o, a) => { if (!o.reach) return o.ease[0]; const x = clamp(a / o.reach, 0, 0.9999) * 5, i = Math.floor(x); return mix(o.ease[i], o.ease[i + 1], x - i); };
// A dart of sand: a low ridge, widest at its foot, drawn out to a point. Its sides never pass slope s.
const dart = (a, c, l, w, s) => { const g = a < 0 ? w + a : w * (1 - a / l), n = 0.45 * w; return g <= 0 ? 0 : s * (g + n - Math.sqrt(c * c + n * n)); };

// ---- thrown sand: long thin fans, every one its own length and width. Set once a blow. Along a long blow they sweep back at a slant, two to a station.
function rays(W, b, s) {
  const T = P.thrown, skid = b.shape === 'skid', n = b.type === 'stomp' || b.shape === 'line' ? 0 : skid ? P.skid.rays : T.rays, out = [];
  for (let i = 0; i < n; i++) {
    const x = h3(s, i, 40, 1), a = skid ? b.dir + ((i + 0.8 * x) / n - 0.45) * 2 * P.skid.spread : b.shape === 'body' ? b.dir + (i < n * 0.65 ? (i / (n * 0.65) - 0.5 + 0.12 * (x - 0.5)) * 1.7 : (x - 0.5) * 6.28) : (i + 0.8 * x) / n * 6.283185307, l = h3(s, i, 40, 2), ahead = skid ? 1.5 : b.shape === 'body' ? 0.7 + 0.9 * Math.max(0, Math.cos(a - b.dir)) : 1;
    out.push({ ex: Math.cos(a), ey: Math.sin(a), L: b.R * ahead * mix(T.reach[0], T.reach[1], l * l), w: b.R * (skid ? 2.2 : clamp(1.6 - b.R / 800, 1, 1.6)) * mix(T.wide[0], T.wide[1], h3(s, i, 40, 3)) });
  }
  return out;
}
const fanAt = (a, c, L, w) => { const t = a / L; return t <= 0 || t >= 1 ? -1e3 : w * (0.35 + 1.3 * t) * Math.sqrt(1 - t * t * t * t) - Math.abs(c); };    // how far inside a fan we are, in units
function thrownAt(W, b, u, v) {
  const o = hole(W, b), T = P.thrown, on = b.shape === 'skid' ? b.len + P.skid.heapAt * b.R : 0, x = u - b.u - b.cx * on, y = v - b.v - b.sy * on; let p = -1e3;
  for (const c of o.rays) p = Math.max(p, fanAt(x * c.ex + y * c.ey, y * c.ex - x * c.ey, c.L, c.w));
  if (b.shape === 'line') {
    const a = x * b.cx + y * b.sy, c = y * b.cx - x * b.sy, side = c < 0 ? 1 : 0, S0 = b.R * T.lineEvery, n = Math.abs(c), i0 = Math.floor((a - 0.8 * n) / S0);
    for (let i = i0 - 1; i <= i0 + 1; i++) { const at = (i + h3(o.s, i, side, 41)) * S0; if (at < 0 || at > b.len) continue; const l = h3(o.s, i, side, 42); p = Math.max(p, fanAt((a - at) * 0.62 + n * 0.78, (a - at) * 0.78 - n * 0.62, b.R * mix(T.reach[0], T.reach[1], l * l), b.R * 2.2 * mix(T.wide[0], T.wide[1], h3(o.s, i, side, 43)))); }
  }
  return p;
}

export function breakAt(W, u, v) {
  const B = W.base(u, v), [dn, lee] = dune(W, u, v), rip = ripple(W, u, v, lee); let wipe = 0, thrown = 0, baked = 0, saddle = 0, zm = 1e9, top = null, melt = null; const A = [];
  const Fs = W.records.map((b) => inBlow(b, u, v)); let L = 0, Ls = 0, shake = 0;
  for (const [i, b] of W.records.entries()) {
    const f = Fs[i];
    if (f.q < P.thrown.reach[1] * 1.7) {
      const p = thrownAt(W, b, u, v) + (3 + b.R * 0.022) * noise2(u, v, 10 + b.R * 0.05, W.seed + 311), rim = (P.thrown.wipe + (b.type === 'stomp' ? 0.5 : 0) + 0.36 * noise2(u, v, b.R * 0.7, W.seed + 313) - f.q) * b.R;
      wipe = Math.max(wipe, smooth(p / 14), smooth(rim / 26)); if (p > 3) thrown = 1;
    }
    if (b.hot && f.q < P.glass.baked + 0.25 * noise2(u, v, 34, W.seed + 23)) baked = 1;
    saddle = Math.max(saddle, P.stack.saddle * b.R * clamp(5 / 3 - f.q / 3, 0, 1));
    const k = ask(W, b, u, v, B + dn); k.b = b; A.push(k.z); if (k.z < zm) { zm = k.z; top = k; } if (k.glass !== undefined && (!melt || k.glass < melt.glass)) melt = k;
  }
  // Raised sand: the most any blow threw up here, but never on ground inside another blow's lip, and rising from that lip no faster than sand can lie.
  for (const [i, b] of W.records.entries()) {
    let l = heapOf(W, b, Fs[i], u, v); if (l > 0) l *= easeAt(hole(W, b), Fs[i].a); if (l > 0) for (const [j, c] of W.records.entries()) if (j !== i) l = Math.min(l, P.rim.off[c.shape] * c.R * Math.max(0, Fs[j].q - 1)); if (l > L) L = l; if (b.shape === 'skid' && l > Ls) Ls = l;
    shake = Math.max(shake, (b.shape === 'skid' ? clamp((5 - Fs[i].q) / 2.4, 0, 1) * 0.75 : b.type === 'stomp' ? 0 : clamp((2.6 - Fs[i].q) / 1.1, 0, 1) * P.rim.shake));
  }
  wipe = Math.max(wipe, smooth(Ls / 7)); if (Ls > 2.5 && noise2(u, v, 34, W.seed + 505) < 0.35 + Ls / 20) thrown = 1;
  const Hw = B + (dn * (1 - shake) + rip * (1 - wipe)) + L, T = table(W, B); let h = Hw, mat = thrown ? DUST : TOP, crack = 0, dug = false;
  if (top) {
    // The thin wall between two holes slumps: where two asks are near each other, the ground goes a little below both. Each weight stays between 0 and 1 and they add to 1, so the slope stays under repose.
    let m = zm; if (saddle > 0) { let s = 0; for (const z of A) { const t = 1 - (z - zm) / saddle; if (t > 0) s += t * t * t * t; } m -= saddle * 0.5 * (1 - 1 / s); }
    if (melt && melt.glass < m) { m = melt.glass; top = melt; top.zone = 'glass'; }
    if (m < T) m = T - (T - m) * P.damp.squash;                                                                                                       // below the water, wet sand runs back in
    if (m < Hw) { h = m; dug = h < Hw - 0.4; }
  }
  const level = dug ? pools(W).get(top.b) : T;
  if (dug) {
    const wetSand = h < dampTop(W, B); mat = null;
    // Dry sand from above runs down over the damp in streaks: the lower on the wall, the fewer of them get that far.
    const l = Math.sqrt(top.du * top.du + top.dv * top.dv) || 1, K = P.streaks, run = noise2(top.du / l * K, top.dv / l * K, 1, W.seed + 37 + top.b.n) + 0.5 * noise2(top.du / l * K * 2.7, top.dv / l * K * 2.7, 1, W.seed + 39) + 0.35 * noise2(u, v, 40, W.seed + 41);
    if (top.zone === 'glass') { mat = GLASS[Math.floor(h2(W.seed + 29, top.id, top.b.n) * 3)]; crack = top.cr; } 
    else if (top.zone !== 'dish' && top.zone !== 'ring') mat = run > (wetSand ? 0.7 - 1.1 * Math.min(top.up, 0.6) : 0.3 - 3 * Math.min(top.up, 0)) ? FRESH : wetSand ? (top.zone === 'floor' ? DAMP[0] : null) : WALL; else mat = wetSand ? null : WALL;
    if (baked && top.zone !== 'glass') mat = BAKED;
    if (h < level + 5 && top.zone !== 'glass') mat = SHORE;
  } else if (baked) mat = BAKED;
  let p = piece(W, u, v, B); if (dug && top.fin > 0 && !p) p = { h: top.fin, mat: GLASS[1] };
  return { h, mat, crack, crackMat: GLASSEDGE, piece: p ? p.h : 0, pmat: p ? p.mat : null, wet: B < 0 && h < 0 ? 0 : dug && h < level ? level : null, zone: dug ? top.zone : 'top', L };
}

// The glass lining of a beam's slot, a few units thick: bright where it is broken at the top, dark at the foot.
function crust(W, b, u, v, z) {
  const k = ask(W, b, u, v, 0); if (k.glass === undefined && !(k.low < 5)) return null;
  const G = P.glass, h = z - k.foot, out = k.r - hole(W, b).f - h / G.wall; if (h < -6 || h > k.stand + 3 || out < -4 || out > 7) return null;
  return k.stand - h < 5 ? GLASSEDGE : h < k.stand * (0.2 + 0.5 * h2(W.seed + 31, k.id, b.n)) ? GLASS[2] : GLASS[k.id & 1];
}
// What lies under the skin: old dunes, one on top of the other. In each one the thin beds lean downwind, steep at the top and flat at the foot.
export function matAt(W, u, v, z) {
  for (const b of W.records) if (b.hot) { const g = crust(W, b, u, v, z); if (g) return g; }
  const B = W.base(u, v), x = (z - 0.7 * B) / 62 + 0.5 * noise2(u, v, 900, W.seed + 43), i = Math.floor(x), y = 1 - (x - i), X = (u * wx + v * wy) * (h2(W.seed + 47, i, 1) < 0.8 ? 1 : -1), p = Math.floor((X - 120 * y * y - 50 * y) / 15), c = Math.floor(h2(W.seed + 53, p, i) * 3);
  return z < table(W, B) ? SOAKED[c] : z < dampTop(W, B) ? DAMP[c] : BED[c];
}

// Loose pieces. Dry sand has none. Damp sand from below flies out as clods; a beam leaves plates of glass.
function piece(W, u, v, B) {
  let best = null;
  for (const b of W.records) {
    if (b.shape === 'skid') continue;
    const beam = b.type === 'beam', d = b.D * holeOf(b).depth; if (!beam && B - d > dampTop(W, B) - 6) continue;
    const g = beam ? 58 : 96 * clamp(b.R / 480, 0.6, 1.6), i = Math.floor(u / g), j = Math.floor(v / g), s = W.seed + 401 + b.n * 31, cu = (i + 0.3 + 0.4 * h3(s, i, j, 1)) * g, cv = (j + 0.3 + 0.4 * h3(s, i, j, 2)) * g, q = inBlow(b, cu, cv).q;
    if (q > (beam ? 2.6 : 2.1) || q < (beam ? 0.5 : 0.75) || h3(s, i, j, 3) > (beam ? 0.5 : 0.3) / (q * q)) continue;
    const a = h3(s, i, j, 4) * 3.14, x = (u - cu) * Math.cos(a) + (v - cv) * Math.sin(a), y = -(u - cu) * Math.sin(a) + (v - cv) * Math.cos(a), L = g * (beam ? 0.16 + 0.2 * h3(s, i, j, 5) : 0.05 + 0.1 * h3(s, i, j, 5) * h3(s, i, j, 5) * 1.4);
    let H, mat;
    if (beam) { const w = L * 0.7; if (Math.abs(x) > L || Math.abs(y) > w || Math.abs(x) / L + Math.abs(y) / w > 1.6) continue; H = 2.5 + (x + L) * (0.05 + 0.4 * h3(s, i, j, 6)); mat = L - Math.abs(x) < 2.5 ? GLASSEDGE : GLASS[Math.floor(h3(s, i, j, 7) * 3)]; } else { const e = (x * x + 1.7 * y * y) / (L * L); if (e >= 1) continue; H = L * 0.8 * Math.sqrt(1 - e); mat = DAMP[Math.floor(h3(s, i, j, 7) * 3)]; }
    if (!best || H > best.h) best = { h: H, mat };
  }
  return best;
}
