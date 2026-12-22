// Forest floor. The rule: every tree holds its own patch of the root mat, and the mat is cloth, not crumbs. It sags where the blow takes the soil from under it, tears first along the lines halfway
// between two trees, and a tree whose footing is gone takes its whole patch with it. So the edge is a row of bites and tongues set by the trees, and never the round line of the blow.
import fs from 'node:fs';
import { h1, h2, h3, cell1, clamp, mix, smooth, noise2, looseOf, scrapeOf, splitOf, RIM } from '../lib/world.mjs';
import { MAT } from '../lib/names.mjs';
export const P = JSON.parse(fs.readFileSync(new URL('../rules/forest.json', import.meta.url), 'utf8'));
export const steep = P.steep;
export const rim = P.rim.share;   // how high it throws its edge up, against soil (1)
export const lobe = (W, b, u, v) => 1 + P.lobe.rough * noise2(u + b.n * 911, v - b.n * 577, b.R * P.lobe.scale, W.seed + 97);
const C = { litter: [122, 102, 62], moss: [92, 108, 62], roots: [146, 92, 60], humus: [62, 48, 40], sub: [172, 136, 94], stone: [142, 142, 144], stoneB: [116, 116, 124], bark: [92, 72, 56], wood: [214, 178, 118], rootEnd: [190, 150, 104], strand: [112, 72, 50], char: [40, 36, 38], ash: [150, 144, 138], ember: MAT.hot };
const { trees: T, mat: M, tear: R, layers: Y, stones: Q, fall: F, pit: I, burn: B, clods: K, flap: L, rim: E, skid: Z, saplings: A } = P;

