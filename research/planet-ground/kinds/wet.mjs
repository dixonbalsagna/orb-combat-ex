// Soft wet soil: mud, marsh, river shore. The rule: a bank of soft clay can only stand so high (strength over weight). If the hole is deeper, the bank goes in slices, one behind the other,
// each a crescent that turns as it slides, so it lies tilted BACK toward the wall with its turf still on. The number of slices is the hole's depth over the height that can stand.
// Everything a blow does is one depth field, >= 0. Its neighbours change only one thing in it: holes that meet share the lower water level, and a level only ever drops, which only ever deepens the floor.
// Several blows add as the fourth root of the sum of fourth powers. So ground never rises and the order can't matter.
import fs from 'node:fs';
import { h2, h3, cell1, clamp, mix, smooth, noise2, inBlow, looseOf, scrapeOf } from '../lib/world.mjs';
export const P = JSON.parse(fs.readFileSync(new URL('../rules/wet.json', import.meta.url), 'utf8'));
export const steep = 1.3;
export const rim = P.rim;   // how high it throws its edge up, against firm soil (1)
export const COL = {
  turf: [104, 128, 66], sedge: [134, 140, 74], peat: [70, 54, 42], brown: [120, 92, 62], clayA: [128, 136, 138], clayB: [110, 120, 126], clayWet: [92, 98, 98], rust: [156, 110, 66], slip: [58, 56, 60],
  mud: [100, 84, 66], mudWet: [82, 70, 56], root: [140, 104, 70], fringe: [136, 148, 78], ooze: [90, 78, 64], shoal: [126, 112, 82], pond: [90, 92, 72], deep: [64, 72, 64], char: [46, 40, 40], brick: [160, 84, 56], crust: [186, 172, 146], crustB: [168, 152, 126],
};
const TAU = 6.283185307179586, wetOf = (W) => (W.climate.wet === undefined ? 0.7 : W.climate.wet), softOf = (W) => smooth((wetOf(W) - P.firmAt) / (P.marshAt - P.firmAt));   // 0 firm damp soil, 1 marsh
const wobble = (W, b, u, v) => 1 + P.rough * noise2(u + b.n * 911, v - b.n * 577, b.R * P.roughScale, W.seed + 97);
// The lab measures everything from a blow's lip (q = 1). Mud's lip is where the last slice broke off, not where the blow stopped, so hand the lab that distance: then nothing is ever raised on a slumped bank.
export function lobe(W, b, u, v) { const p = plans(W).find((x) => x.b === b), o = inBlow(b, u, v); if (p.kind === 'skid') return wobble(W, b, u, v); return shape(W, p, u, v).q / o.q; }
// ---- the healthy ground: hummocks, and in a marsh small pools of standing water, at most one in a cell
function pool(W, u, v, mid) {   // 0 outside, 1 in the middle; with mid, the level of its water
  const S = P.poolCell, i = Math.floor(u / S), j = Math.floor(v / S), s = W.seed + 71; 
  if (h3(s, i, j, 1) > P.poolShare * softOf(W) * smooth(0.5 + 1.4 * noise2(i * S, j * S, 1300, s + 1))) return 0;
  const z = h3(s, i, j, 2), r = S * (0.09 + 0.26 * z * z), x = u - (i + 0.4 + 0.2 * h3(s, i, j, 3)) * S, y = v - (j + 0.4 + 0.2 * h3(s, i, j, 4)) * S, c = h3(s, i, j, 5) * 2 - 1, n = Math.sqrt(1 - c * c), a = x * c + y * n, b = (y * c - x * n) * 1.7;   // longer than wide
  if (mid) return W.base(u - x, v - y) - P.poolDeep * 0.45;
  const e = Math.min(u - i * S, (i + 1) * S - u, v - j * S, (j + 1) * S - v) / S;   // to the cell's edge: a pool never gets cut off there
  return clamp(1.25 - Math.sqrt(a * a + b * b) / r * (1 + 0.6 * noise2(u, v, S * 0.2, s)), 0, 1) * smooth(e * 9);
}
export const relief = (W, u, v) => P.hummock * noise2(u, v, P.hummockScale, W.seed + 11) - P.poolDeep * smooth(pool(W, u, v) * 1.6);

