// A street. The rule: the road is a stiff plate on soft ground, so it breaks by bending: rays run out from the blow, then cracks across them, and every piece stays FLAT.
// A plate takes the depth of the cut at its two ends and nothing in between, so it tips down toward the hole; it goes when the cut under its middle is past what it can bridge.
// Paint is read in the plate's own place before it moved, so a line is straight on its plate, breaks at the plate's edge, and is gone where the plate is gone.
// Paving stones, kerb lengths, the old concrete and the pipes belong to the place. Only the rays belong to the blow. Several blows: the drops add up and the cracks are all kept, so order can not matter.
// The raised edge is plates and stones tipped up round the hole, the side toward it highest, their paint with them. A plate is only lifted where no other blow has dug. A skidding body tilts them along both sides, shoves them the way it went, and stacks them where it stops.
import fs from 'node:fs';
import { h1, h2, h3, cell1, clamp, mix, smooth, noise2, bowl, riseOf, looseOf, scrapeOf, RIM } from '../lib/world.mjs';
import { MAT } from '../lib/names.mjs';
export const P = JSON.parse(fs.readFileSync(new URL('../rules/city.json', import.meta.url), 'utf8'));
export const steep = P.steep, rim = P.rim;
const S = P.street, Y = P.layers, PL = P.plates, SL = P.slide, ST = P.stones, PIPES = [P.pipes.main, P.pipes.gas, P.pipes.duct, P.pipes.sewer];
const K1 = S.half + S.kerbW, K2 = K1 + S.stone * S.rows;                                          // where the kerb ends, where the pavement ends
const VOID = [46, 41, 41], UNDER = [58, 48, 42], SCRAPE = [186, 160, 124], YARD = [150, 146, 140], PIPE = [MAT.pipe, [176, 148, 66], [150, 120, 104], [146, 82, 66]], INSIDE = [26, 30, 34], FILL = [110, 84, 62], BEDDING = [184, 160, 116], KERB = [188, 186, 180], TAR = [30, 28, 34], WATER = [52, 104, 128];
const shade = (c, k) => [c[0] * k, c[1] * k, c[2] * k];

// ---- the street's own frame: a along it, x across it (0 is the middle)
const alongOf = (W, u, v) => u * W.jc + v * W.js, acrossOf = (W, u, v) => -u * W.js + v * W.jc;
const U = (W, a, x) => a * W.jc - x * W.js, V = (W, a, x) => a * W.js + x * W.jc;
export function H0(W, u, v) {                                                                      // a town levels its land: only a share of the site's own heights is left
  const a = alongOf(W, u, v), x = acrossOf(W, u, v), r = Math.abs(x), road = S.grade * W.base(U(W, a, 0), V(W, a, 0));
  if (r < S.half) return road - S.camber * (r / S.half) * (r / S.half);
  const z = road - S.camber + S.kerbH;
  return r < K2 ? z : mix(z, S.grade * W.base(u, v), smooth((r - K2) / S.blend));
}
export const lobe = (W, b, u, v) => (1 + 0.1 * noise2(u + b.n * 911, v - b.n * 577, b.R * 0.6, W.seed + 97)) / (b.shape === 'skid' ? P.skid.narrow : 1);   // paving holds together, so a skid tears a narrower strip than in soil
const cutOf = (W, b, a, x) => { const f = W.inBlow(b, U(W, a, x), V(W, a, x)); return f.q < 1 ? b.D * f.k * bowl(f.q, steep) : 0; };
const cutAt = (W, a, x) => W.cut(U(W, a, x), V(W, a, x));

// ---- the raised edge. How high blow b throws up the ground at a place, and how much of that is left by the other blows: nothing within `margin` of any other crater. It only ever shrinks as blows are added.
const riseAt = (W, b, a, x) => { const u = U(W, a, x), v = V(W, a, x); return riseOf(b, W.inBlow(b, u, v), u, v, W.seed) * P.rim; };
function calm(W, b, a, x, margin) { let k = 1; for (const o of W.records) if (o !== b) k = Math.min(k, smooth((W.inBlow(o, U(W, a, x), V(W, a, x)).q - 1 - margin / o.R) / RIM.fade)); return k; }
// Which blows have dug at a point: a blow may raise a plate there only if no other blow has.
function dug(W, u, v) { let n = 0, own = null; for (const b of W.records) if (W.inBlow(b, u, v).q < 1) { n++; own = b; } return { n, may: (b) => n === 0 || (n === 1 && own === b) }; }

