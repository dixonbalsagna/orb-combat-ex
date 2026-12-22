// Layered rock. The rule: every bed is cut into blocks by its own joints, and a block goes when the cut at the block's centre is past the block's middle.
// So the outline follows the joints (never a round bowl), the walls stand as steps, and beds line up from crater to crater, because the beds belong to the place and not to the blow.
import fs from 'node:fs';
import { h1, h2, h3, cell1, clamp, smooth, noise2, inBlow, looseOf, scrapeOf, splitOf } from '../lib/world.mjs';
import { MAT } from '../lib/names.mjs';
export const P = JSON.parse(fs.readFileSync(new URL('../rules/layered.json', import.meta.url), 'utf8'));
export const steep = P.steep;
export const hole = P.hole;
export const rim = P.rim;   // how high it throws its edge up, against soil (1)
// The cut's own outline: squared off, with its corners along the joints, and uneven. Real craters in jointed rock do this; here it is stronger.
export function lobe(W, b, u, v) {
  const x = u - b.u, y = v - b.v, r = Math.hypot(x, y) || 1, a = (x * W.jc + y * W.js) / r, c = (-x * W.js + y * W.jc) / r, box = Math.abs(a) + Math.abs(c);   // 1 along a joint, 1.41 between them
  return 1 + P.square * (box - 1.2) + P.rough * noise2(u + b.n * 911, v - b.n * 577, b.R * P.roughScale, W.seed + 97);
}
const HARD = [MAT.hardA, MAT.hardB, MAT.hardC], SOFT = [MAT.softA, MAT.softB, MAT.softC];

// ---- the beds: a pure function of the place. off = how far the beds have been tilted and bent there.
const lie = (W, u, v) => P.dip * (u * Math.cos(P.dipDir) + v * Math.sin(P.dipDir)) + P.warp * noise2(u, v, P.warpScale, W.seed + 31);
// A raised edge is broken stone lying on the old ground (the EP, 21 December 2026). The beds under it have not moved: below the old ground's height they run straight through.
const edge = (W, i) => P.T * (i + P.jitter * (h1(W.seed + 41, i) - 0.5));
export const hard = (W, i) => (i & 1 ? h1(W.seed + 43, i) < P.hardShare * 1.5 : h1(W.seed + 43, i) < P.hardShare * 0.5);
export function bed(W, s) { return cell1(s, P.T, P.jitter, W.seed + 41); }                       // [index, bottom, top] in the beds' own height
const BROWN = [[138, 116, 92], [122, 108, 98], [150, 128, 104]];   // the hard beds between: darker, so two neighbours never look like one thick bed
const colour = (W, i) => (!hard(W, i) ? SOFT : i & 1 ? HARD : BROWN)[Math.floor(h1(W.seed + 47, i) * 3)];
// Tumbled slabs in a raised edge: the nearest of 27 scattered middles, long and thin, leaning outward, with crushed stone between. Uneven on purpose: straight rows read as a wall somebody built.
const RUB = [58, 21];
function rubble(W, u, v, z) {
  const r = W.rise(u, v), up = z - W.raw(u, v) + 0.4 * (u * r.x + v * r.y) + 14 * noise2(u, v, 90, W.seed + 88), x = u / RUB[0], y = v / RUB[0], w = up / RUB[1], i = Math.floor(x), j = Math.floor(y), k = Math.floor(w); let m = 1e9, m2 = 1e9, id = 0;
  for (let c = k - 1; c <= k + 1; c++) for (let b = j - 1; b <= j + 1; b++) for (let a = i - 1; a <= i + 1; a++) { const g = h3(W.seed + 90, a, b, c), big = 0.55 + 0.9 * ((g * 53) % 1), p = x - a - (g * 7) % 1, q = y - b - (g * 19) % 1, t = w - c - (g * 31) % 1, e = (p * p + q * q + t * t) / big; if (e < m) { m2 = m; m = e; id = g; } else if (e < m2) m2 = e; }
  const [n] = bed(W, W.raw(u, v) - lie(W, u, v)), c = id * 97 % 1 < 0.22 || m2 - m < 0.05 ? MAT.softB : colour(W, n - (id * 41 % 1 < 0.4 ? 1 : 0)), t = 0.72 + 0.34 * (id * 61 % 1); return [c[0] * t, c[1] * t, c[2] * t];
}
export function matAt(W, u, v, z) {   // one thin seam of strong colour in every eleven beds: find it in one crater and you can find it in the next, at the same height
  if (z > W.raw(u, v) + 0.5) return rubble(W, u, v, z);
  const s = z - lie(W, u, v), [i, lo] = bed(W, s), n = Math.floor(h1(W.seed + 49, 0) * P.seamEvery);
  return ((i - n) % P.seamEvery === 0) && s - lo < P.seamThick ? MAT.seam : colour(W, i);
}