// ---- what one blow does, in numbers: worked out once a blow, not once a point
function plan(W, b) {
  const soft = softOf(W), stand = mix(P.cFirm, P.cMarsh, soft) / (P.gamma * P.Ns) * P.metre / P.weaken;                       // the height of bank that can stand, units
  const kind = b.hot ? 'beam' : b.shape === 'body' || b.shape === 'skid' ? b.shape : 'hole', N = kind !== 'hole' ? 0 : clamp(Math.round(b.D / (stand + P.deeper * b.D)), 0, P.maxSteps);
  const Df = b.D * (1 - mix(P.refill[0], P.refill[1], soft)), w = N ? mix(P.aspect[0], P.aspect[1], soft) * Df / (N + 0.4) : 0, len = kind === 'body' ? b.len * P.slide : b.len, in0 = b.R - N * w * P.inside, out = in0 + N * w;
  const p = { b, kind, soft, stand, N, Df, w, len, per: 2 * len + TAU * b.R, in0, out, run: mix(P.scarp[0], P.scarp[1], soft), s: W.seed + 131 + b.n * 379, reach: Math.max(b.R * (kind === 'skid' ? 5.6 : P.splatReach), out + 5 * w), pools: [] };
  const n = kind === 'hole' && len ? Math.max(1, Math.round(len / b.R / 3)) : 1;   // slumps dam a long ditch into pools
  for (let i = 0; i < n; i++) p.pools.push({ p, t0: i / n, t1: kind === 'body' || kind === 'skid' ? 0.4 : (i + 1) / n, r: kind === 'skid' ? b.R * 1.7 : out });
  return p;
}
const reachable = (p, u, v, r) => { const x = u - p.b.u, y = v - p.b.v, l = p.len + r; return x * x + y * y < l * l; };
export function plans(W) {
  if (W._wet) return W._wet;
  const L = W.records.map((b) => plan(W, b)), dry = 1 - wetOf(W), tab = P.table + P.tableDry * dry * dry, A = [];
  for (const p of L) for (const o of p.pools) {   // a pond's level: the water table there, but never above the lowest point of its own rim
    const b = p.b, r = o.r * 1.12, m = (o.t0 + o.t1) / 2 * p.len, l = (o.t1 - o.t0) / 2 * p.len; let lo = 1e9, sum = 0;
    for (let i = 0; i < 12; i++) { const a = (i + 0.5) * TAU / 12, x = m + l * Math.cos(a), y = r * Math.sin(a), e = p.len ? 0 : r * Math.cos(a), H = W.raw(b.u + b.cx * (x + e) - b.sy * y, b.v + b.sy * (x + e) + b.cx * y); lo = Math.min(lo, H); sum += H / 12; }
    o.level = Math.min(lo - P.bank, sum - tab); o.mean = sum; A.push(o);
  }
  for (let k = 0; k < A.length; k++) for (const a of A) for (const o of A) if (a.p !== o.p && a.level > o.level && touch(a, o)) a.level = o.level;   // holes that meet share the lower level, so a new blow can breach an old pond and drain it
  for (const o of A) o.floor = Math.min(o.mean - o.p.Df, o.level - 0.3 * o.p.Df * o.p.soft);
  return (W._wet = L);
}
function touch(a, o) {
  const p = a.p.b, q = o.p.b;
  for (let i = 0; i <= 6; i++) { const t = a.p.len * mix(a.t0, a.t1, i / 6), x = p.u + p.cx * t - q.u, y = p.v + p.sy * t - q.v, g = clamp(x * q.cx + y * q.sy, o.t0 * o.p.len, o.t1 * o.p.len), e = x - g * q.cx, c = y - g * q.sy; if (Math.sqrt(e * e + c * c) < (a.r + o.r) * 0.92) return true; }
  return false;
}
// ---- where a point is, seen from a blow: r = distance from its middle line in units, s = 0 to 1 round its rim, t = 0 to 1 along it
const turn = (y, x) => { const a = Math.abs(x), b = Math.abs(y), m = a > b ? b / a : a / (b || 1), g = m * (0.785398 + 0.273 * (1 - m)); let o = a > b ? g : 1.570796 - g; if (x < 0) o = 3.141593 - o; return y < 0 ? TAU - o : o; };   // the angle, 0 to 2 pi, with + - * / only
function frame(W, p, u, v) {
  const b = p.b, x = u - b.u, y = v - b.v, a = x * b.cx + y * b.sy, c = -x * b.sy + y * b.cx, L = p.len, t = L ? clamp(a / L, 0, 1) : 0, e = a - t * L, HP = TAU / 2 * b.R; let r = Math.sqrt(e * e + c * c), s;
  if (!L) s = turn(c, a) * b.R; else if (a >= 0 && a <= L) s = c > 0 ? a : 2 * L + HP - a; else if (a > L) s = L + turn(e, c) * b.R; else s = 2 * L + HP + turn(-e, -c) * b.R;
  if (p.kind === 'body') r /= 1 - 0.5 * t;
  return { r: r * wobble(W, b, u, v), s: s / p.per, t, c, a };
}
// Cells round a rim: M of them, uneven, closing on themselves. Returns [which, -1 to 1 across it, its half-width in cells, its middle as a share of the rim].
function ring(s, M, j, key) {
  const x = s * M, e = (k) => k + j * (h2(key, 5, (k + M) % M) - 0.5); let i = Math.floor(x), lo = e(i), hi;
  if (x < lo) { i--; hi = lo; lo = e(i); } else { hi = e(i + 1); if (x >= hi) { i++; lo = hi; hi = e(i + 1); } }
  return [(i + M) % M, (x - (lo + hi) / 2) / ((hi - lo) / 2), (hi - lo) / 2, (lo + hi) / 2 / M];
}
const ease = (x) => { x = clamp(x, 0, 1); return x * (2 - x); };   // sharp at the top of a scarp, rounded at its foot
const cells = (len, size) => Math.max(3, Math.round(len / size));