// Root plates are wider in wet ground than in dry.
const plateWide = (W) => mix(I.dry, I.wet, W.climate.wet || 0);
// ---- the trees: one in each square of a jittered grid. They belong to the place.
function tree(W, i, j) {
  const s = W.seed + 211, e = T.edge, w = 1 - 2 * e;
  return { i, j, id: Math.floor(h2(s, i, j) * 1e9), u: (i + e + w * h3(s, i, j, 1)) * T.S, v: (j + e + w * h3(s, i, j, 2)) * T.S, size: mix(T.sizeMin, T.sizeMax, h3(s, i, j, 3)), foot: mix(F.footMin, F.footMax, h3(s, i, j, 4)) };
}
// What the blows did to a tree. A pure function of the tree and the list of blows (kept in a table only to save time). Everything that shapes the ground only ever grows: push, cut, heat.
function fate(W, t) {
  const m = W.fates || (W.fates = new Map()), key = t.key || t.i * 65536 + t.j; let f = m.get(key); if (f) return f;
  let push = 0, d = 0, heat = 0, slid = 0, du = 1, dv = 0, swept = false;
  for (const b of W.records) {
    const g = W.inBlow(b, t.u, t.v); if (g.q > 7) continue;
    const q = g.q, x = t.u - b.u, y = t.v - b.v;
    if (q < 1) { const k = 1 - Math.pow(q * q, steep); d += b.D * g.k * k * k; }
    slid = Math.max(slid, slump(W, b, q, 1));
    if (b.hot) { heat = Math.max(heat, heatOf(W, b, q, t.u, t.v)); continue; }                                     // a beam burns trees where they stand
    if (b.shape === 'skid' && q < 1) swept = true;
    const p = b.shape === 'skid' ? (q < 1 ? Z.push : Z.push - (q - 1) * Z.fade) * (0.3 + 0.7 * smooth(g.along * 3.2)) : b.shape === 'line' ? F.trench * (q < 1 ? 1 : 1 - (q - 1) / 0.8) : clamp((b.R - F.smallR) / (F.fullR - F.smallR), 0, 1) * (q < 1 ? 1.35 - 0.35 * q : 1 - (q - 1) / F.reach);
    if (p > push) {
      push = p; const a = x * b.cx + y * b.sy, c = -x * b.sy + y * b.cx, r = Math.sqrt(x * x + y * y) || 1, s = c < 0 ? -1 : 1;
      if (b.shape === 'round') { du = x / r; dv = y / r; }                                                       // a blast throws them outward
      else if (b.shape === 'skid') { const o = (g.past > 0.3 ? 0.25 * clamp(g.across, -2, 2) : (0.7 - 0.42 * smooth(g.along * 3)) * s), l = Math.sqrt(1 + o * o); du = (b.cx - b.sy * o) / l; dv = (b.sy + b.cx * o) / l; }   // a skid pushes them over forward, and only a little outward: that alone tells the way it went
      else { const f0 = b.shape === 'body' ? 0.8 : 0.35, o = b.shape === 'body' ? 0.6 * s : -0.94 * s; du = b.cx * f0 - b.sy * o; dv = b.sy * f0 + b.cx * o; }   // a body drags them along; a trench cuts their roots on one side and they fall in, across it
    }
  }
  const down = push > t.foot, gone = d > F.gone * t.foot, burnt = heat > 0.25;
  f = { push: push / t.foot, d, slid, heat, du, dv, down: down || gone, gone, burnt, swept, spin: h3(W.seed + 219, t.i, t.j, 1) };
  m.set(key, f); return f;
}
// Burnt ground beside a beam, 1 at the lip to 0, in tongues. Dry floors carry the fire far, wet ones hardly at all.
function heatOf(W, b, q, u, v) {
  if (q > 6.5) return 0;
  const x = u - b.u, y = v - b.v, l = clamp(x * b.cx + y * b.sy, 0, b.len), pu = b.u + l * b.cx, pv = b.v + l * b.sy, up = clamp(1 + B.uphill * (W.H0(u, v) - W.H0(pu, pv)) / (q * b.R + 40), 0.45, 2.4);   // it runs uphill
  const w = mix(B.widthDry, B.widthWet, W.climate.wet || 0) * up * (1 + B.tongue * noise2(u, v, 95, W.seed + 131) + 0.35 * B.tongue * noise2(u, v, 23, W.seed + 137));
  return clamp(1.25 * (1 - (q - 1) / w), 0, 1);
}
// The nine nearest trees; which one holds this spot, and how firmly (0 on the line between two trees, 1 near a trunk).
function hold(W, u, v) {
  const wu = u + T.warp * noise2(u, v, T.warpScale, W.seed + 101), wv = v + T.warp * noise2(u, v, T.warpScale, W.seed + 103), ci = Math.floor(u / T.S), cj = Math.floor(v / T.S), near = [];
  let a = null, r1 = 1e9, r2 = 1e9, o = null;
  for (let j = -1; j <= 1; j++) for (let i = -1; i <= 1; i++) {
    const t = tree(W, ci + i, cj + j), x = wu - t.u, y = wv - t.v, r = Math.sqrt(x * x + y * y) / t.size; near.push(t);
    if (r < r1) { r2 = r1; o = a; r1 = r; a = t; } else if (r < r2) { r2 = r; o = t; }
  }
  return { t: a, o, r: r1, gap: r2 - r1, k: smooth((r2 - r1) / (M.holdWidth * T.S)), near };
}
// ---- what lies under the ground: layers that follow the surface, so they line up from hole to hole by depth. The roots are thick under a trunk and thin between trees.
export function matAt(W, u, v, z) {
  const D0 = W.H0(u, v) - z, lift = W.raw(u, v) - z, D = (D0 < Y.litter ? D0 : Math.max(lift, Y.roots + Y.rootsNear)) + Y.wobble * noise2(u, v, Y.wobbleScale, W.seed + 107);   // thrown soil lies on the old ground: litter on top of it, and the layers below have not moved
  if (D < Y.litter + Y.wobble * noise2(u, v, Y.wobbleScale, W.seed + 107)) return floorMat(W, u, v, hold(W, u, v).k);
  if (D < Y.roots + Y.rootsNear && D < Y.roots + Y.rootsNear * hold(W, u, v).k) return C.roots;
  if (D < Y.topsoil) return C.humus;
  if (D < Y.subsoil) return C.sub;
  if (D > Y.broken) return C.stoneB;
  const a = u * 0.83 + v * 0.56, b = v * 0.83 - u * 0.56, i = Math.floor(a / 44), j = Math.floor(b / 38 + 0.5 * (i & 1)), k = Math.floor(z / 25 + h2(W.seed + 113, i, j)), r = h3(W.seed + 109, i, j, k), full = (D - Y.subsoil) / (Y.broken - Y.subsoil);
  const x = a / 44 - i - 0.5, y = b / 38 + 0.5 * (i & 1) - j - 0.5, w = z / 25 + h2(W.seed + 113, i, j) - k - 0.5, in3 = x * x + y * y + w * w;   // rounded stones, touching near the bottom
  return r < 0.25 + 0.75 * full && in3 < 0.1 + 0.4 * full ? (r * 97 % 1 < 0.6 ? C.stone : C.stoneB) : C.sub;
}
const floorMat = (W, u, v, k) => (k + 0.7 * noise2(u, v, 46, W.seed + 127) > 1.25 - 0.5 * (W.climate.wet || 0) ? C.moss : C.litter);   // moss on the firm patches round the trunks, litter in between

