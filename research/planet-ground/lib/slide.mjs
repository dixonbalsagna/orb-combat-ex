// A slope letting go. Worked out ONCE, when the blow lands, from three heights near it; the answer is one small record {head, fall line, width, length, depth, run}.
// Everything drawn or walked on afterwards is a pure function of that record, like a crater. It only takes ground away: what slid lies below as loose pieces.
import fs from 'node:fs';
import { h1, h2, h3, cell1, clamp, smooth, mix, noise2, NONE } from './world.mjs';
export const P = JSON.parse(fs.readFileSync(new URL('../rules/slide.json', import.meta.url), 'utf8'));
// Does this blow bring the slope down? H: the ground's height before the blow. hold: what this ground can stand at (rise over run).
export function letGo(H, b, { hold = P.hold, seed = 7 } = {}) {
  const e = Math.max(64, b.R * 0.8), gu = (H(b.u + e, b.v) - H(b.u - e, b.v)) / (2 * e), gv = (H(b.u, b.v + e) - H(b.u, b.v - e)) / (2 * e), s = Math.hypot(gu, gv), limit = hold * (1 - P.shake * Math.min(1, b.R / P.shakeR));
  if (s <= limit) return null;
  const x = clamp((s - limit) / limit, 0, 1), fx = -gu / s, fy = -gv / s, up = b.R * (P.up + P.upExcess * x), L = up + b.R * 0.5;
  return { hu: b.u - fx * up, hv: b.v - fy * up, fx, fy, L, W: b.R * (P.wide + P.wideExcess * x), D: b.R * P.deep, run: b.R * (P.run + P.runExcess * x), s, n: b.n, seed: seed + b.n * 131 };
}
// What the slide has done at a point: drop (how far the ground is lowered), block (its own old surface still on top) or bare scar.
export function slideAt(S, u, v) {
  const dx = u - S.hu, dy = v - S.hv, x0 = dx * S.fx + dy * S.fy, y = -dx * S.fy + dy * S.fx;
  if (x0 < -S.L * 0.1 || x0 > S.L * 1.4 || Math.abs(y) > S.W * 1.4) return null;
  const edge = S.W * (P.side + 0.16 * noise2(x0 + S.n * 371, y > 0 ? 40 : -40, S.W * 0.5, S.seed)) * (0.8 + 0.25 * clamp(x0 / S.L, 0, 1)), k = Math.abs(y) / edge;
  if (k >= 1) return null;
  const x = x0 - P.bow * y * y / S.W + S.L * 0.05 * noise2(u, v, S.W * 0.35, S.seed + 5);                              // rows bow uphill in the middle, as a scar does
  if (x <= 0 || x >= S.L) return null;
  const t = x / S.L, slip = S.D * smooth(t / 0.1) * (1 - 0.72 * t) * (1 - Math.pow(k, 6));                             // the slip: a steep scar at the top, then nearly along the slope, coming out at the foot
  if (t < P.gap) return { drop: slip, block: false, slip, t };
  const len = S.W * mix(P.row, P.rowEnd, t), r = cell1(x, len, 0.5, S.seed + 11), wide = S.W * mix(P.across, P.acrossEnd, t), q = cell1(y + h1(S.seed + 13, r[0]) * wide, wide, 0.6, S.seed + 17 + r[0] * 7);
  const f = (x - r[1]) / (r[2] - r[1]), g = (y + h1(S.seed + 13, r[0]) * wide - q[1]) / (q[2] - q[1]), id = h2(S.seed + 19, r[0], q[0]);
  const openRow = P.open * (0.6 + 0.8 * id) * (1 - 0.4 * t), openSide = openRow * 0.45 * (q[2] - q[1] > 0 ? (r[2] - r[1]) / (q[2] - q[1]) : 1);
  if (f < openRow || g < openSide || g > 1 - openSide) return { drop: slip, block: false, slip, t };                    // the gaps between blocks go down to the slip
  const keep = mix(P.keepTop, P.keepEnd, t) * (0.75 + 0.5 * h2(S.seed + 23, r[0], q[0]));                               // how much of the slab's thickness is still there: thinner near the scar
  return { drop: Math.min(slip, slip * (1 - keep) + P.tilt * slip * (1 - f) * 0.5 * (0.5 + id) + slip * 0.12 * Math.abs(g - 0.5)), block: true, slip, t, row: r[0], start: P.crackTicks + P.rowTicks * Math.max(0, Math.round((S.L - r[1]) / len)) };
}
// The tongue: lumps lying below the foot. Returns a piece's height and where it came from (0 top skin, 1 below), or null.
export function tongue(S, u, v) {
  let best = null; const dx = u - S.hu, dy = v - S.hv, x = dx * S.fx + dy * S.fy, y = -dx * S.fy + dy * S.fx, a = S.L * 0.8, b = S.L + S.run;
  if (x < a || x > b * 1.05 || Math.abs(y) > S.W * 1.5) return null;
  for (let g = 0; g < 2; g++) {
    const G = S.W * P.lump[g], i = Math.floor(u / G), j = Math.floor(v / G);
    for (let e = 0; e < (g ? 1 : 1); e++) {
      const s = S.seed + 29 + g * 17, cu = (i + 0.35 + 0.3 * h3(s, i, j, 1)) * G, cv = (j + 0.35 + 0.3 * h3(s, i, j, 2)) * G, X = (cu - S.hu) * S.fx + (cv - S.hv) * S.fy, Y = -(cu - S.hu) * S.fy + (cv - S.hv) * S.fx;
      const wander = S.W * 0.25 * noise2(X, 3, S.W * 0.9, S.seed + 37), Yw = (Y - wander) / (S.W * (0.62 + 0.3 * clamp((X - S.L) / S.run, 0, 1))), front = S.L + S.run * (0.74 + 0.36 * noise2(Y + S.n * 77, 9, S.W * P.lobes * 1.7, S.seed + 31)) * (1 - 0.45 * Yw * Yw), t = (X - a) / (front - a);   // a lobed front: fingers, not a line
      if (t < 0 || t > 1 || Math.abs(Yw) > 1) continue;
      const size = g === 0 ? 0.35 + 0.65 * t * t : 0.55 + 0.45 * h3(s, i, j, 5);                                         // the biggest ride at the front
      if (h3(s, i, j, 3) > P.fill * (g ? 0.9 : 0.3 + 0.65 * Math.max(t, Yw * Yw)) * (t < 0.2 ? t * 5 : 1)) continue;   // thickest at the front and along the sides
      const c = h3(s, i, j, 4) * Math.PI, px = ((u - cu) * Math.cos(c) + (v - cv) * Math.sin(c)) / G, py = (-(u - cu) * Math.sin(c) + (v - cv) * Math.cos(c)) / G, l = 0.42 * size, w = l * (0.55 + 0.4 * h3(s, i, j, 6));
      if (Math.abs(px) > l || Math.abs(py) > w || Math.abs(px) / l + Math.abs(py) / w > 1.65) continue;
      const h = G * l * (0.55 + 0.4 * h3(s, i, j, 7)) * (1 + 0.5 * px / l * (h3(s, i, j, 8) - 0.5));
      if (!best || h > best.h) best = { h, deep: h3(s, i, j, 9) > 0.45 ? 1 : 0 };
    }
  }
  return best;
}
// Puts the slides under a world: the kind then works on ground that has already slid, so craters and blocks still behave by the kind's own rule.
export function withSlides(W, slides) {
  if (!slides.length) return W;
  const raw = W.raw, at = W.at, mat = W.mat, H = (u, v) => raw(u, v) + W.rise(u, v).L;   // raw: the old ground, before it slid
  const all = (u, v) => { let d = 0, gap = false, hit = null; for (const S of slides) { const r = slideAt(S, u, v); if (r) { if (r.drop > d) { d = r.drop; gap = !r.block; hit = r; } } } return hit ? { d, gap, hit } : null; };   // where slides overlap, the deepest one wins: never higher than before, and the order does not matter
  const rise = W.rise; W.rise = (u, v, m) => (all(u, v) ? NONE : rise(u, v, m));                                         // ground that has slid has been dug: no blow raises an edge on it
  W.slid = all; W.old = H; const now = W.raw = (u, v) => { const r = all(u, v); return raw(u, v) - (r ? r.d : 0); }; W.H0 = (u, v) => now(u, v) + W.rise(u, v).L;   // the old ground itself has gone down, so what a blow reads and what lies on top both start from there
  W.mat = (u, v, z) => { const r = all(u, v); if (!r || r.gap) return mat(u, v, z); W.raw = raw; const m = mat(u, v, z + r.d); W.raw = now; return m; };                            // a block carries its own layers down with it
  W.at = (u, v) => {
    const r = at(u, v), s = all(u, v), c = W.cut(u, v); if (s && s.gap && c < 0.5) r.mat = null;
    for (const S of slides) { const p = tongue(S, u, v); if (p && p.h > (r.piece || 0)) { r.piece = p.h; r.pmat = p.deep ? mat(u - S.fx * S.L * 0.7, v - S.fy * S.L * 0.7, H(u - S.fx * S.L * 0.7, v - S.fy * S.L * 0.7) - S.D * 0.6) : [124, 128, 84]; } }
    return r;
  };
  return W;
}