// Where the hole's edge is on the line from the blow's middle through this point: E, in units. The slices, from the innermost out: each ring is cut into slides, and each slide bites a crescent out of the bank.
// Returns q = the distance against that edge (1 is the lip, wherever the bank broke), and the slides themselves. The last place is kept only so the pictures draw faster.
function shape(W, p, u, v) {
  if (p.mu === u && p.mv === v) return p.m;
  const f = frame(W, p, u, v), { r } = f, m = { f, q: 0, E: 0, S: [] }; p.mu = u; p.mv = v; p.m = m;
  if (p.kind !== 'hole' || !p.N) { m.E = p.kind === 'beam' ? p.b.R * P.slot : p.kind === 'body' ? p.b.R : foot(p, u, v); m.q = r / m.E; return m; }
  const mid = p.out + 0.3 * p.w; if (r > p.out + 5 * p.w) { m.E = mid; m.q = r / mid; return m; }
  m.E = p.in0;
  for (let n = 1; n <= p.N; n++) {
    const base = p.in0 + (n - 1) * p.w, g = p.s + n * 17, [i, x0, hw, sm] = ring(f.s, cells(2 * p.len + TAU * (base + p.w), p.w * P.chord * (0.8 + 0.25 * n)), 0.9, g), z1 = h2(g, 7, i), z2 = h2(g, 8, i);
    const soggy = weak(p.s, sm); if (n > 1 && soggy + 0.35 * (z2 - 0.5) < P.hold * ((n - 1) / p.N)) continue;                 // the soil is not equally weak all round: the far slices go only on its weak sides
    const x = x0 + 0.45 * (h2(g, 10, i) - 0.5) * (1 - x0 * x0), bite = Math.min(P.bulgeMost, mix(P.bulge[0], P.bulge[1], z1) * clamp(hw * 2, 0.3, 1.7) * (0.5 + soggy)) * (1 - x * x), E = base + p.w * (0.35 + bite + 0.12 * noise2(u, v, p.w * 0.35, g));
    if (E > m.E) m.E = E; m.S.push({ n, g, i, x, z1, z2, bite, E, base });
  }
  m.q = r < m.E ? r / m.E : Math.max(1.0001, r / mix(m.E, mid, smooth((r - m.E) / (1.5 * p.w)))); return m;                    // further out the raised edge forgets the bites
}