// ---- the joints of bed i: two sets of cracks, spaced by how thick the bed is. Returns the block's own middle, its size, how near its edge we are, and its name.
// Not brickwork: the cracks wander a little, each row is cut at its own slant, and some neighbours were never split from each other. A block's middle depends only on its name, so every point of a block agrees on it.
function pair(S, j, seed, c, share, salt) { const p = Math.floor(c[0] / 2); if (h2(salt, p, 5) >= share) return c; const b = (k) => S * (k + j * (h1(seed, k) - 0.5)); return [2 * p, b(2 * p), b(2 * p + 2)]; }
export function block(W, i, t, u, v) {
  const wob = P.wander, a = u * W.jc + v * W.js + wob * noise2(u, v, P.wanderScale, W.seed + 91), b = -u * W.js + v * W.jc + wob * noise2(v, u, P.wanderScale, W.seed + 93), S = Math.max(P.minSpacing, P.spacing * t), S2 = Math.max(P.minSpacing, P.spacing2 * t);
  const sa = W.seed + 53 + i * 7, sb = W.seed + 61 + i * 13, A = pair(S, P.jointJitter, sa, cell1(a, S, P.jointJitter, sa), P.joined * 0.6, sa + 3), ca = (A[1] + A[2]) / 2;
  const sh = h2(W.seed + 59, i, A[0]) * S2, slant = P.slant * (h2(W.seed + 95, i, A[0]) - 0.5) * 2, bb = b + sh + slant * (a - ca), B = pair(S2, P.jointJitter, sb + A[0] * 17, cell1(bb, S2, P.jointJitter, sb + A[0] * 17), P.joined, sb + A[0] * 31);
  const cb = (B[1] + B[2]) / 2 - sh;
  return { a: ca, b: cb, u: ca * W.jc - cb * W.js, v: ca * W.js + cb * W.jc, la: A[2] - A[1], lb: B[2] - B[1], e: Math.min(a - A[1], A[2] - a, bb - B[1], B[2] - bb), pa: a - ca, pb: b - cb, id: fm3(A[0], B[0], i) };
}
const fm3 = (a, b, c) => Math.floor(h3(977, a, b, c) * 1e9);