// ---- the road's plates round one blow. The angle is a diamond angle (one division): even steps of it crowd toward "along" and "across", which is where a road likes to crack.
function ray(T, N) { const t = ((T % N) + N) % N * 4 / N, q = Math.floor(t), f = t - q, g = 1 - f, l = Math.sqrt(f * f + g * g); return q === 0 ? [g / l, f / l] : q === 1 ? [-f / l, g / l] : q === 2 ? [-g / l, -f / l] : [f / l, -g / l]; }
function plate(W, b, a, x) {
  const s = W.seed * 31 + b.n * 101 + 7, L = clamp(PL.a + PL.b * b.R, PL.lo, PL.hi); let Rh = PL.holeAt * b.R, fw = null;   // c: the cracks across the rays sit at c*k*k, so plates are small in the middle and L long at the rim
  const ba = alongOf(W, b.u, b.v), bx = acrossOf(W, b.u, b.v); let oa = ba, ox = bx, m, n, e, i, side = 0, al = 0, half, lo = null;
  if (b.shape !== 'round') {
    const cd = b.cx * W.jc + b.sy * W.js, sd = -b.cx * W.js + b.sy * W.jc; al = (a - ba) * cd + (x - bx) * sd; fw = [cd, sd]; if (b.shape === 'skid') Rh *= al < 0 ? 1.9 * P.skid.narrow : P.skid.narrow; const cr = -(a - ba) * sd + (x - bx) * cd;
    if (al > 0 && al < b.len) {                                                                     // beside a long blow: cracks straight out from it
      const g = cr < 0 ? -1 : 1, r = Math.abs(cr), Sb = L * (b.type === 'body' ? P.body.short : 1.15), sg = s + (g > 0 ? 3 : 5), A = (k) => Sb * (k + 0.5 * (h1(sg, k) - 0.5)), B = (k) => A(k) + (h1(sg + 1, k) - 0.5) * 0.3 * Math.min(r, 1.4 * Sb);
      i = Math.floor(al / Sb); let p0 = B(i), p1; if (al < p0) { i--; p1 = p0; p0 = B(i); } else { p1 = B(i + 1); if (al >= p1) { i++; p0 = p1; p1 = B(i + 1); } }
      const l0 = Math.max(0, p0), l1 = Math.min(b.len, p1), a0 = Math.max(0, A(i)), a1 = Math.min(b.len, A(i + 1)), am = (a0 + a1) / 2; side = g; half = (a1 - a0) / 2; /* am: the plate's own middle, the same for every point of it */ m = n = [-sd * g, cd * g]; oa = ba + cd * am; ox = bx + sd * am; lo = [cd, sd];
      e = (pa, px) => { const w = (pa - ba) * cd + (px - bx) * sd; return Math.min(w - l0, l1 - w); };
    } else if (al >= b.len) { oa += cd * b.len; ox += sd * b.len; side = 2; }
  }
  const pa = a - oa, px = x - ox, c = L * L / (4 * Rh);
  if (!m) {                                                                                         // round a point: a fan
    const N = Math.max(PL.minRays, Math.round(6.283 * Rh / (L * PL.wide) * (1 + 0.25 * (W.climate.cold || 0)))), sum = Math.abs(pa) + Math.abs(px) || 1;   // cold asphalt is brittle: more rays
    const t = (px >= 0 ? (pa >= 0 ? px / sum : 1 - pa / sum) : (pa < 0 ? 2 - px / sum : 3 + pa / sum)) * N / 4, B = (k) => k + PL.jitterRay * (h1(s + 11, ((k % N) + N) % N) - 0.5);
    i = Math.floor(t); let t0 = B(i), t1; if (t < t0) { i--; t1 = t0; t0 = B(i); } else { t1 = B(i + 1); if (t >= t1) { i++; t0 = t1; t1 = B(i + 1); } }
    const r0 = ray(t0, N), r1 = ray(t1, N); i = ((i % N) + N) % N; let mx = r0[0] + r1[0], my = r0[1] + r1[1]; const l = Math.sqrt(mx * mx + my * my) || 1; m = [mx / l, my / l];
    const nx = m[0] * Math.abs(m[0]), ny = m[1] * Math.abs(m[1]), k = Math.sqrt(nx * nx + ny * ny); n = [nx / k, ny / k];                             // the cross crack leans toward straight across the road, or straight along it
    e = (qa, qx) => { const y = qa - oa, z = qx - ox; return Math.min(r0[0] * z - r0[1] * y, r1[1] * y - r1[0] * z); };
    half = null;
  }
  const nm = n[0] * m[0] + n[1] * m[1], r = Math.max(0, (pa * n[0] + px * n[1]) / nm), R = cell1(lo ? r / L : Math.sqrt(r / c), 1, PL.jitterRing, s + 17 + i * 13 + side * 7919), k0 = Math.max(0, R[0] === 0 && lo ? 0 : R[1]), r0 = lo ? L * k0 : c * k0 * k0, r1 = lo ? L * R[2] : c * R[2] * R[2], rm = (r0 + r1) / 2;
  return { b, m, n, fw, oa, ox, r, r0, r1, rm, ca: oa + m[0] * rm, cx: ox + m[1] * rm, L, al, along: lo, half, far: side === 2, side: (qa, qx) => e(qa, qx), ring: (qa, qx) => { const d = ((qa - oa) * n[0] + (qx - ox) * n[1]) / nm; return [d - r0, r1 - d]; }, i, k: R[0], id: Math.floor(h3(s + side * 57, i, R[0], 1) * 1e9) };
}
// What one blow does to the road at a point: { drop, da, dx: how far the plate has slid there, open: 1 in one of its cracks, gone, p }
function road(W, b, a, x, dg) {
  const p = plate(W, b, a, x), rnd = (k) => h2(W.seed + 131, p.id, k), at = (r) => cutOf(W, b, p.oa + p.m[0] * r, p.ox + p.m[1] * r), boost = b.type === 'stomp' ? PL.stompBoost : 1, skid = b.shape === 'skid';
  const c0 = at(p.r0) * boost, c1 = at(p.r1) * boost, mid = (c0 + c1) / 2, ta = a - p.ca, tx = x - p.cx, w = p.m[0] * tx - p.m[1] * ta, t = clamp((p.r - p.r0) / (p.r1 - p.r0 || 1), 0, 1);   // w: sideways from the plate's middle line
  const move = (z, y, f, o) => { const l = Math.sqrt(1 + o * o), qa = ta + p.m[0] * z + p.m[1] * y - f * (p.fw ? p.fw[0] : 0), qx = tx + p.m[1] * z - p.m[0] * y - f * (p.fw ? p.fw[1] : 0); return [ta - (qa + o * qx) / l, tx - (qx - o * qa) / l]; };   // a stiff move, the same for the whole plate: z toward the hole, y sideways, f the way the body went, o a turn
  let drop = 0, da = 0, dx = 0, open = 0, lift = 0;
  if (c0 > 0.4) {
    drop = PL.stiff * (c0 + (c1 - c0) * t) + PL.step * mid * rnd(1) + (rnd(2) - 0.5) * 2 * PL.roll * w * smooth(mid / 12);
    if (b.type === 'body' && p.along) drop += P.body.shingle * smooth(mid / 10) * (p.half + ta * p.along[0] + tx * p.along[1]);
    drop = Math.max(0, drop);
    const g = smooth(mid / SL.full) * Math.min(1, p.L / 90); [da, dx] = move((skid ? 0.3 : 1) * SL.in * g * (0.4 + 0.6 * rnd(3)), SL.side * g * (rnd(4) * 2 - 1), skid ? P.skid.push * g * (0.5 + 0.5 * rnd(3)) : 0, SL.turn * g * (rnd(5) * 2 - 1));
  }
  const q = p.r / b.R, W0 = P.cracks.half * clamp(p.L / 90, 0.6, 1.3), near = (sa, sx) => { const e = p.side(sa, sx), g = p.ring(sa, sx); return Math.min(e, g[0], g[1]) < W0; };
  if (c0 > 0.4) { if (near(a - da, x - dx)) open = 1; }
  else if (p.along ? cutOf(W, b, p.oa, p.ox) > 0.5 : true) { const end = 1 + P.cracks.reach * h2(W.seed + 137, b.n * 64 + (p.along ? 9 : 1), p.i), f = (1 - (Math.max(q, 0.9) - 0.9) / (end - 0.9)) * (p.far && b.type === 'body' ? 0.5 * Math.min(1, q * 2) : 1); if (f > 0 && p.side(a, x) < Math.max(p.r > 25 ? 1.1 : 0, W0 * f)) open = 1; }   // past the lip only the rays run on, each to its own length
  // the raised edge: the plate is tipped up, its end toward the hole highest, so each stands a step above the next one out. Along a skid its front edge rides up as well, like a dropped card
  const e0 = riseAt(W, b, p.oa + p.m[0] * p.r0, p.ox + p.m[1] * p.r0), e1 = riseAt(W, b, p.oa + p.m[0] * p.r1, p.ox + p.m[1] * p.r1), up = Math.max(e0, e1);
  if (up > P.edge.from) {
    const k = calm(W, b, p.ca, p.cx, p.L * 0.9), f = smooth(k * up / 14), l = 0.8 + 0.4 * rnd(7);
    if (k > 0) {
      if (dg.may(b)) lift = k * Math.max(0, l * (e0 * P.edge.near * (1 - t) + e1 * (c0 > 0.4 ? 1 : P.edge.far) * t) + (skid ? P.skid.card * Math.min(1, up / 16) * ((ta * p.fw[0] + tx * p.fw[1]) + p.L * 0.5) * (0.4 + 0.6 * rnd(8)) : P.edge.roll * Math.min(1, up / 16) * w * (rnd(8) * 2 - 1)));
      const [ma, mx] = move(c0 > 0.4 ? 0 : -P.edge.out * f, 0, skid ? P.skid.push * f * (0.4 + 0.6 * rnd(3)) : 0, c0 > 0.4 ? 0 : SL.turn * f * (rnd(5) * 2 - 1));
      if (dg.n === 0 && k * up > P.edge.from && near(a - da - ma, x - dx - mx)) open = 1;                 // only on ground no blow has dug
      da += ma; dx += mx;
    }
  }
  const gone = cutAt(W, p.ca, p.cx) > PL.goneCut * (1 + PL.goneVary * (rnd(6) - 0.5));
  return { drop, lift, da, dx, open, gone, p, rnd, c0, c1 };
}