// ---- one blow's own hole: the depth, >= 0, and what shows there: part 0 untouched, 1 floor, 2 a bench, 3 a scarp, 4 a crack
function hole(W, p, u, v, H) {
  if (p.kind === 'skid') return plough(W, p, u, v);
  const M = shape(W, p, u, v), { f } = M, { b, s: key, soft } = p, { r } = f;
  if (p.kind === 'beam') return beam(W, p, f);
  if (p.kind === 'body') return skid(W, p, f, u, v);
  if (p.N && r > p.out + 5 * p.w) return { d: 0, part: 0, f };
  if (!p.N) {   // too shallow to slump: the foot is sucked in, straight-sided
    const R = foot(p, u, v), d = b.D * mix(P.sink[0], P.sink[1], soft), x = R - r; if (x <= 0) return { d: 0, part: 0, f };
    return { d: d * smooth(x / (d * 0.8)) * (1 - 0.18 * smooth(x / R)), part: x < d * 0.5 ? 3 : 1, f };
  }
  const per = (rad) => 2 * p.len + TAU * rad, round = !p.len; let d = 0, part = 0, id = 0, turf = 0, lead = 0, tear = 0, dam = 0, flow = 0;
  let Df = round ? clamp(H - p.pools[0].floor, 0.55 * p.Df, 1.6 * p.Df) : p.Df;                                                  // mud finds its level: a round hole's floor is flat even on a slope
  if (!round) { const n = p.pools.length; f.g = f.t * n + 0.16 * noise2(u, v, b.R * 0.8, key + 6) + 0.1 * f.c / b.R; const e = Math.abs(f.g - Math.round(f.g)); if (f.g > 0.5 && f.g < n - 0.5) dam = ease(1.25 - e / 0.2) * (0.8 + 0.2 * noise2(u, v, b.R * 0.4, key + 7)); }
  { // the floor: it has flowed back, domed a little, with tongues of mud running in over it from the sides
    const [i, x, hw] = ring(f.s, cells(per(p.in0), Math.min(p.w * 2.6, b.R * 0.75) * mix(1.5, 1, soft)), 0.9, key + 1), z = h2(key, 11, i), w = Math.min(p.w, b.R * 0.24), R = p.in0 - w * (P.tongue * mix(0.55, 1, soft) * (0.25 + z) * clamp(hw * 2, 0.4, 1.6) * (1 - x * x * x * x) + mix(0.42, 0.22, soft) * noise2(u, v, w * 0.6, key + 4)), q = r / Math.max(R, 1);
    if (q < 1) { d = Df * ease((R - r) / (p.Df / (p.N + 1) * 1.8)) * (1 - mix(P.dome[0], P.dome[1], soft) * (1 - q * q) + P.swell * noise2(u, v, 34 + p.w, key + 2)) * (1 - 0.86 * dam); part = 1; flow = q; }
  }
  for (const { n, g, i, x, z1, z2, bite, E, base } of M.S) {
    const y = E - r; if (y <= 0) continue;
    const share = P.head + (1 - P.head) / p.N * (p.N - n + P.uneven * (z2 - 0.5)), lvl = Df * share, width = p.w * (0.75 + bite), xx = y / width;
    const lean = P.tilt * width * (0.5 - clamp(xx, 0, 1)), full = (lvl + clamp(lean, -lvl * 0.45, lvl * 0.45)) * clamp((r - base + 2.6 * p.w) / p.w, 0, 1), ramp = clamp(y / (p.Df * share * p.run), 0, 1), dd = full * (1 - 0.5 * dam) * mix(ramp, ease(ramp), soft);
    if (dd > d) { d = dd; id = i + n * 100; part = ramp < 0.95 ? 3 : 2; turf = h2(g, 9, i); lead = xx; tear = Math.abs(xx - 0.55 - 0.2 * z1 - 0.1 * noise2(u, v, p.w * 0.4, g)) * width < 1.2 + p.w * 0.018 && z2 < 0.6 && Math.abs(x) < 0.75 ? 1 : 0; }
  }
  if (part === 0) {   // the next slice, not gone yet: an arc of open crack behind the rim
    const g = key + 291, big = clamp(b.R / 480, 0.5, 3), [i, x] = ring(f.s, cells(per(p.out + p.w), p.w * P.chord * 1.2), 0.9, g), z = h2(g, 7, i), E = p.out + p.w * (0.1 + (0.7 + 1.3 * z) * (1 - x * x)), wd = P.crackWidth * big * (1 - x * x * 1.3);
    if (h2(g, 8, i) < mix(P.crackShare[0], P.crackShare[1], soft) && Math.abs(r - E + 0.09 * p.w * noise2(u, v, p.w * 0.4, g)) < wd / 2) { d = P.crackDepth * big; part = 4; }
  }
  return { d, part, f, id, turf, lead, tear, flow };
}
const foot = (p, u, v) => p.b.R * P.suck * (1 + 0.2 * noise2(u, v, p.b.R * 0.7, p.s + 8));   // a footprint is not a drawn circle
const weak = (key, s) => { const x = s * 3; const i = Math.floor(x), t = smooth(x - i), a = h2(key, 77, i % 3), b = h2(key, 77, (i + 1) % 3); return mix(a, b, t); };   // 0 strong, 1 weak: a slow change round the rim
// A body thrown in low: mud carries it further and it digs less. A long shallow smear with drag lines, deepest where it landed.
function skid(W, p, f, u, v) {
  const b = p.b, q = f.r / b.R; if (q >= 1) return { d: 0, part: 0, f };
  const k = (1 - f.t) * (1 - f.t) * 0.75 + 0.28 * (1 - f.t * f.t * 0.6), g = noise2(f.c + b.n * 31, f.a / 30, 11, p.s + 3), w = 1 - q * q * q * q;
  return { d: b.D * P.skid * k * w * (1 + P.groove * g), part: q > 0.93 ? 3 : 1, f, streak: g };
}
// A body that skids: a wide clean scoop where it touched, then a trench that narrows and shoals. Mud flows back in, so it is a smear: half as deep as in rock, with a rounded floor.
function plough(W, p, u, v) {
  const f = W.inBlow(p.b, u, v), q = f.q; if (q >= 1) return { d: 0, part: 0, f };
  const g = noise2(f.across * p.b.R, f.a / 34, 13, p.s + 3) * smooth(f.along * 8), w = ease((1 - q) * 2.2) * (0.85 + 0.15 * (1 - q * q));
  return { d: p.b.D * mix(P.plough[0], P.plough[1], p.soft) * f.k * w * (1 + 0.18 * g), part: q > 0.9 ? 3 : 1, f, streak: scrapeOf(p.b, f, W.seed) ? 1 : 0, shore: 0.09 * noise2(f.across * p.b.R, f.a / 5, 24, p.s + 4) };
}
// A beam boils the water out and bakes the walls hard, so they stand: the one hole that stays a slot. Outside it the mud dries to a crust that cracks into plates.
function beam(W, p, f) {
  const q = f.r / p.b.R, x = 1 - q / P.slot, k = 0.8 + 0.8 * f.t * (1 - f.t);
  return { d: x > 0 ? p.b.D * k * (0.55 * smooth(x / 0.22) + 0.45 * smooth((x - 0.25) / 0.5)) : 0, part: x > 0 ? (x > 0.6 ? 1 : 3) : 0, f, q };
}
function level(o) { const l = o.p.pools; if (o.p.kind === 'body' || o.p.kind === 'skid') return l[0].level - P.drain * o.p.len * Math.max(0, (o.p.kind === 'body' ? o.f.t : o.f.along) + (o.shore || 0) - 0.2); return l[o.f.g === undefined ? 0 : clamp(Math.floor(o.f.g), 0, l.length - 1)].level; }   // which pool of a dammed ditch this is