// A beam's heat is a change of skin, never of shape: fused dark glass along the middle, scorched past the lip in tongues. Returns a colour or null.
export function scorch(W, u, v) {
  let c = null; for (const b of W.records) if (b.hot) { const f = W.inBlow(b, u, v), e = f.q + 0.28 * noise2(u, v, b.R * 0.5, W.seed + 79); if (e < P.glassTo) return MAT.glass; if (e < P.scorchTo) c = CHAR; }
  return c;
}
const CHAR = [74, 64, 60], SCRAPE = [186, 176, 156];
// A skid's own skin: pale scrape lines along its floor, and broken rock, not turf, on the heap at its end.
function skin(W, near, u, v, h, d) {
  if (!near || near.b.shape !== 'skid') return null;
  if (d > 0.5) return scrapeOf(near.b, near, W.seed) ? SCRAPE : null;
  const r = W.rise(u, v); return r.heap && r.L > 2 ? (noise2(u, v, 34, W.seed + 77) > 0.1 ? MAT.softB : MAT.hardA) : null;
}
export function breakAt(W, u, v) {
  const H = W.H0(u, v), top = W.raw(u, v), o = lie(W, u, v), d = W.cut(u, v), G = H - d;   // top: the old ground, where the beds end. H: with the broken stone thrown on it. G: what the blow leaves of both
  let h = H, sag = 0, crack = 0, floor = -1e9;   // floor: the bottom of the block we stand on. No crack or sag goes below it, so taking the block away can never leave higher ground
  const near = W.near(u, v);
  if (near && near.q < 1.6) {
    let [i, lo, hi] = bed(W, Math.min(top, G + 2.5 * P.T) - o);
    for (let k = 0; k < 9; k++) {
      const t = hi - lo;
      if (hard(W, i)) {
        const c = block(W, i, t, u, v), dc = W.cut(c.u, c.v), g = W.H0(c.u, c.v) - dc - lie(W, c.u, c.v);   // the cut ground at the block's middle, in the beds' height
        if (dc > 0.5 && g < (lo + hi) / 2) { hi = lo; lo = edge(W, --i); continue; }                                  // past the middle: the block goes
        h = Math.min(top, hi + o);
        const loose = dc > 0.5 ? clamp((hi - g) / t, 0, 0.5) * 2 : 0;                                                 // not yet: it sags toward the hole, hinged at its far edge
        if (loose > P.loosenFrom) {
          let k = 0; const pu = u - c.u, pv = v - c.v, half = (c.la + c.lb) / 4;
          for (const b of W.records) { const f = W.inBlow(b, c.u, c.v); if (f.q < 1.3) { const x = c.u - b.u, y = c.v - b.v, l = Math.hypot(x, y) || 1; k = Math.max(k, clamp(0.5 - (pu * x + pv * y) / l / half * 0.5, 0, 1)); } }   // the most any blow asks for, so a later blow never lifts a corner
          sag = P.sag * t * loose * (0.4 + 0.6 * h1(W.seed + 67, c.id)) * k;
        }
        crack = joint(W, near, c, t); floor = Math.min(h - sag, lo + o);
      } else {
        if (G - o < lo) { hi = lo; lo = edge(W, --i); continue; }                                                     // soft bed: it just wears back to the cut
        const w = P.leafRough * noise2(u, v, P.leafScale, W.seed + 73 + i), flake = P.leaf * (Math.floor((G - o) / P.leaf + w) - w);   // it splits in thin flakes: whole steps of the cut, so more cut can only be lower
        h = d > 0.5 ? Math.min(top, hi + o, Math.max(lo + o, Math.min(G, flake + o + P.leaf * 0.5))) : Math.min(top, hi + o, G);
      }
      break;
    }
  } else if (near && near.q < P.crackReach) { const [i, lo, hi] = bed(W, top - o); if (hard(W, i)) { crack = joint(W, near, block(W, i, hi - lo, u, v), hi - lo); floor = Math.min(h, lo + o); } }
  if (G > top) h = G;                              // still inside the thrown stone
  const read = h; h -= sag;                        // read: the height the match uses, before cracks, sag and tipping
  // the raised edge is broken slabs, not a smooth ring: each block tips as one, its side toward the hole up, and those nearest the hole tip most
  let tipped = false;
  if (!W.buried && d <= 0 && near && near.q < P.tipReach) { const [i, lo, hi] = bed(W, top - o), c = block(W, i, hard(W, i) ? hi - lo : P.T, u, v), r = W.cut(c.u, c.v) > 0.5 ? null : W.rise(c.u, c.v, (c.la + c.lb) / 2); if (r && r.L > 1.5 && W.rise(u, v).L > 0) { const f = clamp(((u - c.u) * r.x + (v - c.v) * r.y) / ((c.la + c.lb) / 4), -1, 1); const w = clamp((P.tipReach - near.q) / (P.tipReach - 1), 0, 1); tipped = true; const most = Math.min(r.L * P.tip * w, P.tipMost * (c.la + c.lb) / 4) * (0.35 + 0.65 * h1(W.seed + 75, c.id)), can = W.stand(c.u, c.v, Math.hypot(c.la, c.lb) / 2 + P.wander * 2); h += Math.min(most, can / 0.85) * (-f - 0.15);   // it tips less near the fighters' line
    if (c.e < P.crackLeast + P.crackWidth * P.T * 0.5) { crack = 1; floor = Math.max(floor, h - P.crackDepth * 1.5); } } }
  if (!W.buried && d <= 0 && near && near.b.shape === 'skid' && splitOf(near.b, near, W.seed, 3)) crack = 1;
  if (crack) h -= P.crackDepth;
  if (h < floor) h = floor;
  const p = near ? piece(W, near, u, v) : null; if (p && W.line) p.h = Math.max(0, Math.min(p.h, read + p.can - h));   // slab on slab still keeps to the limit
  return { h, mat: near && near.q < 1.6 && scorch(W, u, v) || skin(W, near, u, v, h, d) || (d > 0.5 || (h < H - 1 && !tipped) ? null : MAT.top), crack, piece: p ? p.h : 0, pmat: p ? p.mat : null, wet: null };
}
// A joint opens where the blow shook it hard enough: always at the lip, never past crackReach. Its width is a share of the bed's thickness.
function joint(W, near, c, t) {
  const f = 1 - (near.q - 0.9) / (P.crackReach - 0.9); if (f <= 0) return 0;
  if (h1(W.seed + 71, c.id) > Math.min(P.open, f * f * 1.15)) return 0;   // some joints never open
  return c.e < Math.max(P.crackLeast, P.crackWidth * t * f) * (0.5 + h1(W.seed + 78, c.id)) ? 1 : 0;
}
// Slabs thrown out: at most one in each cell of a coarse and a fine grid, fewer and smaller further out. Near the lip they come from deep beds, further out from the top one: the crater's layers, upside down.
function piece(W, near, u, v) {
  const skid = near.b.shape === 'skid'; if (near.q < 0.35 || near.q > (skid ? 3.8 : P.pieceReach)) return null;
  let best = null;
  for (let g = 0; g < 2; g++) {
    const S = P.pieceGrid[g] * (skid ? clamp(near.b.R / 210, 0.5, 1.6) : clamp(near.b.R / 480, 0.5, 1.6)), i = Math.floor(u / S), j = Math.floor(v / S), s = W.seed + 83 + g * 11 + near.b.n * 101;
    const cu = (i + 0.3 + 0.4 * h3(s, i, j, 1)) * S, cv = (j + 0.3 + 0.4 * h3(s, i, j, 2)) * S, f = inBlow(near.b, cu, cv), q = f.q;
    const lo = skid ? looseOf(f) : null; if (skid ? !lo : q > P.pieceReach || q < 0.5) continue;
    const share = lo ? lo.share : q < 1 ? P.talus * smooth((q - 0.45) / 0.35) : P.pieceShare * Math.pow(q, -3);                              // how much lies there falls with the cube of the distance
    const heap = near.b.shape === 'body' && q < 1.7 ? P.heap * smooth((f.along - P.heapFrom) / 0.25) : 0;             // a thrown body shoves what it breaks ahead of it: a heap of slabs where it stops
    if (h3(s, i, j, 3) > Math.max(share, heap)) continue;
    const a = lo ? near.b.dir + (f.across < 0 ? -1 : 1) * (f.past > 0.3 ? 0.5 * f.across : 0.7) + (h3(s, i, j, 4) - 0.5) * 0.9 : h3(s, i, j, 4) * Math.PI, x = (u - cu) * Math.cos(a) + (v - cv) * Math.sin(a), y = -(u - cu) * Math.sin(a) + (v - cv) * Math.cos(a), L = S * 0.28 * (0.6 + 0.4 * h3(s, i, j, 5)) * (lo ? lo.size * 1.25 : clamp(1.4 / q, 0.5, 1)) * (heap > 0.3 ? P.heapSize : 1), w = L * (0.5 + 0.4 * h3(s, i, j, 6));
    if (Math.abs(x) > L || Math.abs(y) > w || Math.abs(x) / L + Math.abs(y) / w > 1.7) continue;
    const can = W.stand(cu, cv, L * 1.3), th = Math.min(L * 0.42, can), tip = Math.min((h3(s, i, j, 7) - 0.2) * 0.7, (can - th) / (2 * L)), H = th + Math.max(0, (x + L) * tip);   // near the fighters' line it lies flat, then sinks
    const deep = W.H0(cu, cv) - near.b.D * clamp(1.5 - q, 0.05, 0.6);
    if (!best || H > best.h) best = { h: H, can, mat: colour(W, bed(W, deep - lie(W, cu, cv))[0]) };   // its own bed's colour, never the thin seam's
   
  }
  return best;
}

// What the match reads: the thrown stone where the blow left some, or else the top of the first bed that still stands. No cracks, no sag, no tipping, no loose slabs. The picture never stands more than W.stand above this.
export function read(W, u, v) {
  const L = W.rise ? W.rise(u, v).L : 0, top = W.raw(u, v), d = W.cut(u, v), G = top + L - d; if (G >= top) return G; const o = lie(W, u, v), g = G - o; let [i, lo, hi] = bed(W, top - o);
  for (let k = 0; k < 40; k++) {
    if (hard(W, i)) { const c = block(W, i, hi - lo, u, v), dc = W.cut(c.u, c.v); if (dc <= 0.5 || W.H0(c.u, c.v) - dc - lie(W, c.u, c.v) >= (lo + hi) / 2) return Math.min(top, hi + o); } else if (g >= lo) return Math.min(top, g + o);
    hi = lo; lo = edge(W, --i);
  } return G;
}
