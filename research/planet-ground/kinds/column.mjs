// Ordinary ground: a skin and loose soil over bedded rock, under any climate. The rock below is the layered rule, untouched, so the same beds show on a cold planet and a warm one.
// Warm, the soil slumps in turfed steps, wider than the blow. Frozen, it breaks in many-sided plates that go clean down to the rock.
import fs from 'node:fs';
import { h1, h2, h3, clamp, smooth, mix, noise2, bowl, inBlow, looseOf, scrapeOf, splitOf } from '../lib/world.mjs';
import { MAT } from '../lib/names.mjs';
import * as rock from './layered.mjs';
export const P = JSON.parse(fs.readFileSync(new URL('../rules/column.json', import.meta.url), 'utf8'));
export const steep = 1.15, rim = P.rim, hole = (climate) => ((climate.cold ?? 0) >= P.coldFrom ? null : P.hole);   // thawed soil's hole is a little narrower and deeper than the blow asks; frozen soil's is not
// Thawed soil slumps wider than the blow, so its raised edge stands at the slump's own lip.
const wide = (W, b, f, u, v) => f.q / P.widen * (1 + P.ragged * noise2(u - b.n * 311, v, b.R * P.raggedScale, W.seed + 407));
export const rimQ = (W, b, f, u, v) => (frozen(W) ? f.q : wide(W, b, f, u, v));
export function dug(W, u, v) { if (frozen(W)) return W.cut(u, v) > 0; for (const b of W.records) if (wide(W, b, W.inBlow(b, u, v), u, v) < 1) return true; return false; }
const SNOW = [206, 214, 224];
export const lobe = (W, b, u, v) => 1 + 0.6 * (rock.lobe(W, b, u, v) - 1) + 0.1 * noise2(u + b.n * 733, v, b.R * 0.4, W.seed + 401);
export const frozen = (W) => (W.climate.cold ?? 0) >= P.coldFrom;
const depth = (W, u, v) => P.cover * (1 + P.vary * noise2(u, v, P.varyScale, W.seed + 403));
// The rock under the soil sees what is left of the blow once it is through the soil.
const FLAT = { L: 0, x: 1, y: 0, b: null, q: 9, heap: false };
function under(W) {
  if (W.rockWorld) return W.rockWorld;
  const R = Object.create(W); R.H0 = R.raw = (u, v) => W.raw(u, v) - depth(W, u, v); R.rise = () => FLAT; R.cut = (u, v) => Math.max(0, W.cut(u, v) - depth(W, u, v) - W.rise(u, v).L); R.near = W.near;   // the raised edge is thrown soil: the rock under it has not moved
  R.buried = true; return W.rockWorld = R;
}
export function matAt(W, u, v, z) {
  const old = W.raw(u, v), T = depth(W, u, v), d = old - z;
  if (d > T) return rock.matAt(under(W), u, v, z);
  if (d < 0 && !frozen(W)) { const g = noise2(u, z * 1.7, 34, W.seed + 431); return W.H0(u, v) - z < P.skin && g > -0.2 ? MAT.turf : g > 0.25 ? MAT.soil : MAT.subsoil; }   // thrown soil on top, all mixed up; the layers under it run straight through
  if (frozen(W)) return d < P.snow ? MAT.snow : d < P.snow + P.skin ? [104, 98, 84] : (Math.floor((d + 5 * noise2(u, v, 60, W.seed + 405)) / 17) % 3 === 2 ? MAT.wedge : MAT.frozen);   // thin lenses of ice in it
  return d < P.skin ? MAT.turf : d < T * 0.45 ? MAT.soil : MAT.subsoil;
}
// Many-sided plates: the nearest of nine jittered points; e: distance to the plate's edge.
function plate(W, S, u, v, s) {
  const i = Math.floor(u / S), j = Math.floor(v / S); let a = 1e18, b = 1e18, cu = 0, cv = 0, bu = 0, bv = 0, id = 0;
  for (let y = j - 1; y <= j + 1; y++) for (let x = i - 1; x <= i + 1; x++) {
    const pu = (x + 0.5 + P.plateJitter * (h3(s, x, y, 1) - 0.5)) * S, pv = (y + 0.5 + P.plateJitter * (h3(s, x, y, 2) - 0.5)) * S, d = (u - pu) * (u - pu) + (v - pv) * (v - pv);
    if (d < a) { b = a; bu = cu; bv = cv; a = d; cu = pu; cv = pv; id = h3(s, x, y, 3); } else if (d < b) { b = d; bu = pu; bv = pv; }
  }
  return { u: cu, v: cv, id, e: (b - a) / (2 * Math.hypot(bu - cu, bv - cv)) };
}
export function breakAt(W, u, v) {
  const H = W.H0(u, v), T = depth(W, u, v), near = W.near(u, v); if (!near || near.q > 2.6) return { h: H, mat: frozen(W) ? SNOW : MAT.turf, crack: 0, piece: 0, pmat: null, wet: null };
  const cold = frozen(W), low = W.raw(u, v) - T, top = cold ? coldSoil(W, H, T, low, near, u, v) : warmSoil(W, H, T, low, u, v), p = piece(W, near, u, v, cold); let r;
  if (top.gone) { r = rock.breakAt(under(W), u, v); if (r.mat === MAT.top) r.mat = null; r.h = Math.min(r.h, low); } else r = { h: top.h, mat: top.mat, crack: top.crack, piece: 0, pmat: null, wet: null };
  if (p && p.h > (r.piece || 0)) { r.piece = p.h; r.pmat = p.mat; } else if (!top.gone || near.q > 0.9) { if (!p) { r.piece = 0; r.pmat = null; } }
  const burnt = near.q < 1.6 ? rock.scorch(W, u, v) : null; if (burnt) r.mat = burnt;
  let w = -1e9; if ((W.climate.wet ?? 0) >= P.wetFrom) for (const b of W.records) if (W.inBlow(b, u, v).q < P.widen * 1.1) w = Math.max(w, pond(W, b));
  if (w > r.h) { r.wet = w; r.wetMat = cold ? [168, 196, 206] : [66, 84, 78]; }
  return r;
}
// A hole holds water up to the water table, or to the lowest point of its own lip, whichever is lower. Sixteen reads, once a blow. Holes that run into each other share the lowest level of them all.
function pond(W, b) {
  const m = W.ponds || (W.ponds = new Map()); if (m.has(b)) return m.get(b);
  for (const c of W.records) m.set(c, own(W, c));
  const joined = (a, c) => Math.hypot(a.u - c.u, a.v - c.v) < (a.R + c.R) * 0.95;
  for (let k = 0; k < W.records.length; k++) { let same = true; for (const a of W.records) for (const c of W.records) if (a !== c && m.get(c) < m.get(a) && joined(a, c)) { m.set(a, m.get(c)); same = false; } if (same) break; }
  return m.get(b);
}
function own(W, b) {
  let lip = 1e9; for (let i = 0; i < 16; i++) { const a = i / 16 * 6.2832; lip = Math.min(lip, W.H0(b.u + Math.cos(a) * b.R * P.widen, b.v + Math.sin(a) * b.R * P.widen)); }
  return Math.min(W.H0(b.u, b.v) - P.table, lip - 22);
}
// Warm: a short steep edge under the turf, then fallen soil running down to the floor (Art's finding: from the fight's level camera a smooth soil slope reads as stripes, not as a hole).
// Every blow asks for its own edge and the deepest wins; the floor is the sum of the cuts. Both only grow with more blows, whatever their order.
// An edge taller than a fighter can step up (stepMost) breaks in two, with a strip of turf slipped half way down between. Sizes: docs/design/ground-that-breaks.md 1.4.
function warmSoil(W, H, T, low, u, v) {   // low: the top of the rock
  let c = 0, own = 0, turfed = 0; for (const b of W.records) {
    const f = W.inBlow(b, u, v), q = wide(W, b, f, u, v); if (q >= 1) continue; const D = b.D * 1.25 * f.k; c += D * bowl(q, 0.9);
    const S = Math.min(D * P.scarp, P.scarpMost, T * 0.92), x = (0.97 - Math.max(0, P.bite * noise2(u - b.n * 97, v + b.n * 61, b.R * 0.16 + 20, W.seed + 425)) - q) * b.R * P.widen; if (x <= 0) continue;   // x: how far inside the torn lip, in units
    const flat = S > P.stepMost ? P.flat * clamp(0.75 + 1.1 * noise2(u + b.n * 53, v, b.R * 0.42, W.seed + 427), 0, 1.5) : 0, S1 = flat > 6 ? S / 2 : S, y = x - (flat > 6 ? flat : 0), run = Math.max(0, y - S / P.lean), G = Math.max(1, D - S);
    const d = (y <= 0 || flat > 6 ? Math.min(S1, x * P.lean) : Math.min(S, x * P.lean)) + (y > 0 ? (flat > 6 ? Math.min(S - S1, y * P.lean) : 0) + G * (1 - Math.exp(-run * P.fan / G)) + S * 0.16 * (0.5 + 0.5 * noise2(u, v, 24 + S * 0.35, W.seed + 429)) * clamp(run / 40, 0, 1) : 0);
    if (d > own) { own = d; turfed = y <= 0 && d >= S1 * 0.98 ? 1 : 0; }
  }
  if (c <= 0) return clods(W, H, u, v);
  const down = Math.max(own, own > 0 ? c : 0); if (down <= 0) return { h: H, mat: MAT.turf, crack: 0 };
  const h = H - down; if (h <= low) return { gone: true };
  const near = W.near(u, v); if (scrapeOf(near.b, near, W.seed)) return { h, mat: [172, 128, 84], crack: 0 };
  if (turfed && own >= c) return { h, mat: MAT.turf, crack: 0 };
  const g = noise2(u, v, 52, W.seed + 411); return { h, mat: g > 0.66 ? [84, 108, 58] : g > 0.3 ? MAT.soil : MAT.subsoil, crack: 0 };                          // fallen soil: brown, with torn sods in it
}
// The raised edge of thawed soil: turf torn into clods and rolled back, brown side up on some of them, with gaps between. On a skid's heap it is mostly bare earth.
function clods(W, H, u, v) {
  const r = W.rise(u, v); if (r.L < 2) return { h: H, mat: MAT.turf, crack: 0 };
  const near = W.near(u, v), S = clamp(r.b.R * 0.09, 20, 44), c = plate(W, S, u, v, W.seed + 421), split = splitOf(near.b, near, W.seed, 4), up = r.L / (r.b.D * 0.4 * P.rim);
  if (split) return { h: H - Math.min(r.L, 8), mat: MAT.subsoil, crack: 1 };
  const torn = smooth((up + 0.45 * noise2(c.u, c.v, r.b.R * 0.3, W.seed + 423) - (r.heap ? 0.1 : 0.42)) / 0.3);                     // torn near the lip in uneven tongues, whole turf farther out
  if (torn <= 0.05) return { h: H, mat: MAT.turf, crack: 0 };
  const x = clamp(c.e / (S * 0.42), 0, 1), dome = 1 - x * (2 - x), drop = Math.min(r.L, torn * (S * 0.42 * dome + S * 0.35 * ((c.id * 7.3) % 1)));          // each clod a small dome of its own height
  return { h: H - drop, mat: dome > 0.86 && torn > 0.5 ? MAT.subsoil : (c.id * 13.7) % 1 < 0.72 * torn ? (c.id > 0.5 ? MAT.soil : MAT.subsoil) : MAT.turf, crack: 0 };
}
// Cold: whole plates. A plate stands, tips or goes; there is nothing in between.
function coldSoil(W, H, T, low, near, u, v) {
  const c = plate(W, P.cover * P.plate, u, v, W.seed + 413), dc = W.cut(c.u, c.v), Tc = depth(W, c.u, c.v);
  if (dc > P.goes * Tc) return { gone: true };
  const groove = W.cut(u, v, 'skid') * P.gouge;                                                                          // a skidding body also gouges a groove through the plates that hold
  let h = H, k = 0; const l = dc / (P.goes * Tc);
  if (l > 0.12) { for (const b of W.records) { const f = W.inBlow(b, c.u, c.v); if (f.q < 1.3) { const x = c.u - b.u, y = c.v - b.v, m = Math.hypot(x, y) || 1; k = Math.max(k, clamp(0.5 - ((u - c.u) * x + (v - c.v) * y) / m / (P.cover * P.plate), 0, 1)); } } h -= P.tip * T * l * (0.35 + 0.65 * c.id) * (0.15 + 0.85 * k); }
  const reach = 1 - (near.q - 0.85) / (P.crackReach - 0.85), crack = reach > 0 && c.id < reach * 1.5 && c.e < P.crackWidth * Math.min(1, reach + 0.35) ? 1 : 0;
  let up = false;
  if (dc <= 0 && W.cut(u, v) <= 0) { const r = W.rise(c.u, c.v, P.cover * P.plate / 2); if (r.L > 1.5) { const half = P.cover * P.plate / 2, f = clamp(((u - c.u) * r.x + (v - c.v) * r.y) / half, -1, 1); h += Math.min(r.L * 1.1, 0.5 * half, W.stand(c.u, c.v, half * 1.6) / 0.9) * (0.35 + 0.65 * c.id) * (-f - 0.1); up = true; } }   // the raised edge: whole plates tipped up, their side toward the hole highest
  if (crack) h -= P.crackDepth;
  if (groove > 0) h = Math.min(h, H - groove);
  h = Math.max(h, low);
  if (groove > 3) return { h, mat: scrapeOf(near.b, near, W.seed) ? MAT.wedge : null, crack };
  if (up && c.e < 5) return { h, mat: MAT.wedge, crack };
  const bare = near.q < P.snowOff + 0.35 * noise2(u, v, 140, W.seed + 415);                                            // the blow throws the snow clear: a change of skin, not of ground
  return { h, mat: h < H - P.snow - 2 && !l ? null : bare && l < 0.12 ? [150, 150, 142] : SNOW, crack };
}
function piece(W, near, u, v, cold) {
  const skid = near.b.shape === 'skid'; if (near.q < 0.45 || near.q > (skid ? 3.8 : P.reach)) return null; const S = P.grid * clamp(near.b.R / (skid ? 190 : 480), 0.45, 1.5); let best = null;
  for (let g = 0; g < 2; g++) {
    const G = S * (g ? 0.45 : 1), i = Math.floor(u / G), j = Math.floor(v / G), s = W.seed + 419 + g * 13 + near.b.n * 103, cu = (i + 0.3 + 0.4 * h3(s, i, j, 1)) * G, cv = (j + 0.3 + 0.4 * h3(s, i, j, 2)) * G, f = inBlow(near.b, cu, cv), q = f.q, lo = skid ? looseOf(f) : null;
    if (skid ? !lo || h3(s, i, j, 3) > lo.share : q > P.reach || q < 0.6 || h3(s, i, j, 3) > P.share * Math.min(1, Math.pow(q, -3) * 1.1)) continue;
    const a = h3(s, i, j, 4) * 6.283, x = (u - cu) * Math.cos(a) + (v - cv) * Math.sin(a), y = -(u - cu) * Math.sin(a) + (v - cv) * Math.cos(a), L = G * (cold ? P.slab : P.clod) * (0.6 + 0.4 * h3(s, i, j, 5)) * (lo ? lo.size * (cold ? 1.3 : 2.3) : clamp(1.4 / q, 0.5, 1));
    if (cold) { const w = L * (0.6 + 0.35 * h3(s, i, j, 6)); if (Math.abs(x) > L || Math.abs(y) > w || Math.abs(x) / L + Math.abs(y) / w > 1.55) continue; const can = W.stand(cu, cv, L * 1.3), th = Math.min(L * 0.5, can), h = th + Math.max(0, (x + L) * Math.min(0.45 * h3(s, i, j, 7), (can - th) / (2 * L))); if (!best || h > best.h) best = { h, mat: h3(s, i, j, 8) > 0.6 ? MAT.snow : h3(s, i, j, 8) > 0.35 ? MAT.wedge : MAT.frozen }; }
    else { const r = Math.hypot(x, y * 1.35) / L; if (r > 1) continue; const h = Math.min(L * 0.75, W.stand(cu, cv, L * 1.3)) * Math.sqrt(1 - r * r); if (!best || h > best.h) best = { h, mat: h3(s, i, j, 8) > 0.7 ? MAT.turf : MAT.soil }; }
  }
  return best;
}