// ---- the raised edge. Mud does not stand up in slabs: the lip rolls over. A low round roll of ooze at the edge, and the turf peeled back over it, roots up, in flaps with splits between them.
// Along a skid the flaps lean forward and grow toward the end, where the body has pushed up a bow wave: folds of mud with rafts of turf on them, steep in front.
// Returns what it adds on top of the lab's own rise (R.L, which fades to nothing near every other hole, so this does too), or null.
function lip(W, R, u, v) {
  if (!R.b || R.L < 0.4) return null;
  const b = R.b, p = plans(W).find((x) => x.b === b); let x, id, cx, wide, L = R.L;
  if (p.kind === 'skid') {
    const f = W.inBlow(b, u, v); if (f.past > 0.3) return null;
    const s = f.across < 0 ? 1 : 2, lean = f.a - Math.abs(f.across) * b.R * 0.95, y = lean * (1 - 0.3 * lean / b.len) + 0.14 * b.R * noise2(u, v, b.R * 0.8, p.s + 53), c = cell1(y, b.R * 0.5, 0.95, p.s + 51 + s);   // flaps lean forward, and each is longer than the last
    x = (f.q - 1) * b.R * (1 - f.along / 3); id = c[0] * 2 + s; cx = clamp((y - (c[1] + c[2]) / 2) / ((c[2] - c[1]) / 2), -1, 1);
    const grow = smooth((f.along - 0.04) / 0.3) * (0.2 + 0.85 * f.along); wide = b.R * P.rollWide[1] * grow; L *= mix(P.rollSkid[0], P.rollSkid[1], f.along) / Math.max(0.3, f.k); if (wide < 6) return null;                          // the scoop's back edge is only pressed down: no roll
  } else {
    const M = shape(W, p, u, v), c = ring(M.f.s, cells(TAU * p.out, Math.max(46, p.w * 1.1)), 0.9, p.s + 61); x = M.f.r - M.E; id = c[0]; cx = c[1]; wide = clamp(b.R * P.rollWide[0], 20, 130) * (0.3 + 1.5 * smooth(0.5 + 0.9 * noise2(u, v, b.R * 0.75, p.s + 66)));
  }
  const z = h2(p.s + 63, id, 1), flap = wide * (0.55 + 0.9 * z) * (1 - 0.45 * cx * cx * cx * cx) * (1 + 0.18 * noise2(u, v, wide * 0.4, p.s + 64)); if (x < 0 || x > flap) return null;
  const y = x / flap, up = L * P.roll * (0.6 + 0.6 * h2(p.s + 63, id, 2)) * Math.sqrt(Math.max(0, 4 * y * (1 - y))) * (y < 0.5 ? 1 : 0.6 + 0.8 * (1 - y));
  const split = (1 - Math.abs(cx)) * wide < 2.5 && y > 0.2, folded = h2(p.s + 63, id, 3) < P.folded;
  return { up, crack: split ? 1 : 0, mat: y < 0.36 ? COL.ooze : !folded ? COL.mud : y > 0.84 ? COL.fringe : noise2(u, v, 9, p.s + 65) > 0.45 ? COL.root : COL.peat };
}
// The bow wave at a skid's blunt end: a crescent wider than the trench, its horns swept back along both sides, in folds that are long behind and steep in front. Returns its height above the old ground, or null.
function wave(W, p, u, v) {
  const b = p.b, f = W.inBlow(b, u, v), past = (f.a - b.len) / b.R; if (f.q <= 1 || past < -1.8 || Math.abs(f.across) > P.waveWide) return null;
  const c = f.across, lump = noise2(u, v, b.R * 0.6, p.s + 71), small = noise2(u, v, b.R * 0.2, p.s + 72), x = past + 0.24 * c * c + 0.3 * lump + 0.07 * small, m = c / P.waveWide, wide = 1 - m * m, toe = 1.0 + P.waveLong * wide; if (x < 0 || x > toe) return null;                  // x: how far forward, with the horns folded back
  let clear = 1; for (const o of W.records) if (o !== b) clear = Math.min(clear, smooth((W.inBlow(o, u, v).q - 1) / 0.15)); if (clear <= 0) return null;                                                                    // nothing is raised in or beside another hole
  const k = (toe - x) / P.foldEvery, i = Math.floor(k), y = k - i, env = ease(wide * 1.15) * (0.55 + 0.45 * wide) * ease((toe - x) / 0.7) * mix(1, ease((x + 0.05) / 0.45), smooth((Math.abs(c) - 0.75) / 0.3)) * (1 - 0.25 * smooth((x - 1.1) / (toe - 1.1 + 0.01)));                                                    // y: 0 at a fold's front, 1 at its back
  const deep = 0.34 * smooth(wide * 1.3), fold = 1 - deep * (y < 0.36 ? 1 - ease(y / 0.36) : smooth((y - 0.36) / 0.64)), z = c / 0.7 + 0.37 * i + 0.25 * noise2(u, v, b.R * 0.35, p.s + 75), s = Math.floor(z), raft = h3(p.s + 73, i, s, 1) < P.rafts && Math.abs(z - s - 0.5) < 0.4 && y > 0.26 && y < 0.9 && f.q > 1.18;   // no turf on the face toward the trench: that is torn mud
  const up = b.D * P.wave * env * fold * clear * smooth((f.q - 1) / 0.12) * (1 + 0.3 * lump + 0.14 * small); if (up < 1) return null;
  return { h: up + (raft ? 6 * clear : 0), crack: 0, heap: true, mat: raft ? grass(W, u, v) : y < 0.14 ? COL.peat : noise2(u, v, 30, p.s + 74) > 0.62 ? COL.clayWet : y > 0.8 ? COL.mudWet : COL.mud };
}
// Everything raised at a place: the lab's own rise, the rolled lip on it, or a bow wave, whichever stands highest.
function raised(W, u, v, R) {
  const l = lip(W, R, u, v); let o = l ? { h: R.L + l.up, crack: l.crack, mat: l.mat } : { h: R.L, crack: 0, mat: null };
  for (const p of plans(W)) if (p.kind === 'skid' && reachable(p, u, v, p.b.R * 3)) { const w = wave(W, p, u, v); if (w && w.h > o.h) o = w; }
  return o;
}