export function breakAt(W, u, v) {
  const up = W.rise(u, v), H = W.raw(u, v) + up.L, wet = W.climate.wet || 0, X = hold(W, u, v), t = X.t, f = fate(W, t);
  let d = 0, peel = 0, fringe = 0, shake = 0, run = 0, slid = 0, wide = 0, swept = false, heat = 0, pool = null, stomp = 0, foot = 0, big = 1, roll = null, scrape = 0, split2 = 0, furl = null, fine = null;
  for (const b of W.records) {
    const g = W.inBlow(b, u, v), q = g.q; if (q > 7) continue; 
    if (q < 1) { const k = 1 - Math.pow(q * q, steep); d += b.D * g.k * k * k; if (!b.hot) run = Math.max(run, spill(W, b, u, v, wet)); if (wet > 0.45 && b.D > 20) { const l = poolLevel(W, b); if (pool === null || l < pool) pool = l; } }
    if (b.hot) { heat = Math.max(heat, heatOf(W, b, q, u, v)); continue; }
    if (b.shape === 'skid') {
      const lo = looseOf(g); if (lo && lo.share > foot) { foot = lo.share * (g.past > 0.3 && g.past < 2.2 ? Z.heapSods : 1); big = lo.size; fine = b; }
      const c = rollOf(W, b, g, u, v); if (c && (!furl || c.h > furl.h)) furl = c;
      if (scrapeOf(b, g, W.seed)) scrape = 1; if (g.along > 0.22 && splitOf(b, g, W.seed, 4)) split2 = 1;
    } else foot = Math.max(foot, q < 0.92 ? Math.max(0.06, 1 - (0.92 - q) * Math.max(1.6, b.R / 420)) : q < K.reach ? Math.pow(Math.max(1, q), -3) : 0);   // torn sods: most at the foot of the wall, then fewer with the cube of the distance
    slid = Math.max(slid, slump(W, b, q, X.k)); let bare = 0;
    if (b.shape !== 'round') {
      const e = (b.shape === 'skid' ? Z.at + Z.bite * (0.5 - X.k) : P.peel.at + P.peel.bite * (0.5 - X.k)) - q + 0.12 * noise2(u, v, 38, W.seed + 141);   // how far inside the torn edge we are, in radii
      bare = clamp(e * 8, 0, 1) * (b.shape === 'body' ? clamp(1.7 - 1.1 * g.along, 0, 1) : 1); peel = Math.max(peel, bare);
      if ((b.shape === 'line' || (b.shape === 'skid' && g.along > 0.2 && g.past < 0.2)) && e > 0) { const l = ((u - b.u) * b.cx + (v - b.v) * b.sy + (b.shape === 'skid' ? Math.abs(g.across) * b.R * 1.1 : 0)) / P.peel.fringeStep, i = Math.floor(l), n = h2(W.seed + 143, i, b.n), len = (b.shape === 'line' ? P.peel.fringe : Z.fringe) * n * n; if (e < 0.1 + len && Math.abs(l - i - 0.5) < 0.32 * (1.2 - e / (0.1 + len))) fringe = 13 + 45 * e * e; }   // cut roots stick out of the edge like a fringe
    }
    if (b.type === 'stomp') { stomp = Math.max(stomp, arc(W, b, u, v)); if (q < 0.62 + 0.2 * noise2(u, v, 21, W.seed + 145)) swept = true; }
    else { const k = clamp(1 - (q - 0.95) * Math.max(1 / R.reach, b.R / R.most), 0, 1) * (1 - bare) * (b.shape === 'skid' ? Z.tears : 1); shake = Math.max(shake, k); wide = Math.max(wide, k * clamp(b.R / R.fullR, 0.5, 1.15)); }
    if (b.shape === 'body') { const c = carpet(W, b, u, v); if (c && (!roll || c.h > roll.h)) roll = c; }
  }
  // the mat: sags with the hole up to a limit, and tears where the hole is too deep for it
  const rag = 1 + M.ragged * (1.3 - wet) * noise2(u, v, M.raggedScale, W.seed + 139);
  const lim = (f.down ? M.weak : M.tearEdge + M.tearCore * X.k) * rag * (1 + M.wetHold * (wet - 0.5)) * (1 - heat) * (1 - peel);
  const sag = slid + Math.min(d * M.spring, M.sagCore + M.sagEdge * (1 - X.k) * (0.5 + wet)), torn = d > lim, deep = d + M.thick, open = torn && deep > sag;     // where the mat is gone the ground is lower by the mat's own thickness: that is the little cliff at every torn edge
  // rest: how far down the ground is for any reason but the hole itself. Every part of it only grows, so nothing can be handed back
  let depth = open ? deep : sag, rest = sag, crack = 0, mat = open ? (deep > Y.topsoil - 6 && d < run ? C.humus : null) : swept ? C.roots : floorMat(W, u, v, X.k);
  // open tears along the line between two trees
  if (shake > 0 || stomp > 0 || split2) {
    const split = split2 || X.o && h1(W.seed + 149, (t.id ^ X.o.id) >>> 0) < shake * shake * R.share * (1.4 - 0.6 * wet) && X.gap < R.width * wide * (1.25 - 0.4 * wet) * rag;
    if (split || stomp > 0) { rest = sag + R.depth; if (rest > depth) { depth = rest; crack = 1; } }
  }
  // the pit a root plate leaves; the channels a burnt stump leaves
  if (f.down && !(f.burnt && !f.push)) { const r = X.r / (I.r * T.S * plateWide(W)), p = r < 1 ? I.depth * (1 - r * r) * (1 - r * r * r * r) * clamp(X.k * 5, 0, 1) : 0; if (p > 1) rest = Math.max(rest, slid + p); if (p > 1 && slid + p > depth) { depth = slid + p; mat = p > 7 ? null : mat; crack = 0; } }
  if (heat > 0) { const l = sag + B.loss * smooth(heat * 2); rest = Math.max(rest, l); if (l > depth) depth = l; if (f.burnt) { const c = channel(W, t, u, v) * smooth(f.heat * 1.6); rest = Math.max(rest, c); if (c > depth) { depth = c; mat = C.char; crack = 0; } } }
  if (heat > 0.02) mat = burntMat(W, heat, u, v, d, mat);
  if (torn && scrape) { rest = Math.max(rest, deep + Z.groove); if (rest > depth) { depth = rest; mat = deep > Y.topsoil ? C.humus : C.roots; } }
  let h = H - depth;
  if (d <= 0 && up.L > 1 && !crack && heat <= 0) { const o = edgeOf(W, X, f, up, u, v, wet); if (o) { h += o.h; if (o.mat) mat = o.mat; } }
  if (d <= 0 && furl && H - up.L + furl.h > h) { h = H - up.L + furl.h; mat = furl.mat; crack = 0; }   // only on ground nobody has dug
  // stones stand proud of the hole, but never above where the ground was when they came to light, and never fill a tear or a pit
  if (open && deep > Q.gate[0]) { const z = Math.min(H - rest, Math.max(Math.min(stone(W, u, v, 0), H - Q.gate[0]), deep > Q.gate[1] ? Math.min(stone(W, u, v, 1), H - Q.gate[1]) : -1e9)); if (z > h) { h = z; mat = C.stone; crack = 0; } }
  if (wet > 0.7 && f.down && !f.burnt && f.d < 10 && X.r < I.r * T.S * plateWide(W)) { const l = W.H0(t.u, t.v) - f.slid - I.depth * 0.55; if (l > h && (pool === null || l > pool)) pool = l; }   // the pits hold water
  const water = pool !== null && pool > h + 1 ? pool : null, p = pieces(W, X, u, v, h, H, { d, lim, torn: open, heat, foot, big, fine, wet, roll, f, peel, fringe });
  return { h, mat, crack, crackMat: C.roots, piece: p ? p.h : 0, pmat: p ? p.mat : null, wet: water, wetMat: [58, 74, 70] };
}
// The raised edge is the mat itself, pushed up and folded back over itself, underside up. Each tree's patch folds as one petal, split from the next along the line between them; a trunk holds its patch highest.
function edgeOf(W, X, f, up, u, v, wet) {
  const b = up.b, D = b.D;
  if (b.shape === 'skid') {
    const g = W.inBlow(b, u, v), c = Math.abs(g.across);
    if (g.past > 0.3) return null;
    const s = g.across < 0 ? 1 : 2, x = g.a - c * b.R * 0.9, w = cell1(x, RIM.wedge * b.R / 139, 0.6, W.seed + 223 + s * 31 + b.n * 57), t = (x - w[1]) / (w[2] - w[1]);   // the edge's own wedges: each a flap of mat thrown out and forward, wide at its front
    const F = b.R * Z.flap * (0.15 + 0.85 * t * t) * smooth(g.along * 2.6 - 0.12) * (0.75 + 0.5 * h2(W.seed + 231 + s, w[0], b.n)) * (1 + 0.25 * noise2(u, v, 19, W.seed + 233));
    const o = fold(W, u, v, (g.q - 1) * b.R, F, E.thick * (0.5 + 0.8 * g.along)), lift = up.L * (Z.grow * g.along - 0.45) * clamp((up.L - 1) / 5, 0, 1);   // low at the start, taller toward the end
    return o ? { h: lift + o.h, mat: o.mat } : { h: lift, mat: null };
  }
  const lift = up.L * E.plate * (X.k - 0.35) * clamp((up.L - 1) / 5, 0, 1);   // higher where a root plate holds it, lower along the lines between
  if (f.down) return { h: lift, mat: null };     // its whole plate is already up on edge
  const F = clamp(b.R * E.fold, 18, E.most) * (0.35 + 0.9 * h2(W.seed + 235, X.t.id, b.n)) * smooth(X.gap / 70) * (1 + 0.3 * noise2(u, v, 23, W.seed + 233)), o = fold(W, u, v, (up.q - 1) * b.R, F, E.thick);
  return o ? { h: lift + o.h, mat: o.mat } : { h: lift, mat: null };
}
// The mat rolled up ahead of a skidding body: one thick roll at the blunt end, bent back round it, and two thinner ones it has pushed on.
function rollOf(W, b, g, u, v) {
  const c = Math.abs(g.across); if (g.past < 0.1 || g.past > 2.3 || c > 1.6) return null;
  const x = g.past + 0.3 * c * c + 0.07 * noise2(u, v, 45, W.seed + 163), k = x < Z.rolls[1] ? 0 : x < Z.rolls[2] ? 1 : 2, e = (x - Z.rolls[k]) / (Z.rolls[k + 1] - Z.rolls[k]) * 2 - 1, w = c / Z.rollW[k]; if (Math.abs(e) >= 1 || w >= 1) return null;
  return { h: b.D * Z.rollH[k] * Math.sqrt(1 - e * e) * Math.sqrt(1 - w * w * w * w) * (1 + 0.15 * noise2(u, v, 28, W.seed + 165)), mat: e > 0.25 ? floorMat(W, u, v, 0.8) : e > -0.1 + 0.15 * noise2(u, v, 20, W.seed + 167) ? C.humus : C.roots };   // roots at the back, soil on the crest, the old floor in front
}
function fold(W, u, v, s, F, thick) {   // s: units out from the lip; F: how far the flap reaches
  if (F < 8 || s < 0 || s > F) return null; const e = s / F, n = e > 0.7 ? Math.sqrt(1 - (e - 0.7) * (e - 0.7) / 0.09) : 1;
  return { h: thick * n * (0.5 + 0.75 * e), mat: e < 0.22 + 0.12 * noise2(u, v, 16, W.seed + 237) ? C.humus : e > 0.94 ? C.rootEnd : Math.abs(noise2(u, v, 27, W.seed + 238)) < 0.07 ? C.strand : C.roots };   // underside up: dark soil at the fold, then roots, pale torn ends at the tip
}
// The trees a skid carried off, jammed across the heap. Worked out once per skid.
function jam(W, b) {
  const m = W.jams || (W.jams = new Map()); let L = m.get(b); if (L) return L; L = [];
  for (let i = 0; i < Z.logs; i++) {
    const q = (k) => h3(W.seed + 239, b.n, i, k), a = b.len + b.R * (0.7 + 0.95 * q(1)), c = b.R * 1.5 * (q(2) - 0.5), t = 1.57 + (q(3) - 0.5) * 1.5, cu = b.u + a * b.cx - c * b.sy, cv = b.v + a * b.sy + c * b.cx;
    L.push({ u: cu, v: cv, x: b.cx * Math.cos(t) - b.sy * Math.sin(t), y: b.sy * Math.cos(t) + b.cx * Math.sin(t), half: b.R * (0.45 + 0.4 * q(4)), r: T.trunkR * (0.8 + 0.4 * q(5)), z: W.raw(cu, cv) + b.D * (0.5 - 0.22 * q(1)) + 8, tilt: (q(6) - 0.5) * 0.35 });
  }
  m.set(b, L); return L;
}
// Dark topsoil runs down the wall in streaks, further when it is wet: how deep it gets on this side of the blow.
function spill(W, b, u, v, wet) {
  if (b.shape === 'skid') { const a = (u - b.u) * b.cx + (v - b.v) * b.sy, c = (v - b.v) * b.cx - (u - b.u) * b.sy; return Y.topsoil + 55 * clamp((0.5 + 0.5 * noise2(a * 0.09, c, 13, W.seed + 147) - 0.42) * 2.2, 0, 1); }   // dragged along with the body
  const x = u - b.u, y = v - b.v, r = Math.sqrt(x * x + y * y) || 1, k = b.shape === 'line' ? b.R * 2 : b.R / r, n = 0.5 + 0.5 * (b.shape === 'line' ? noise2(x * b.cx + y * b.sy, (y * b.cx > x * b.sy ? 999 : 0), 26, W.seed + 147) : noise2(x * k, y * k, 34 * Math.sqrt(Math.max(1, b.R / 480)), W.seed + 147));
  return Math.min(b.D * 0.8, Y.topsoil + P.spill * (0.5 + 0.8 * wet) * (0.5 + Math.min(b.D, 300) / 200) * clamp((n - 0.4) * 1.9, 0, 1)) + 5 * noise2(u, v, 15, W.seed + 148);
}
// Wet ground slumps: outside the hole it drops in steps, with the mat still on it. The steps bend round the trees.
function slump(W, b, q, k) {
  if (b.hot || q > P.slump.reach + 0.2) return 0;
  const wet = clamp((W.climate.wet - P.slump.from) / (1 - P.slump.from), 0, 1); if (wet <= 0 || b.D < 20) return 0;
  const s = clamp((P.slump.reach - q + 0.22 * (0.5 - k)) / P.slump.tread, 0, P.slump.steps), i = Math.floor(s);
  return P.slump.drop * b.D * wet * (i + smooth((s - i) * 7));
}
function burntMat(W, heat, u, v, d, mat) {
  if (d > Y.topsoil) return heat >= 1 && d < 75 ? C.char : mat;
  if (heat < 0.07 + 0.05 * noise2(u, v, 19, W.seed + 153) && (W.climate.wet || 0) < 0.5) return C.ember;
  return heat > 0.62 + 0.25 * noise2(u, v, 27, W.seed + 151) ? C.ash : C.char;
}
// A stomp is a dent with one curved tear on one side.
function arc(W, b, u, v) {
  const a = h1(W.seed + 157, b.n) * 6.2831853, ax = Math.cos(a), ay = Math.sin(a), x = (u - b.u) / b.R + 0.4 * ax, y = (v - b.v) / b.R + 0.4 * ay, r = Math.sqrt(x * x + y * y), c = (x * ax + y * ay) / (r || 1);
  return c > 0.35 && Math.abs(r - 1.12 - 0.1 * noise2(u, v, 24, W.seed + 159)) < 0.075 * (c - 0.35) / 0.65 ? 1 : 0;
}
// A body skidding in pushes the mat up ahead of it like a carpet: two or three rolls past the end of its slide.
function carpet(W, b, u, v) {
  const x = u - b.u, y = v - b.v, a = x * b.cx + y * b.sy - b.len, c = (-x * b.sy + y * b.cx) / b.R; if (a < -0.4 * b.R || a > 1.6 * b.R || Math.abs(c) > 1.1) return null;
  const s = (a / b.R + 0.75 * c * c + 0.1 * noise2(u, v, 45, W.seed + 163) - 0.42) / 0.34, k = Math.floor(s); if (k < 0 || k > 2) return null;
  const w = 0.95 - 0.18 * k; if (Math.abs(c) > w) return null;
  const e = s - k - 0.5, up = Math.sqrt(Math.max(0, 1 - 4 * e * e)) * (1 - 0.7 * (c / w) * (c / w)); if (up < 0.15) return null;
  return { h: (44 - 13 * k) * up, mat: e < -0.18 ? C.roots : C.litter };
}
// Where the fire followed the roots of a burnt stump: five arms and a hole in the middle.
function channel(W, t, u, v) {
  const x = u - t.u + 7 * noise2(u, v, 30, W.seed + 167), y = v - t.v + 7 * noise2(u, v, 30, W.seed + 169), r = Math.sqrt(x * x + y * y), Rr = B.channelLen * T.S * t.size; if (r > Rr) return 0;
  const a0 = h1(W.seed + 173, t.id) * 6.2831853; let best = r < 20 ? 1 : 0;
  for (let i = 0; i < B.arms; i++) { const a = a0 + i * 6.2831853 / B.arms, l = x * Math.cos(a) + y * Math.sin(a), c = Math.abs(-x * Math.sin(a) + y * Math.cos(a)), w = 11 * (1 - r / Rr) + 2; if (l > 0 && c < w) best = Math.max(best, 1 - 0.6 * r / Rr); }
  return best * B.channel;
}
// Stones in the broken rock: fixed in the place. Each stays, standing proud of the floor, until the hole at its middle is deeper than its middle.
function stone(W, u, v, n) {
  const S = Q.S[n], step = Q.step[n], from = n ? Y.broken - 30 : Y.subsoil, i = Math.floor(u / S), j = Math.floor(v / S), s = W.seed + 179 + n * 7, cu = (i + 0.38 + 0.24 * h3(s, i, j, 1)) * S, cv = (j + 0.38 + 0.24 * h3(s, i, j, 2)) * S;
  const r = Q.r[n] * (0.6 + 0.4 * h3(s, i, j, 3)), x = Math.abs(u - cu), y = Math.abs(v - cv), far = Math.max(x, y, (x + y) * 0.72); if (far > r) return -1e9;
  const H = W.raw(cu, cv), dc = W.cut(cu, cv) + M.thick; let k = Math.max(1, Math.floor((dc - from) / step + h3(s, i, j, 4)) + 1);
  let n0 = 0; while (h3(s, i, j, 4 + k) > Q.share[n]) { k++; if (++n0 > 3) return -1e9; }   // look past the gaps, so a stone below a gap is already there before the hole reaches it
  const zc = H - (from + (k - h3(s, i, j, 4)) * step);   // the first stone whose middle is still below the hole
  return zc + Math.min(r * 0.6, (r - far) * 1.6);
}
// The pool in a wet hole: flat, and holes that run into each other share the lowest level.
function poolLevel(W, b) {
  const m = W.pools || (W.pools = new Map()); let l = m.get(b); if (l !== undefined) return l;
  const own = (c) => { const L2 = c.shape === 'line' ? c.len * 0.5 : c.shape === 'skid' ? c.len * 0.2 : 0, x = c.u + c.cx * L2, y = c.v + c.sy * L2, e = c.R * 0.42; let z = 1e9; for (let i = 0; i < 5; i++) { const a = i === 1 ? 1 : i === 2 ? -1 : 0, o = i === 3 ? 1 : i === 4 ? -1 : 0; z = Math.min(z, W.raw(x + c.cx * a * (e + L2 * 0.7) - c.sy * o * e, y + c.sy * a * (e + L2 * 0.7) + c.cx * o * e) - M.thick - c.D * (i ? 0.92 : 1)); } return z + c.D * 0.5 * (W.climate.wet - 0.45); };
  l = own(b); for (const c of W.records) if (Math.hypot(c.u - b.u, c.v - b.v) < 0.85 * (b.R + c.R)) l = Math.min(l, own(c));
  m.set(b, l); return l;
}