// ---- a block of the place: paving stones and kerb lengths. Whole, always.
function stone(W, a, x) {
  const r = Math.abs(x), s = x < 0 ? 1 : 0; let i, j, ca, cx, la, lx;
  if (r >= K2) {                                                                                     // the plots behind the pavement: some are paved with big concrete slabs, the rest is grass
    const Q = S.yard; i = Math.floor(a / Q); j = Math.floor((r - K2) / Q); if (j >= S.yardRows || h3(W.seed + 147, Math.floor(i / 7), Math.floor(j / 4), s) > S.yardShare) return null;
    ca = (i + 0.5) * Q; cx = K2 + (j + 0.5) * Q; return { ca, cx: x < 0 ? -cx : cx, la: Q / 2, lx: Q / 2, kerb: false, yard: true, T: Y.yardT, id: Math.floor(h3(W.seed + 149, i, j, 7 + s) * 1e9) };
  }
  if (r < K1) { const c = cell1(a, S.kerbLen, 0.2, W.seed + 141 + s); i = c[0]; j = 90 + s; ca = (c[1] + c[2]) / 2; la = (c[2] - c[1]) / 2; cx = (S.half + K1) / 2; lx = S.kerbW / 2; }
  else { const n = Math.floor((r - K1) / S.stone), o = (n & 1) * S.stone / 2; i = Math.floor((a + o) / S.stone); j = n * 2 + s; ca = (i + 0.5) * S.stone - o; cx = K1 + (n + 0.5) * S.stone; la = lx = S.stone / 2; }
  return { ca, cx: x < 0 ? -cx : cx, la, lx, kerb: r < K1, T: r < K1 ? 20 : Y.stoneT, id: Math.floor(h2(W.seed + 149, i, j) * 1e9) };
}
function laid(W, c, a, x, dg) {                                                                        // where the stone at (a, x) sits now
  const rnd = (k) => h2(W.seed + 151, c.id, k), ta = a - c.ca, tx = x - c.cx; let drop = 0, lift = 0, open = 0, best = 0, side = 1, fwd = 0;
  for (const b of W.records) {
    if (b.hot) continue;
    const f = W.inBlow(b, U(W, c.ca, c.cx), V(W, c.ca, c.cx)), e = f.q < 3 ? riseAt(W, b, c.ca, c.cx) : 0, half = Math.min(c.la, 60), kc = e > P.edge.from ? calm(W, b, c.ca, c.cx, 1.5 * Math.max(c.la, c.lx)) : 0;
    let sa = 0, sx = 0;
    if (kc > 0) {                                                                                    // tipped up by the raised edge: the side toward the hole up; along a skid the front edge as well
      let oa = c.ca - alongOf(W, b.u, b.v), ox = c.cx - acrossOf(W, b.u, b.v), fa = 0, fx = 0, yaw = 0; const rn = (n) => h3(W.seed + 157, c.id, b.n, n), up = Math.min(1, kc * e / 15), tp = Math.min(e, 22) * clamp((2 - f.q) / 0.8, 0, 1);
      if (b.shape === 'skid') { fa = b.cx * W.jc + b.sy * W.js; fx = -b.cx * W.js + b.sy * W.jc; const g = f.across < 0 ? -1 : 1; if (f.past > 0.3) { oa = fa; ox = fx; } else { oa = -fx * g; ox = fa * g; yaw = g * P.skid.swing * up * (0.3 + 0.7 * rn(7)) * (c.kerb ? 0.3 : 1); } }
      const l = Math.sqrt(oa * oa + ox * ox) || 1; oa /= l; ox /= l; const out = (ta * oa + tx * ox) / half, frw = (ta * fa + tx * fx) / half;
      if (dg.may(b)) lift += kc * Math.max(0, e * (0.8 + 0.4 * rn(1)) - ST.tip * tp * out * (0.4 + 0.6 * rn(2)) + ST.card * tp * frw * (0.4 + 0.6 * rn(3)) + ST.roll * up * 20 * (rn(4) - 0.5) * (ta * ox - tx * oa) / half);
      sa = up * (ST.shift * oa * rn(5) + P.skid.push * 0.6 * fa * rn(6)); sx = up * (ST.shift * ox * rn(5) + P.skid.push * 0.6 * fx * rn(6)); if (kc * e > best) { best = kc * e; side = ox < 0 ? -1 : 1; fwd = fa; }
      if (dg.n === 0 && (Math.abs(ta - sa + yaw * tx) > c.la - ST.joint - 1.5 * up || Math.abs(tx - sx - yaw * ta) > c.lx - (c.kerb ? 0.5 : ST.joint + 1.5 * up))) open = 1;   // yaw: beside a skid the front ends swing outward, so the stones point the way the body went
    }
    if (f.q >= ST.shake) continue;
    const s = smooth((ST.shake - f.q) / (ST.shake - 0.6)) * clamp(b.D / 14, 0.5, 1), d = cutOf(W, b, c.ca, c.cx), h = 20;
    const ga = (cutOf(W, b, c.ca + h, c.cx) - cutOf(W, b, c.ca - h, c.cx)) / (2 * h), gx = (cutOf(W, b, c.ca, c.cx + h) - cutOf(W, b, c.ca, c.cx - h)) / (2 * h), k = (n) => (h3(W.seed + 153, c.id, b.n, n) * 2 - 1) * s;
    drop += Math.max(0, d * (0.75 + 0.35 * rnd(1)) + ST.settle * s * (0.4 + rnd(2)) + (ga + ST.tilt * k(1)) * ta + (gx + ST.tilt * k(2)) * tx);
    const o = ST.turn * k(3) * (c.kerb ? 0.25 : c.yard ? 0.5 : 1), ma = ST.shift * k(4), mx = ST.shift * k(5) * (c.kerb ? 0.4 : 1), pa = ta - ma + o * tx, px = tx - mx - o * ta, j = ST.joint + 1.2 * s;
    if (Math.abs(pa) > c.la - j || Math.abs(px) > c.lx - (c.kerb ? 0.5 : j)) open = 1;
  }
  return { drop, lift, open, rnd, best, side, fwd, out: c.kerb && best > P.kerb.from && rnd(7) < P.kerb.share, gone: cutAt(W, c.ca, c.cx) - hotAt(W, c.ca, c.cx) > ST.goneCut * (1 + ST.goneVary * (rnd(6) - 0.5)) };
}
const hotAt = (W, a, x) => { let d = 0; for (const b of W.records) if (b.hot) d += cutOf(W, b, a, x); return d; };