// ---- all of them
export function breakAt(W, u, v) {
  const L = plans(W), H = W.raw(u, v), R = W.rise(u, v); let sum = 0, top = null, hot = null;
  for (const p of L) {
    if (!reachable(p, u, v, p.reach)) continue;
    const o = hole(W, p, u, v, H), d2 = o.d * o.d; sum += d2 * d2; o.p = p; if (o.d > 0 && (!top || o.d > top.d)) top = o;
    if (p.kind === 'beam' && o.q < P.dry + 0.6 && (!hot || o.q < hot.q)) hot = o;
  }
  const d = Math.sqrt(Math.sqrt(sum)); let h = H + R.L * Math.max(0, 1 - d / 10) - d, up = null, mat = null, crack = 0, piece = 0, pmat = null, wet = null, wetMat;
  if (d <= 0) { up = raised(W, u, v, R); h = H + up.h; mat = up.mat; crack = up.crack; if (crack) h -= Math.min(8, up.h); }
  if (top) {
    if (top.part === 1) { const q = (top.flow || 0) * top.p.soft, x = q * q * 3.2 + 1.3 * noise2(u, v, top.p.b.R * 0.3, W.seed + 5) + 0.3 * noise2(u, v, top.p.b.R * 0.07, W.seed + 6), y = x - Math.floor(x); mat = y < 0.42 ? COL.mudWet : COL.mud; }   // the lines the mud set in as it ran together
    if (top.part === 2) { mat = top.turf < mix(P.turfShare[0], P.turfShare[1], top.p.soft) && top.lead > 0.1 && top.lead + 0.25 * noise2(u, v, 26, W.seed + 6) < 1.1 ? grass(W, u, v) : COL.mud; if (top.tear) mat = COL.peat; }
    if (top.part === 4) crack = 1;
    if (top.streak > 0.25) mat = COL.mudWet;
    if (top.part !== 4 && top.p.kind !== 'beam') { const wl = level(top); if (wl !== null && h < wl) { wet = wl; const z = wl - h; wetMat = z < 6 ? COL.shoal : z < 26 ? COL.pond : COL.deep; } }
  } else if (!up.mat && pool(W, u, v) > 0.2) { const l = pool(W, u, v, true) + R.L; if (h < l) { wet = l; wetMat = l - h < 4 ? COL.shoal : COL.pond; } }
  if (top && top.part === 1 && top.p.N) { const c = clod(W, u, v, (1 - top.p.soft) * smooth((top.flow - 0.35) * 1.8)); if (c) { piece = c.h; pmat = c.mat; } }
  if (hot) { const c = baked(W, hot, u, v); if (c.mat) { mat = c.mat; crack = 0; piece = c.piece; pmat = c.pmat || COL.ooze; wet = null; } }
  if (wet === null && !(hot && hot.q < P.brick)) for (const p of L) { if (!reachable(p, u, v, p.reach)) continue; const m = p.kind === 'skid' ? fan(W, p, u, v) : thrown(W, p, u, v); if (m && m.h > piece) { piece = m.h; pmat = m.mat; } }
  return { h, mat, crack, piece, pmat, wet, wetMat, crackMat: COL.peat };
}
const grass = (W, u, v) => (noise2(u, v, 150, W.seed + 15) + 0.5 * noise2(u, v, 40, W.seed + 16) > 0.35 ? COL.sedge : COL.turf);
// Clods fallen on the floor of a hole in firm soil, some with their turf, most of them near the walls: at most one in a cell.
function clod(W, u, v, firm) {
  const S = P.clodCell, i = Math.floor(u / S), j = Math.floor(v / S), s = W.seed + 201; if (h3(s, i, j, 1) > P.clodShare * firm) return null;
  const z = h3(s, i, j, 2), L = S * (0.06 + 0.17 * z * z), c = h3(s, i, j, 3) * 2 - 1, n = Math.sqrt(1 - c * c), x = u - (i + 0.24 + 0.52 * h3(s, i, j, 4)) * S, y = v - (j + 0.24 + 0.52 * h3(s, i, j, 5)) * S, a = Math.abs(x * c + y * n) / L, b = Math.abs(y * c - x * n) / L * 1.3, m = Math.max(a, b, (a + b) * 0.72);
  return m < 1 ? { h: L * 0.8 * Math.min(1, (1 - m) * 3) + 0.6, mat: h3(s, i, j, 6) < 0.3 ? grass(W, u, v) : COL.brown } : null;
}
// The heat's rings: charred inside, fired red, then a pale crust in plates with their edges curled up.
function baked(W, o, u, v) {
  const soft = o.p.soft, q = o.q + 0.12 * noise2(u, v, 40, o.p.s + 9) + 0.28 * noise2(u, v, 170, o.p.s + 10), dry = mix(P.dryFirm, P.dry, soft);
  if (q < P.slot * 0.55) return { mat: COL.char, piece: 0 };
  if (q < P.brick) return { mat: COL.brick, piece: 0 };
  const S = P.crust * P.plate, i0 = Math.floor(u / S), j0 = Math.floor(v / S); let a = 1e9, b = 1e9, id = 0;
  for (let j = j0 - 1; j <= j0 + 1; j++) for (let i = i0 - 1; i <= i0 + 1; i++) { const x = (i + 0.15 + 0.7 * h3(W.seed, i, j, 21)) * S - u, y = (j + 0.15 + 0.7 * h3(W.seed, i, j, 22)) * S - v, r = Math.sqrt(x * x + y * y); if (r < a) { b = a; a = r; id = h3(W.seed, i, j, 23); } else if (r < b) b = r; }
  const e = (b - a) / 2, fade = clamp((dry - q) / (dry - P.brick) * 1.6, 0, 1), gap = 1.2 + 2.2 * fade;                       // e: how far to the plate's edge
  if (id > fade * 1.5) return soft > 0.4 && q < dry + 0.35 ? { mat: a < S * 0.2 ? COL.mudWet : COL.ooze, piece: a < S * 0.2 ? 0 : 5 * (1 - smooth(Math.abs(a - S * 0.28) / (S * 0.12))) } : { mat: null, piece: 0 };   // past the crust the mud only boiled: burst bubbles
  if (e < gap) return { mat: COL.peat, piece: 0 };
  return { mat: COL.peat, piece: 2 + P.curl * fade * (0.4 + 0.6 * id) * (1 - smooth((e - gap) / (S * 0.28))), pmat: id > 0.5 * fade ? COL.crust : COL.crustB };
}
// Thrown mud: pancakes, drops and strings, in rays. Cells run round the rim and outward, so the strings point the right way by themselves. And the ooze a small blow squeezes up round itself.
function thrown(W, p, u, v) {
  const f = frame(W, p, u, v), b = p.b, r = f.r, q = r / b.R; let best = null;
  if (p.kind === 'body' || (p.kind === 'hole' && !p.N)) {
    const body = p.kind === 'body', R = body ? b.R : foot(p, u, v), n = 1.3 * noise2(u, v, b.R * 0.45, p.s + 21) + 0.5 * noise2(u, v, b.R * 0.18, p.s + 22), x = (r - R) / (b.R * (body ? 0.12 + 0.3 * f.t : 0.34));
    if (x > -0.05 && x < 1 + 0.8 * n) { const xx = clamp(x / (1 + 0.8 * n), 0, 1), hh = P.ooze * (body ? 0.8 + 1.4 * f.t : 1) * (1 - xx * xx) * (0.8 + 0.4 * n); if (hh > 0.6) best = { h: hh, mat: COL.ooze }; }
  }
  if (q > P.splatReach || r < p.out * 1.02) return best;
  const ray = 0.5 + 1.0 * smooth(0.5 + 1.2 * noise2(f.s * p.per / b.R, 3.5, 0.55, p.s + 33));                                    // more in some directions than in others
  for (let g = 0; g < 2; g++) {
    const S = P.splatCell * clamp(0.35 + 0.65 * b.R / 480, 0.35, 3) * (g ? 0.45 : 1), band = Math.floor((r - b.R) / (S * 1.7)), key = p.s + 41 + g * 13 + band * 7, rm = b.R + (band + 0.5) * S * 1.7, per = 2 * p.len + TAU * rm, M = cells(per, S);
    const [i, x, hw] = ring(f.s, M, 0.6, key), far = rm / b.R; if (h2(key, 1, i) > P.splatShare * ray / (far * far) * (b.hot ? 0.3 : 1)) continue;
    const X = x * hw * per / M, Y = r - rm, kind = h2(key, 6, i) * mix(0.6, 1, p.soft), rad = S * (0.12 + 0.16 * h2(key, 2, i)) * mix(0.75, 1, p.soft); let hh = 0;
    if (kind < 0.7) { const oy = S * 0.35 * (h2(key, 3, i) - 0.4), long = kind < 0.4 ? 0.9 : 0.45, y = Y - oy, D = Math.sqrt(X * X * (y < 0 && kind > 0.4 ? 1 - y / rad * 0.5 : 1) + y * y * long * long) / rad * (1 + 0.5 * noise2(u, v, rad * 0.7, key)); if (D < 1) { const dome = 1 - D * D * mix(D, 1, p.soft); hh = mix(rad * 0.55 * Math.min(1, dome * 2.2), P.splatHigh * clamp(rad / 22, 0.5, 2.5) * dome, p.soft); } }   // a pancake, or a drop pulled out along its flight
    else if (Math.abs(Y) < S * 0.8 && Math.abs(X + rad * 1.1 * noise2(Y, i * 9, S * 0.4, key)) < rad * 0.26 * (0.55 + noise2(Y, i * 5, S * 0.2, key + 1)) * (1.2 - Math.abs(Y) / S)) hh = P.splatHigh * 0.3;                                                                                // a string, broken where it thinned out
    if (hh > 0.5 && (!best || hh > best.h)) best = { h: hh, mat: far < 1.6 && h2(key, 4, i) < 0.3 ? (p.soft > 0.5 ? COL.clayWet : COL.clayB) : h2(key, 4, i) > 0.6 + p.soft ? grass(W, u, v) : COL.mudWet };
  }
  return best;
}
// What a skid throws: next to nothing where it touched, more along the sides, and a fan of splats and turf past the end, long in the way they flew.
function fan(W, p, u, v) {
  const b = p.b, f0 = inBlow(b, u, v); if (f0.q > 9 || f0.past > 5.6) return null; let best = null;
  for (let g = 0; g < 2; g++) {
    const S = b.R * (g ? 0.36 : 0.78), a = f0.a, c = f0.across * b.R, i = Math.floor(a / S), j = Math.floor(c / S), s = p.s + 91 + g * 13, ca = (i + 0.32 + 0.36 * h3(s, i, j, 1)) * S, cc = (j + 0.32 + 0.36 * h3(s, i, j, 2)) * S;
    const f = inBlow(b, b.u + ca * b.cx - cc * b.sy, b.v + ca * b.sy + cc * b.cx), lo = looseOf(f); if (!lo || f.q < 1.05 && f.past < 0.3 || h3(s, i, j, 3) > lo.share * (f.past > 2 ? 1.25 : (ca - b.len) / b.R > -0.6 ? 0 : 0.5)) continue;   // none lying on the bow wave
    const slew = f.past > 0.3 ? cc / (ca - b.len * 0.45) : (cc < 0 ? -0.6 : 0.6), l = Math.sqrt(1 + slew * slew), X = ((a - ca) + (c - cc) * slew) / l, Y = ((c - cc) - (a - ca) * slew) / l, rad = S * (0.15 + 0.15 * h3(s, i, j, 4)) * lo.size, kind = h3(s, i, j, 5);
    if (kind < 0.35) {   // a lump of turf, landed any way up
      const m = Math.max(Math.abs(X) / rad / 1.3, Math.abs(Y) / rad, (Math.abs(X) / 1.3 + Math.abs(Y)) / rad * 0.74); if (m < 1) { const hh = rad * 0.75 * Math.min(1, (1 - m) * 3.5) * (0.8 + 0.35 * X / rad); if (hh > 0.5 && (!best || hh > best.h)) best = { h: hh, mat: h3(s, i, j, 6) < 0.55 ? (m < 0.72 ? COL.fringe : COL.peat) : COL.peat }; }
    } else {             // a splat pulled out along its flight, thick end forward
      const x = X / rad / 2, D = Math.sqrt(x * x + Y * Y / rad / rad * (x < 0 ? 1 - 2.2 * x : 1)) * (1 + 0.45 * noise2(u, v, rad * 0.7, s)); if (D < 1) { const hh = P.splatHigh * clamp(rad / 14, 0.5, 2) * (1 - D * D); if (hh > 0.4 && (!best || hh > best.h)) best = { h: hh, mat: kind > 0.85 ? COL.clayWet : COL.mudWet }; }
    }
  }
  return best;
}
// What is under the ground. The slices carry their layers down with them, leaning back; the slip surface shows as a dark line.
function layers(W, u, v, z, d) {
  const n = 5 * noise2(u, v, 130, W.seed + 23);
  if (d < P.turf) return grass(W, u, v); if (d < P.peat + n) return COL.peat; if (d < P.brown + 2 * n) return noise2(u, z * 3, 30, W.seed + 25) > 0.55 ? COL.rust : COL.brown;
  return Math.floor((d + 3 * n) / 46) & 1 ? COL.clayA : COL.clayB;
}
export function matAt(W, u, v, z) {
  let c = W._wm; if (!c || c.u !== u || c.v !== v) {   // only to draw faster: the pictures ask for many heights at one place, so keep the last place. The rule needs no memory
    let top = null; const H = W.raw(u, v), R = W.rise(u, v); for (const p of plans(W)) if (reachable(p, u, v, p.reach)) { const o = hole(W, p, u, v, H); if (o.d > 0 && (!top || o.d > top.d)) { top = o; top.p = p; } }
    const o = top ? null : raised(W, u, v, R); c = W._wm = { u, v, H, top, L: 0 };
  }
  const t = c.top, d = c.H + c.L - z;                                                                                       // what was thrown up lies on the old ground; the layers under it have not moved
  if (d < 0) return noise2(u, z * 2.2, 26, W.seed + 27) > 0.25 ? COL.peat : noise2(u, z * 2, 40, W.seed + 28) > 0.3 ? COL.turf : COL.mud;   // rolled and shoved mud: all mixed up
  if (t && t.p.kind === 'beam') { const up = c.H - t.d - z, q = t.f.r / t.p.b.R; if (up < 26) return q < P.slot * 0.5 && up < 12 ? COL.char : COL.brick; }
  if (t && t.part === 2) { const up = z - (c.H - t.d), th = t.p.w * 0.5 * (1 - 0.6 * clamp(t.lead, 0, 1)); if (up > -th) return layers(W, u, v, z, -up); if (up > -th - Math.max(3, t.p.w * 0.04)) return COL.slip; }
  return layers(W, u, v, z, d);
}