// ---- loose things on top: trunks, plates on edge, logs, torn sods, hanging mat, root ends
function pieces(W, X, u, v, h, H, o) {
  let best = o.roll && !o.torn ? o.roll : null; const put = (z, mat) => { if (z > 0.5 && (!best || z > best.h)) best = { h: z, mat }; };
  for (const t of X.near) {
    const x = u - t.u, y = v - t.v, rr = x * x + y * y; if (rr > 280 * 280) continue;
    const f = fate(W, t), tr = T.trunkR * t.size;
    if (f.burnt) { if (!f.gone && rr < tr * tr) put(H - f.d - h + 14 + 40 * h1(W.seed + 181, t.id), C.char); continue; }
    if (!f.down) {   // standing: upright, or leaning over away from the blow
      const lean = f.push > 0.25 ? F.lean * smooth((f.push - 0.25) / 0.75) : 0, ht = mix(T.standMin, T.standMax, h1(W.seed + 183, t.id)) * (1 - 0.7 * lean), tw = tr * (lean > 0.05 ? 0.72 : 1), a = x * f.du + y * f.dv, c = x * f.dv - y * f.du, l = clamp(a, 0, lean * ht);
      if ((a - l) * (a - l) + c * c < tw * tw) { const top = H - f.slid - Math.min(f.d * M.spring, M.sagCore) + (lean > 0.05 ? mix(0.45 * ht, ht, clamp((a + tw) / (lean * ht + 2 * tw), 0, 1)) : ht) - h; put(top, C.bark); }
      continue;
    }
    if (f.gone && (f.swept || f.spin > F.keep)) continue;   // a skid carries them off
    let du = f.du, dv = f.dv; if (f.gone) { const a = f.spin * 40; du = Math.cos(a); dv = Math.sin(a); }
    const a = x * du + y * dv, c = x * dv - y * du, len = T.logLen * (f.gone ? 0.7 : 1) * (0.8 + 0.2 * h1(W.seed + 187, t.id)), pr = I.plateR * T.S * t.size * plateWide(W) * (f.gone ? 0.6 : 0.8), hinge = f.gone ? 0 : pr * 0.55;
    const k = (a - hinge) / (len - hinge);
    if (k > 0 && k < 1) {
      const w = tr * (1 - 0.45 * k); if (Math.abs(c) < w) put(4 + w * 1.7 * Math.sqrt(1 - (c / w) * (c / w)), k > 0.955 ? C.wood : C.bark);
      else if (k > 0.4) { const e = (a - 0.6 * Math.abs(c)) / 24, m = Math.floor(e), n = h2(W.seed + 189, t.id, m * 2 + (c > 0 ? 1 : 0)); if (Math.abs(e - m - 0.5) < 0.13 && Math.abs(c) < 14 + 30 * n * (1.15 - k)) put(9, C.bark); }
    }
    if (Math.abs(a - hinge) < I.plateThick * 0.5 && Math.abs(c) < pr) put((f.gone ? 0 : H - f.slid - 6 - h) + pr * (f.gone ? 0.7 : 1.25) * Math.sqrt(1 - (c / pr) * (c / pr)) * (0.85 + 0.15 * noise2(c, t.id % 97, 9, W.seed)), a < hinge ? C.roots : C.humus);
  }
  for (const b of W.records) if (b.shape === 'skid') {
    const a = (u - b.u) * b.cx + (v - b.v) * b.sy - b.len; if (a < -0.3 * b.R || a > 2.8 * b.R || Math.abs((v - b.v) * b.cx - (u - b.u) * b.sy) > 2 * b.R) continue;
    for (const l of jam(W, b)) { const x = u - l.u, y = v - l.v, s = x * l.x + y * l.y, c = x * l.y - y * l.x; if (Math.abs(s) < l.half && Math.abs(c) < l.r) put(Math.min(95, l.z + s * l.tilt + l.r * 1.2 * Math.sqrt(1 - (c / l.r) * (c / l.r)) - h), Math.abs(s) > l.half - 5 ? C.wood : C.bark); }
  }
  {   // saplings: one in a cell at most, thin, and the first to go over
    const i = Math.floor(u / A.S), j = Math.floor(v / A.S), s = W.seed + 251; if (h3(s, i, j, 1) < A.share) {
      const t = { key: 'S' + i + ',' + j, i, j, id: Math.floor(h2(s, i, j) * 1e9), u: (i + 0.42 + 0.16 * h3(s, i, j, 2)) * A.S, v: (j + 0.42 + 0.16 * h3(s, i, j, 3)) * A.S, size: 1, foot: mix(A.footMin, A.footMax, h3(s, i, j, 4)) }, f = fate(W, t), x = u - t.u, y = v - t.v, ht = A.h * (0.7 + 0.5 * h3(s, i, j, 5));
      if (f.burnt || f.swept || f.d > 25) { /* gone */ } else if (f.down) { const a = x * f.du + y * f.dv, c = Math.abs(x * f.dv - y * f.du), k = a / ht; if (k > 0 && k < 1 && (c < A.r || (k > 0.3 && c < 13 * (1.1 - k) && (a - c * 0.8) % 9 < 3 && a > c))) put(c < A.r ? 9 : 7, c < A.r ? C.bark : C.moss); } else if (x * x + y * y < A.r * A.r) put(ht, C.bark);
    }
  }
  if (o.torn && o.fringe) put(H - o.fringe - h, C.rootEnd);
  if (o.torn && o.heat < 0.3 && !o.peel) {   // tongues of mat hanging down the wall from the torn edge
    const n = 0.5 + 0.5 * noise2(u, v, L.scale, W.seed + 191), reach = L.drop * (0.55 + 0.9 * o.wet) * clamp((n - 0.42) * 3.2, 0, 1.2);
    if (o.d - o.lim < reach) put(L.thick, floorMat(W, u, v, X.k));
  }
  for (let g = 0; g < (o.fine ? 2 : 1); g++) if (o.foot > 0 && o.heat < 0.3) {
    const KS = g ? K.S * 0.6 : K.S, i = Math.floor(u / KS), j = Math.floor(v / KS), s = W.seed + 193 + g * 5, cu = (i + 0.27 + 0.46 * h3(s, i, j, 1)) * KS, cv = (j + 0.27 + 0.46 * h3(s, i, j, 2)) * KS;
    if (h3(s, i, j, 3) < K.share * (1.25 - 0.5 * o.wet) * o.foot * (o.fine ? 1.5 : 1)) { const r = K.r * KS * o.big * (0.5 + 0.5 * h3(s, i, j, 4)) * (1 + 0.5 * noise2(u, v, 13, s)); const x = u - cu, y = v - cv, a = o.fine ? (x * o.fine.cx + y * o.fine.sy) * 0.65 : x, c = o.fine ? (y * o.fine.cx - x * o.fine.sy) * 1.35 : y; if (a * a + c * c < r * r) put(K.h * o.big, h3(s, i, j, 5) < (o.fine ? 0.75 : 0.55) ? C.roots : C.moss); }
  }
  return best;
}