// ---- under the skin
function concrete(W, a, x) {                                                                       // the old road under the new one, in blocks: null where there is none
  if (Math.abs(x) > S.half - 14 || Math.abs(x - PIPES[0].at) < PIPES[0].r + 9 || Math.abs(x - PIPES[1].at) < PIPES[1].r + 9) return null; const run = cell1(a, Y.concRun, 0.5, W.seed + 161); if (h1(W.seed + 163, run[0]) > Y.concShare) return null;
  const j = Math.floor(x / Y.concBlock + 0.5), c = cell1(a + j * 37, Y.concBlock, 0.4, W.seed + 167 + j); return { ca: (c[1] + c[2]) / 2 - j * 37, cx: j * Y.concBlock, e: Math.min(a + j * 37 - c[1], c[2] - a - j * 37) };
}
const cTop = Y.asphalt + Y.base, cBot = cTop + Y.concrete;
// Soil comes away in lumps: part of the cut is read at the middle of the lump, so a lump's top drops as one and its edges stand as small steps.
function lump1(W, a, x, size) {
  const p = 0.8 * a + 0.6 * x, q = 0.8 * x - 0.6 * a, B = cell1(q, size, 0.7, W.seed + 173), sh = B[0] * 0.37 * size, A = cell1(p + sh, size * 1.3, 0.7, W.seed + 179 + B[0] * 7), pm = (A[1] + A[2]) / 2 - sh, qm = (B[1] + B[2]) / 2;
  return { a: 0.8 * pm - 0.6 * qm, x: 0.6 * pm + 0.8 * qm, i: A[0], j: B[0], half: (A[2] - A[1] + B[2] - B[1]) / 4, e: Math.min(p + sh - A[1], A[2] - p - sh, q - B[1], B[2] - q) };
}
function lumped(W, a, x, cut) { const c = lump1(W, a, x, P.soil.size); return cut * (1 - P.soil.share) + P.soil.share * cutAt(W, c.a, c.x) * (0.8 + 0.4 * h2(W.seed + 183, c.i, c.j)); }
// Grass thrown up round a hole: sods that tip as one, the side toward the hole up, with bare earth where they tore. Only on ground no blow has dug.
function sod(W, a, x) {
  const c = lump1(W, a, x, P.soil.sod), r = W.rise(U(W, c.a, c.x), V(W, c.a, c.x), c.half), k = h2(W.seed + 185, c.i, c.j); if (r.L < P.edge.from || (!r.heap && h2(W.seed + 187, c.i, c.j) > (P.soil.reach - r.q) * 1.6)) return null;   // the nearer the hole, the more of them have come loose
  const ox = -r.x * W.js + r.y * W.jc, oa = r.x * W.jc + r.y * W.js, f = ((a - c.a) * oa + (x - c.x) * ox) / c.half;
  return { z: r.L * (0.75 + 0.4 * k) - Math.min(r.L, 24) * P.soil.tip * f * (0.4 + 0.6 * k), bare: r.heap || c.e < 2.5 || f < -1 + 0.5 * k };
}
// How far down the ground is once the skin over it has gone.
function under(W, a, x, cut, cold, T) {
  const r = Math.abs(x); if (cold > 1) cut = Math.max(cut, lumped(W, a, x, cut)); let d = cut + (T + PL.margin) * Math.min(1, cold / 8) * (1 - smooth(cut / PL.fade));   // the skin's own thickness comes off too; deep down that step has been smeared out
  if (r < S.half && d > Y.asphalt) { const c = concrete(W, a, x); if (c) { const dc = cutAt(W, c.ca, c.cx) + Y.asphalt; if (dc > (cTop + cBot) / 2) d = Math.max(d, cBot); else d = Math.min(d, cTop); } }
  return d;
}
export function matAt(W, u, v, z) {
  const a = alongOf(W, u, v), x = acrossOf(W, u, v), r = Math.abs(x), raw = W.raw(u, v), d = W.H0(u, v) - z, s = skin(W, u, v, a, x), T = s ? s.T : 0;
  if (s && !s.gone && z > s.floor) return z > s.top - T ? s.col : z < s.floor + 1 ? MAT.base : VOID;
  for (let i = 0; i < 4; i++) { const p = PIPES[i], px = x - p.at, pz = raw - z - p.deep; if (i !== 2) { const l = Math.sqrt(px * px + pz * pz); if (l < p.r) return l < p.r - p.wall ? (i === 0 || (i === 3 && pz > p.r * 0.4) ? WATER : INSIDE) : PIPE[i]; if (i === 3) continue; } else if (Math.abs(px) < p.r && Math.abs(pz) < p.r * 0.8) { const qx = Math.abs(Math.abs(px) - 7), qz = Math.abs(Math.abs(pz) - 5.5); return qx * qx + qz * qz < 11 ? INSIDE : PIPE[2]; } if (Math.abs(px) < p.r + 9 && pz < p.r + 5 && d > cTop) return pz > -p.r - 8 ? BEDDING : shade(FILL, 0.86); }
  if (r < S.half) { if (d < Y.asphalt) return MAT.asphalt; if (d < cTop) return MAT.base; if (d < cBot && concrete(W, a, x)) return MAT.concrete; }
  else if (r < K1) { if (d < 20) return KERB; if (d < 30) return MAT.concrete; }
  else if (s) { if (d < T) return MAT.paving; if (d < T + Y.sand) return BEDDING; }
  else if (d < 7) return MAT.turf;
  const e = raw - z + 10 * noise2(u, v, 210, W.seed + 171);   // from the old ground: the layers under a raised edge have not moved
  return e < Y.fill ? FILL : e < Y.clay ? MAT.subsoil : MAT.rockDeep;
}
// Paint: where it was laid, in the street's frame.
function painted(a, x) {
  const q = P.paint, r = Math.abs(x), t = a - Math.floor(a / (q.dash + q.gap)) * (q.dash + q.gap);
  return (r < q.lineHalf && t < q.dash) || Math.abs(r - q.edgeAt) < q.edgeHalf;
}
// The skin (road, kerb, pavement) at a place: how far it has sunk, whether it is still there, what it shows.
function skin(W, u, v, a, x) {
  const r = Math.abs(x), st = r < S.half ? null : stone(W, a, x); if (r >= S.half && !st) return null;   // plain ground has no skin
  const T = st ? st.T : Y.asphalt, cut = W.cut(u, v), hot = hotAt(W, a, x), cold = cut - hot, dg = dug(W, u, v), raw = W.raw(u, v); let drop = 0, lift = 0, f = null, open = 0, gone = false, sa = a, sx = x, plates = [], col;
  if (r < S.half) {
    for (const b of W.records) { if (b.hot || W.inBlow(b, u, v).q > 2.3) continue; const f = road(W, b, a, x, dg); drop += f.drop; lift += f.lift; sa -= f.da; sx -= f.dx; if (f.open) open = 1; if (f.gone) gone = true; plates.push(f); }
    col = MAT.asphalt;
  } else { f = laid(W, st, a, x, dg); drop = f.drop; lift = f.lift; open = f.open; gone = f.gone; col = shade(st.kerb ? KERB : st.yard ? YARD : MAT.paving, 0.88 + 0.17 * f.rnd(9)); }
  drop = Math.min(drop, PL.cap); if (hot > T * 0.8) gone = true;
  // three heights: the top of the skin, its underside, and the ground under it. Taking the skin away can only leave the ground at or under the skin's own underside
  const top = raw + lift - drop, floor = Math.min(raw + W.rise(u, v).L - under(W, a, x, cut, cold, T), top - T);
  return { T, top: Math.max(top - hot, floor), floor, lift, f, open, gone, col, sa, sx, plates, st, hot, cold, cut };
}
export function breakAt(W, u, v) {
  const a = alongOf(W, u, v), x = acrossOf(W, u, v), r = Math.abs(x), s = skin(W, u, v, a, x), near = W.near(u, v);
  let h, mat = null, crack = 0, pc = null, crackMat;
  const put = (z, m, T = 0) => { if (z > h + 0.5 && (!pc || z > pc.z)) pc = { z, m, T }; };
  if (!s) { const c = W.cut(u, v), d = Math.max(c, lumped(W, a, x, c) - 6), t = c > 0 ? null : sod(W, a, x); h = t ? W.raw(u, v) + t.z - Math.max(0, d) : W.H0(u, v) - d; mat = d < 7 ? ((t ? t.bare : c > 0 && c + 9 * noise2(u, v, 34, W.seed + 189) > 0.5) ? FILL : MAT.turf) : null; }   // the grass is torn right at the lip
  else {
    if (s.gone) h = s.floor;
    else if (s.f && s.f.out && s.cut <= 0) { h = Math.min(s.top, Math.max(s.top - 19, s.floor)); mat = MAT.base; }   // a kerb length knocked out of its bed
    else if (s.open) { h = Math.min(s.top, Math.max(s.top - P.cracks.depth, s.floor)); crack = 1; crackMat = MAT.base; }
    else { h = s.top; mat = r < S.half ? (painted(s.sa, s.sx) ? MAT.paint : MAT.asphalt) : s.col; }
    if (s.gone && s.cold > 1) fallen(W, s, a, x, put);
  }
  if (near && near.b.shape === 'skid') {
    const up = s && s.cut <= 0 && near.past > 0.3 ? W.rise(u, v) : null;
    if (up && up.heap && up.L > 5) { h = W.raw(u, v) + up.L * 0.8 + 5 * noise2(u, v, 26, W.seed + 229); const n = noise2(u, v, 21, W.seed + 231); mat = n > 0.35 ? MAT.base : n < -0.45 ? MAT.concrete : FILL; crack = 0; pc = null; }   // the heap it stopped against is broken stuff, not paving
    if ((!s || s.gone) && W.cut(u, v) > 2 && scrapeOf(near.b, near, W.seed)) mat = SCRAPE;
  }
  knocked(W, a, x, h, put); thrown(W, u, v, h, put, near); for (const b of W.records) if (b.shape === 'skid') stack(W, b, u, v, put); else if (b.type === 'body' && r < S.half) pile(W, b, u, v, h, put);
  return finish(W, u, v, a, x, h, mat, crack, crackMat, () => pc, put);
}
// What the skin at a street place looks like: for slabs that were carried away from there.
const skinCol = (a, x) => { const r = Math.abs(x); return r < S.half ? (painted(a, x) ? MAT.paint : MAT.asphalt) : r < K1 ? KERB : r < K2 ? MAT.paving : YARD; };
// Kerb lengths knocked out of their bed lie on the pavement or the road beside it, on the side away from the blow, still whole.
function knocked(W, a, x, h, put) {
  const r = Math.abs(x), m = S.half + S.kerbW / 2; if (Math.abs(r - m) > 55) return;
  const c = stone(W, a, x < 0 ? -m : m), u = U(W, c.ca, c.cx), v = V(W, c.ca, c.cx), f = laid(W, c, c.ca, c.cx, dug(W, u, v)); if (!f.out || f.gone) return;
  const rn = (k) => h2(W.seed + 233, c.id, k), o = (0.12 + 0.3 * rn(1)) * (f.fwd ? Math.sign(f.fwd) * f.side : rn(2) < 0.5 ? -1 : 1), l = Math.sqrt(1 + o * o), ta = a - c.ca, tx = x - c.cx - f.side * (12 + 22 * rn(3)), qa = (ta + o * tx) / l, qx = (tx - o * ta) / l;
  if (Math.abs(qa) < c.la * 0.8 && Math.abs(qx) < S.kerbW / 2) put(W.raw(u, v) + f.lift + 11 + 0.16 * qa * (rn(4) - 0.3) + 0.3 * qx, KERB, 15);
}
// Where a skid stops: the slabs it tore up stand against each other in its heap, each one's front edge up on the next, like a pushed pack of cards. A slab keeps the paint of the place it came from.
function stack(W, b, u, v, put) {
  const f = W.inBlow(b, u, v), K = P.stack; if (f.past === undefined || f.past < 0.2 || f.past > 2.2 || Math.abs(f.across) > 1.4) return;
  const G = K.size * Math.sqrt(b.R / 139), e = f.past * b.R, c = f.across * b.R, j = Math.floor(c / G), sh = h2(W.seed + 235, b.n, j) * G * 0.7, i0 = Math.floor((e + sh) / (G * K.step));
  for (let i = i0; i > i0 - 3; i--) {
    const rn = (k) => h3(W.seed + 237 + b.n, i, j, k), ea = (i + 0.5) * G * K.step - sh, cc = (j + 0.5 + 0.55 * (rn(1) - 0.5) + (i & 1 ? 0.22 : -0.22)) * G; if (rn(2) > K.share) continue;
    const o = (rn(3) - 0.5) * K.turn, l = Math.sqrt(1 + o * o), ta = e - ea, tc = c - cc, qa = (ta + o * tc) / l, qc = (tc - o * ta) / l, hl = G * (0.42 + 0.16 * rn(4)), hw = G * (0.36 + 0.12 * rn(5));
    if (Math.abs(qa) > hl || Math.abs(qc) > hw || Math.abs(qa) / hl + Math.abs(qc) / hw > 1.85) continue;
    const al = b.len + ea, uc = b.u + b.cx * al - b.sy * cc, vc = b.v + b.sy * al + b.cx * cc, L = W.rise(uc, vc).L; if (L < 7) continue;
    const spin = rn(8) < 0.5, along = b.len - (0.4 + 2.6 * rn(6)) * b.R + (spin ? qc : qa), src = (rn(9) * 2 - 1) * 0.75 * b.R + (spin ? -qa : qc), us = b.u + b.cx * along - b.sy * src, vs = b.v + b.sy * along + b.cx * src;   // it came from this far back along the strip
    put(W.raw(uc, vc) + L * 0.72 + 8 + (qa + hl) * (K.lean + 0.45 * rn(7)), skinCol(alongOf(W, us, vs), acrossOf(W, us, vs)), Y.asphalt);
  }
}
// Plates and stones that dropped into the hole: they lie in their own cell, turned and tipped, and a plate keeps its bit of paint.
function fallen(W, s, a, x, put) {
  const D = P.loose, lie = (ca, cx, inside, id, T, col, share, turn) => {
    const rnd = (k) => h2(W.seed + 181, id, k); const c0 = cutAt(W, ca, cx); if (rnd(1) > share * Math.min(1, D.deep / c0)) return;                             // the deeper the hole there, the fewer are left whole
    const o = (rnd(2) * 2 - 1) * D.turn * turn, l = Math.sqrt(1 + o * o), c = 1 / l, n = o / l, ta = a - ca, tx = x - cx, k = 1 / D.shrink, qa = (ta * c + tx * n), qx = (-ta * n + tx * c);
    if (!inside(ca + qa * k, cx + qx * k)) return;
    const ga = (rnd(3) - 0.5) * D.tip + (c0 - cutAt(W, ca + 25, cx)) / 25, gx = (rnd(4) - 0.5) * D.tip + (c0 - cutAt(W, ca, cx + 25)) / 25;   // it lies on the slope, a little tipped
    put(groundAt(W, ca, cx, T) + T * 0.8 + ga * ta + gx * tx, col(ca + qa, cx + qx), T);
  };
  if (s.st) lie(s.st.ca, s.st.cx, (pa, px) => Math.abs(pa - s.st.ca) < s.st.la - 1 && Math.abs(px - s.st.cx) < s.st.lx - 1, s.st.id, s.T, () => s.col, D.stone, s.st.kerb ? 0.08 : 1);
  for (const f of s.plates) if (f.gone) { const p = f.p; lie(p.ca, p.cx, (pa, px) => { const g = p.ring(pa, px); return p.side(pa, px) > 2 && g[0] > 2 && g[1] > 2; }, p.id, Y.asphalt, (pa, px) => (painted(pa, px) ? MAT.paint : MAT.asphalt), D.plate, 0.6); }
}
// Lumps thrown out over the street: at most one in each cell of a grid, from the same direction inside the hole, fewer further out. Past a skid's end they are slabs that flew on ahead, smaller the farther.
function thrown(W, u, v, h, put, near) { lump(W, u, v, h, put, near, 1); if (near && near.b.shape === 'skid') lump(W, u, v, h, put, near, 0.55); }
function lump(W, u, v, h, put, near, fine) {
  const D = P.loose; if (!near || near.b.hot || near.b.D < 12) return; const b = near.b, skid = b.shape === 'skid'; if (near.q > (skid ? 4.4 : D.far) || near.q < 0.6) return;
  const G = skid ? fine * P.skid.grid * Math.sqrt(b.R / 139) : D.grid * clamp(b.R / 480, 0.45, 1.5), i = Math.floor(u / G), j = Math.floor(v / G), rnd = (k) => h3(W.seed + 211 + b.n * 17 + (fine < 1 ? 5000 : 0), i, j, k), cu = (i + 0.3 + 0.4 * rnd(1)) * G, cv = (j + 0.3 + 0.4 * rnd(2)) * G, f = W.inBlow(b, cu, cv), q = f.q, lo = skid ? looseOf(f) : null;
  if (skid ? !lo || q < 0.85 || (f.past > 0.3 && f.past < 1.7 && Math.abs(f.across) < 1.3) || rnd(3) > lo.share * (f.past > 0.3 ? P.skid.loose : P.skid.beside) : q < 0.8 || rnd(3) > D.farShare / (q * q * q)) return;
  let ca = 1, sa = 0; const o = rnd(4) * 2 - 1; if (skid) { ca = b.cx; sa = b.sy; }                    // slabs from a skid lie roughly the way they flew
  const k = skid ? 0.6 * o : o, l = Math.sqrt(1 + k * k), du = u - cu, dv = v - cv, x0 = du * ca + dv * sa, y0 = dv * ca - du * sa, x = (x0 + y0 * k) / l, y = (y0 - x0 * k) / l, L = G * (skid ? (0.32 + 0.14 * rnd(5)) * lo.size : 0.13 + 0.12 * rnd(5)), w = L * (0.55 + 0.4 * rnd(6)); if (Math.abs(x) > L || Math.abs(y) > w || Math.abs(x) / L + Math.abs(y) / w > 1.65) return;
  let us, vs; if (skid) { const back = Math.min(f.a, b.len) * (0.55 + 0.4 * rnd(8)) + x, c = f.across * b.R * 0.4 + y; us = b.u + b.cx * back - b.sy * c; vs = b.v + b.sy * back + b.cx * c; } else { us = b.u + (cu - b.u) * 0.7 / q; vs = b.v + (cv - b.v) * 0.7 / q; }
  const xs = acrossOf(W, us, vs); put(h + (skid ? 8 : 9) + Math.max(0, (x + L) * (rnd(7) - (skid ? 0.2 : 0.4)) * 0.6), stoneOrRoad(W, alongOf(W, us, vs), xs, skid), skid ? 11 : 0);
}
const stoneOrRoad = (W, a, x, paint) => (Math.abs(x) < S.half ? (paint && painted(a, x) ? MAT.paint : MAT.asphalt) : stone(W, a, x) ? MAT.paving : FILL);
// Where a thrown body stops: the plates it pushed in front of it stand up against each other, leaning the way it went.
function pile(W, b, u, v, h, put) {
  const x = u - b.u, y = v - b.v, al = x * b.cx + y * b.sy - b.len, cr = -x * b.sy + y * b.cx, G = P.body.pileSize, R = b.R * P.body.pile; if (al < -0.7 * R || al > R || Math.abs(cr) > R) return;
  const j = Math.floor(cr / G), sh = h2(W.seed + 221, b.n, j) * G * 0.6, i = Math.floor((al + sh) / (G * 0.62)), rnd = (k) => h3(W.seed + 223 + b.n, i, j, k), ca = (i + 0.5) * G * 0.62 - sh, cc = (j + 0.5) * G, e = Math.sqrt(ca * ca + cc * cc) / R;
  if (rnd(1) > 1.25 - e * e) return; const o = (rnd(2) - 0.5) * 0.5, ta = al - ca, tc = cr - cc, qa = ta + o * tc, qc = tc - o * ta; if (Math.abs(qa) > G * 0.29 || Math.abs(qc) > G * (0.3 + 0.14 * rnd(3))) return;
  put(h + 7 + (qa + G * 0.29) * (0.5 + 0.6 * rnd(4)) * (1.1 - 0.5 * e), MAT.asphalt);
}
const groundAt = (W, a, x, T) => { const u = U(W, a, x), v = V(W, a, x), c = W.cut(u, v); return W.H0(u, v) - under(W, a, x, c, c - hotAt(W, a, x), T); };
const tear = (W, a, x) => { let d = 0; for (const b of W.records) d += cutOf(W, b, a, x) * (b.type === 'trench' || b.shape === 'skid' ? P.pipes.drag : 1); return d; };   // a dragged trench hooks the pipes and pulls them apart sooner than its depth alone would
function finish(W, u, v, a, x, h, mat, crack, crackMat, pc, put) {
  const H = W.raw(u, v);
  // the pipes: each one stands until the ground under it is gone, reaches a little way out into the hole, and ends in a jagged break
  for (let i = 0; i < 4; i++) {
    const p = PIPES[i], px = x - p.at; if (Math.abs(px) >= p.r + 2 || H - h < p.deep - p.r) continue;
    const jag = P.pipes.jag * (h2(W.seed + 191, i, Math.floor(px / p.r * 3)) - 0.5) * (i === 3 ? 2 : 1), c = tear(W, a, p.at), c2 = tear(W, a + jag, p.at), lim = p.deep + p.r * 0.4 + P.pipes.over, w = i !== 2 ? Math.sqrt(Math.max(0, p.r * p.r - px * px)) : p.r * 0.8;
    if (Math.max(c, c2) < lim && Math.abs(px) < p.r) { h = Math.max(h, H - p.deep); put(H - p.deep + w, PIPE[i]); }   // it still lies on its bed of packed sand, which the pipe has sheltered
    else if (i !== 2 && Math.max(c, c2) < lim + 6 + p.r * 0.3 && Math.abs(px) < p.r) put(H - p.deep - w * 0.6, Math.abs(px) > p.r - p.wall ? PIPE[i] : INSIDE);   // the last bit: the top half is torn off and you look into the pipe
  }
  // a beam: black melted asphalt runs over the lip and down the wall; paint is gone where it touched
  for (const b of W.records) if (b.hot) {
    const f = W.inBlow(b, u, v), al = f.along * b.len, i = Math.floor(al / P.melt.drip), t = 2 * (al / P.melt.drip - i) - 1; if (f.q > P.melt.edge + P.melt.wave) continue;
    const out = P.melt.edge + P.melt.wave * noise2(u, v, 46, W.seed + 193), run = 0.93 - P.melt.run * h2(W.seed + 197, b.n * 2 + ((v - b.v) * b.cx - (u - b.u) * b.sy > 0 ? 1 : 0), i) * (1 - t * t);   // drips, each to its own length, with a round end
    if (Math.abs(x) < S.half + 4 ? f.q < out && f.q > run : f.q < out && f.q > 0.9) { mat = TAR; if (crack) crackMat = TAR; }
    else if (f.q < 0.32 + 0.12 * noise2(u, v, 60, W.seed + 203)) mat = noise2(u, v, 17, W.seed + 199) > 0.35 ? MAT.hot : MAT.glass;
  }
  // water from a broken main
  let wet = null; const m = P.pipes.main;
  for (const b of W.records) if (!b.hot && b.D > 30) {
    const g = W.inBlow(b, u, v), q = g.q; if (q > 0.62) continue; const low = b.shape === 'skid' ? 1.2 * b.R : 0, lu = b.u + b.cx * low, lv = b.v + b.sy * low, ba = alongOf(W, lu, lv); if (cutAt(W, ba, m.at) < m.deep) continue;
    let l = groundAt(W, ba, acrossOf(W, lu, lv), 0) + b.D * (P.water.fill + P.water.wet * (W.climate.wet || 0)) * (low ? P.water.skid : 1);   // a skid is deepest a little way in: there is only a trickle, or it would hide the scrape lines
    if (b.shape === 'round') for (let k = 0; k < 4; k++) { const e = 0.6 * b.R, uu = b.u + (k === 0 ? e : k === 1 ? -e : 0), vv = b.v + (k === 2 ? e : k === 3 ? -e : 0); l = Math.min(l, W.H0(uu, vv) - W.cut(uu, vv)); }   // it runs out over the lowest side
    if (l > h && (wet === null || l > wet)) wet = l;
  }
  const c = pc();
  return { h, mat, crack, crackMat, piece: c ? c.z - h : 0, pmat: c ? c.m : null, pmatAt: c && c.T ? (z) => (z > c.z - c.T ? c.m : UNDER) : undefined, wet, wetMat: (W.climate.cold || 0) > 0.6 ? MAT.ice : WATER };
}
// For the check on the markings: where the paint seen at (a, x) was laid, and on which plate(s) it lies.
export function source(W, a, x) { const s = skin(W, U(W, a, x), V(W, a, x), a, x); return { a: s.sa, x: s.sx, gone: s.gone, ids: s.plates.map((f) => f.p.id).join(' ') }; }
