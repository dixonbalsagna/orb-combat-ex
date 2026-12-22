// Permafrost: frozen soil with a thawed skin. The rule: the ground is already cut into polygons by wedges of clear ice, and a whole polygon goes when the cut at its middle is deep enough.
// So the outline is made of polygon sides, ice shows as a pale V at every corner of the wall, and the pattern lines up from crater to crater, because it belongs to the place.
// Then the climate decides: cold keeps that shape; warm melts the ice, and the same blows leave a wider, shallower slump with a pond.
import fs from 'node:fs';
import { h1, h2, h3, cell1, clamp, mix, smooth, noise2, bowl, looseOf, scrapeOf } from '../lib/world.mjs';
import { MAT } from '../lib/names.mjs';
export const P = JSON.parse(fs.readFileSync(new URL('../rules/permafrost.json', import.meta.url), 'utf8'));
export const steep = P.steep;
export const rim = P.rim;   // how high it throws its edge up, against soil (1)
const C = { turfA: [128, 122, 76], turfB: [142, 116, 70], sedge: [106, 112, 68], peat: [64, 48, 38], frozenA: [126, 110, 98], frozenB: [112, 98, 90], deep: [98, 88, 84], lens: [178, 190, 196], pond: [34, 52, 58], mud: [112, 90, 68], mudWet: [70, 57, 48], mound: [122, 98, 78], floorLens: [142, 130, 122], scorch: [50, 44, 44], scrape: [158, 146, 136], gap: [44, 38, 36], glaze: [214, 232, 238] };
export const lobe = (W, b, u, v) => 1 + P.rough * noise2(u + b.n * 911, v - b.n * 577, b.R * P.roughScale, W.seed + 97);   // the cut's own outline is only a little uneven: the polygons do the rest
const thawed = (W) => { const c = W.climate.cold === undefined ? 1 : W.climate.cold, w = P.warm; return smooth((w.from - c) / (w.from - w.to)); };

// ---- the polygons: a pure function of the place. Nine jittered points looked at; the nearest is the polygon, the nearest edge is its wedge.
const X = new Float64Array(27);
function big(W, u, v) {   // which big polygon a small one belongs to: the nearest of four points
  const S = P.polygons.SB, j = P.polygons.jitterB, i0 = Math.floor(u / S - 0.5), j0 = Math.floor(v / S - 0.5); let bd = 1e18, r = null;
  for (let k = 0; k < 4; k++) { const i = i0 + (k & 1), q = j0 + (k >> 1), x = (i + 0.5 + j * (h2(W.seed + 11, i, q) - 0.5)) * S, y = (q + 0.5 + j * (h2(W.seed + 12, i, q) - 0.5)) * S, d = (x - u) * (x - u) + (y - v) * (y - v); if (d < bd) { bd = d; r = { u: x, v: y, id: Math.floor(h2(W.seed + 13, i, q) * 1e9) }; } }
  return r;
}
export function cells(W, u, v) {
  const S = P.polygons.S, J = P.polygons.jitter, i0 = Math.floor(u / S), j0 = Math.floor(v / S); let a = 0, bd = 1e18;
  for (let k = 0; k < 9; k++) { const i = i0 - 1 + k % 3, j = j0 - 1 + (k / 3 | 0), x = (i + 0.5 + J * (h2(W.seed + 21, i, j) - 0.5)) * S, y = (j + 0.5 + J * (h2(W.seed + 22, i, j) - 0.5)) * S, d = (x - u) * (x - u) + (y - v) * (y - v); X[k * 3] = x; X[k * 3 + 1] = y; X[k * 3 + 2] = d; if (d < bd) { bd = d; a = k; } }
  let e = 1e9, b = a; for (let k = 0; k < 9; k++) if (k !== a) { const x = X[k * 3] - X[a * 3], y = X[k * 3 + 1] - X[a * 3 + 1], q = (X[k * 3 + 2] - bd) / (2 * Math.sqrt(x * x + y * y)); if (q < e) { e = q; b = k; } }
  const mk = (k) => { const i = i0 - 1 + k % 3, j = j0 - 1 + (k / 3 | 0), x = X[k * 3], y = X[k * 3 + 1]; return { u: x, v: y, id: Math.floor(h2(W.seed + 23, i, j) * 1e9) }; };
  const A = mk(a), B = mk(b); A.big = big(W, A.u, A.v); B.big = big(W, B.u, B.v);
  const wide = A.big.id !== B.big.id, w = P.wedge, pr = h1(W.seed + 25, A.id ^ B.id), hw = (wide ? w.hwB : w.hw) * (1 + w.vary * (h1(W.seed + 26, A.id ^ B.id) - 0.5) * 2);
  const mine = pr < w.centre || (pr < (1 + w.centre) / 2 ? A.id < B.id : A.id > B.id);   // when the wedge breaks, the ice splits down the middle or stays whole on one side
  return { A, B, own: !mine && e < hw ? B : A, e, hw, wide, Z: wide ? w.ZB : w.Z };
}
function reliefAt(W, K) {
  const r = P.relief, t = K.e / (K.hw * 1.9), low = h1(W.seed + 27, K.A.id) < r.lowShare;
  return -(K.wide ? r.troughB : r.trough) * (1 - smooth(t)) + r.rim * smooth(t) * (1 - smooth((t - 1) / 2)) - (low ? r.low * smooth((K.e - 20) / 16) : 0);
}
export const relief = (W, u, v) => reliefAt(W, cells(W, u, v));

// ---- how hard the blows ask at a place. Hot blows melt instead of shattering, so they are kept apart. Every number is a sum or a largest, so the order never matters.
function coldCut(W, u, v, soft) { let d = 0; for (const b of W.records) { if (b.hot || b.shape === 'skid' || (soft && b.D > P.plate.soft && b.shape !== 'body')) continue; const f = W.inBlow(b, u, v); if (f.q < 1) d += b.D * f.k * bowl(f.q, P.steep); } return d; }
const heft = (b) => (b.hot || b.shape === 'skid' ? 0 : clamp((b.R - P.plate.bigR) / 150, 0, 1));   // how far a blow moves big polygons as one piece: a slam does not, a big slam does
function bigCut(W, x, y) { let d = 0; for (const b of W.records) { const w = heft(b); if (w <= 0) continue; const f = W.inBlow(b, x, y); if (f.q < 1) d += w * b.D * f.k * bowl(f.q, P.steep); } return d; }
function ploughed(W, u, v) { let d = 0; for (const b of W.records) if (b.shape === 'line' && !b.hot) { const f = W.inBlow(b, u, v); if (f.q < 1) d += b.D * f.k * bowl(f.q, P.steep); } return d; }   // a dragged trench cuts through any polygon in its way
function skidCut(W, u, v) { let d = 0; for (const b of W.records) if (b.shape === 'skid') { const f = W.inBlow(b, u, v); if (f.q < 1) { const x = b.D * f.k * bowl(f.q, P.skid.steep); d += Math.max(x, Math.min(P.layers.thaw, x * P.plate.skin)); } } return d; }   // a skid ploughs a groove, it does not punch
function plate(W, o, u, v, d) {   // one polygon: has it gone, and if not, how far has it sunk and leaned here
  const p = P.plate, Z = p.Z * (1 + p.vary * (h1(W.seed + 31, o.id) - 0.5)), str = 1 + p.strength * (h1(W.seed + 32, o.id) - 0.5) * 2;
  const mid = coldCut(W, o.u, o.v), gone = mid > p.go * p.Z * str || bigCut(W, o.big.u, o.big.v) > p.goB * p.Z || d > p.slice * p.Z || ploughed(W, u, v) > p.plough * p.Z;
  const lean = smooth((h1(W.seed + 33, o.id) - P.lean.from) / 0.15); let sink = 0, tilt = 0, slab = 0, ledge = 0; for (const b of W.records) if (b.shape === 'skid') { const f = W.inBlow(b, o.u, o.v); if (f.q < P.skid.take) ledge += P.skid.ledge * b.D * f.k; }   // one in five or so loses its footing and goes over into the hole; the rest are tipped up
  if (!gone) for (const b of W.records) {
    if (b.hot || b.shape === 'skid') continue; const L = P.lean; if (b.D > L.bigFrom && h1(W.seed + 36, o.big.id) < L.bigShare) {   // under a big blow some whole big polygons go over together
      const F = W.inBlow(b, o.big.u, o.big.v), R = Math.min(0.5, L.bigReach / b.R), K = clamp((1 + R - F.q) / R, 0, 1) * clamp((b.D * F.k - L.bigFrom) / 40, 0, 1), X = o.big.u - b.u, Y = o.big.v - b.v, l = Math.sqrt(X * X + Y * Y) || 1;
      slab = Math.max(slab, K * (L.bigSink + L.bigTilt * clamp(0.5 - ((u - o.big.u) * X + (v - o.big.v) * Y) / l / P.polygons.SB, 0, 1))); }
    const f = W.inBlow(b, o.u, o.v), r = Math.min(L.reach, L.reachMax / b.R), k = clamp((1 + r - f.q) / r, 0, 1) * clamp((b.D * f.k - 12) / 24, 0, 1) * lean; if (k <= 0) continue;
    const c = b.shape === 'round' ? 0 : clamp(((o.u - b.u) * b.cx + (o.v - b.v) * b.sy), 0, b.len), x = o.u - b.u - c * b.cx, y = o.v - b.v - c * b.sy, l = Math.sqrt(x * x + y * y) || 1;
    sink = Math.max(sink, k); tilt = Math.max(tilt, k * clamp(0.5 - ((u - o.u) * x + (v - o.v) * y) / l / P.polygons.S, 0, 1));
  }
  return { gone, Z, mid, ledge, lean, sag: Math.min(P.lean.most * Z, Math.max(slab, P.lean.sink * sink + P.lean.tilt * tilt)) };
}
function shakeAt(W, u, v) { let s = 0; for (const b of W.records) { const r = b.D > 20 ? P.gap.reach : P.gap.reachSmall, f = W.inBlow(b, u, v); s = Math.max(s, clamp((r - f.q) / (r - 0.9), 0, 1) * (b.hot ? 0.6 : 1)); } return s; }
function hotCut(W, K, u, v) {   // the slot, and the notches where the ice melted out along the wedges
  let d = 0; for (const b of W.records) { if (!b.hot) continue; const f = W.inBlow(b, u, v), m = P.melt, s = b.D * f.k * bowl(f.q, m.steep), n = K.e < K.hw ? Math.min(b.D * f.k * bowl(f.q * m.along, 1), K.Z * (1 - K.e / K.hw)) : 0; d += Math.max(s, n); } return d;
}
// The raised edge, cold: whole plates tipped up like broken paving, hinged on their far side. Asked at the plate's middle, so a plate moves as one; the margin keeps it away from every other hole.
function tip(W, o, u, v, pl) {
  if (pl.gone || pl.ledge > 0 || pl.lean >= 1) return 0; const r = W.rise(o.u, o.v, P.edge.margin); if (r.L < 1) return 0;
  const e = P.edge, a = e.lift * (r.b.shape === 'skid' ? e.skid : 1) * r.L * (1 - pl.lean), s = Math.min(e.most, a) * (0.45 + 0.55 * h1(W.seed + 37, o.id)), w = e.askew * (h1(W.seed + 38, o.id) - 0.5); let x = -r.x, y = -r.y;   // the side toward the hole goes up
  if (r.b.shape === 'skid') { if (r.heap) { x = r.b.cx; y = r.b.sy; } else { x = 0.45 * x + r.b.cx; y = 0.45 * y + r.b.sy; } }   // a skid shoves plates over the next one along: the front edge goes up
  const tx = x - w * y, ty = y + w * x, l = Math.sqrt(tx * tx + ty * ty) || 1; return a + s * clamp(((u - o.u) * tx + (v - o.v) * ty) / l / (P.polygons.S * 0.5), -1, 1);
}
export function coldDepth(W, K, u, v, d, ds, shake) {
  const pl = plate(W, K.own, u, v, d), skin = Math.min(P.layers.thaw, P.plate.skin * (coldCut(W, u, v, 1) + Math.max(0, pl.mid - 3))), hot = hotCut(W, K, u, v), g = P.gap, open = shake > 0.3 ? (shake - 0.3) / 0.7 : 0;
  const wide = open > 0 && K.e < K.hw * g.open * open, other = wide ? plate(W, K.own === K.A ? K.B : K.A, u, v, d) : null;   // a split wedge falls with the polygon beyond it, so the wall is clean
  const groove = Math.max(ds, pl.ledge, other ? other.ledge : 0);
  if (pl.gone || (other && other.gone)) { const p = P.plate, e = d - p.ledge * bigCut(W, u, v) + p.ledge * bigCut(W, K.own.big.u, K.own.big.v);   // the floor under a big blow: part bowl, part whole plates broken off at their own depth
    return { D: Math.sqrt(e * e + pl.Z * pl.Z) + p.step * h1(W.seed + 34, K.own.id) + Math.min(p.stepB, p.stepShare * e) * h1(W.seed + 35, K.own.big.id) + hot + groove, up: 0, gone: true, skin, hot, gap: 0, groove }; }
  const gap = wide ? g.depth * open : 0;
  return { D: Math.min(pl.Z, skin + pl.sag + gap) + hot + groove, up: other && other.ledge > 0 ? 0 : tip(W, K.own, u, v, pl), gone: false, skin, hot, gap, groove };
}
// ---- warm: the headwall eats back round the hearts of the big polygons, so the lip is a row of bites; inside, the floor is gentle, with a mound where each small polygon's heart held out
function biteAt(W, u, v) { const S = P.polygons.SB, j = P.polygons.jitterB, i0 = Math.floor(u / S), j0 = Math.floor(v / S); let bd = 1e18; for (let k = 0; k < 9; k++) { const i = i0 - 1 + k % 3, q = j0 - 1 + (k / 3 | 0), x = (i + 0.5 + j * (h2(W.seed + 11, i, q) - 0.5)) * S - u, y = (q + 0.5 + j * (h2(W.seed + 12, i, q) - 0.5)) * S - v, d = x * x + y * y; if (d < bd) bd = d; } return bd / (P.warm.biteR * P.warm.biteR); }
function tongueAt(W, b, u, v) {   // 0 to 1: how much of a mud tongue lies here. One tongue in each slice of the hole, straight in from the lip, with its own width, length and round toe
  const x = u - b.u, y = v - b.v, s = W.seed + 41 + b.n * 7, big = Math.max(1, b.R / 520), T = P.warm.tongueW * big; let along, across, i;
  if (b.shape === 'round') {
    const N = Math.max(3, Math.floor(b.R * 6.283 / P.warm.tongueS / big)), m = Math.abs(x) + Math.abs(y) || 1, p = y >= 0 ? 1 - x / m : 3 + x / m;   // p: 0 to 4 once round, without trigonometry
    i = Math.min(N - 1, Math.floor(p * N / 4)); const c = (i + 0.35 + 0.3 * h2(s, i, 1)) * 4 / N, cx = c < 2 ? 1 - c : c - 3, cy = c < 2 ? 1 - Math.abs(cx) : Math.abs(cx) - 1, l = Math.sqrt(cx * cx + cy * cy); along = (x * cx + y * cy) / l; across = (y * cx - x * cy) / l;
  } else { const a = x * b.cx + y * b.sy, c = -x * b.sy + y * b.cx, S = P.warm.tongueS * 0.7; i = Math.floor(a / S) * 2 + (c > 0 ? 1 : 0); across = a - (Math.floor(a / S) + 0.35 + 0.3 * h2(s, i, 1)) * S; along = Math.abs(c); }
  if (h2(s, i, 2) > 0.72) return 0; const w = T * (0.65 + 0.7 * h2(s, i, 3)) * Math.min(1, b.R / 300), toe = b.R * (0.3 + 0.4 * h2(s, i, 4)) + w, e = Math.min(0, along - toe), bend = 0.25 * w * noise2(along + i * 91, 0, 90, s), q = Math.sqrt(e * e + (across + bend) * (across + bend)) / (w * (along > toe ? 0.72 + 0.28 / (1 + (along - toe) / w) : 1));
  return q < 1 ? smooth((1 - q) / 0.4) : 0;
}
// The raised edge, mild: a low roll of thawed turf just outside the slump, and for a skid a lip along both sides and a bow wave where it stopped. Only on ground nobody has dug.
const torn = (W, u, v) => { for (const b of W.records) if (b.shape === 'skid') { const f = W.inBlow(b, u, v), p = f.past + 0.32 * f.across * f.across; if (f.past > 0.3 ? p < 1.62 + 0.25 * noise2(u, v, 60, W.seed + 60) : f.q < 1.2) return true; } return false; };   // the inner face of the wave is bare mud, the outer still has its turf
function roll(W, u, v, s, g) {
  const e = P.roll; let best = 0;
  for (let i = 0; i < W.records.length; i++) {
    const b = W.records[i]; if (b.hot || b.D < P.plate.soft || b.shape === 'line' || b.shape === 'body') continue; const f = W.inBlow(b, u, v); if (f.q <= 1 || f.q > 4) continue; let h = 0;
    if (b.shape === 'round') { const x = (s + e.wide) / e.wide; if (g > 0 && f.q < 1.8 && s <= 0 && x > 0) h = smooth(g / 0.2) * Math.min(e.high, b.D * 0.3) * Math.sqrt(1 - (2 * x - 1) * (2 * x - 1)) * smooth((f.q - 1) / 0.1); }
    else {
      const m = f.across / (1.35 + 0.3 * Math.max(0, f.past)), side = f.past > 0.8 ? 0 : (f.q - 1) / 0.5;
      if (side > 0 && side < 1 && f.along > 0) h = e.lip * f.k * smooth(f.along / 0.2) * smooth((0.8 - f.past) / 0.6) * Math.sqrt(1 - (2 * side - 1) * (2 * side - 1)) * (0.75 + 0.35 * noise2(u, v, 80, W.seed + 44));
      if (f.past > 0 && m * m < 1) { const p = f.past + 0.32 * f.across * f.across + 0.12 * noise2(u, v, 90, W.seed + 45); for (let n = 0; n < 3; n++) { const c = 1.26 + n * 0.9 + (n ? 0.25 : 0), y = (p - c) / (n ? 0.54 - 0.12 * n : p < c ? 0.46 : 0.95); if (y * y < 1) h = Math.max(h, b.D * e.bow * (n ? 0.36 / n : 1) * Math.sqrt(1 - y * y) * (1 - m * m)); } }   // the bow wave, then two ripples in the turf ahead of it
    }
    for (let j = 0; j < W.records.length; j++) if (j !== i) { const c = W.records[j], q = W.inBlow(c, u, v).q; h *= smooth((q - 1 - (c.shape === 'round' ? P.warm.ext : 0)) / 0.2); }
    best = Math.max(best, h);
  }
  return best;
}
export function warmDepth(W, K, u, v, d, ds, shake) {
  const w = P.warm, smear = ds * P.skid.mild; let g = 0, dw = 0, tongue = 0, high = 0;
  for (const b of W.records) {
    if (b.shape === 'skid') continue; const f = W.inBlow(b, u, v), k = clamp((b.D * f.k - 12) / 20, 0, 1); if (k <= 0 || f.q > 1.6) continue;
    g += Math.max(0, (1 - f.q) * b.R + Math.min(w.ext * b.R, w.extMax)) / Math.min(w.bite, w.biteShare * b.R) * k;
    const t = tongueAt(W, b, u, v), D = w.deep * b.D * f.k * bowl(f.q / w.wide, 1); dw += D - Math.min(D * 0.5, w.tongue * t); tongue = Math.max(tongue, t); high = Math.max(high, smooth((f.q - 0.6) / 0.5));
  }
  const s = g > 0 ? (g - biteAt(W, u, v)) * 100 : -1, skin = Math.min(P.layers.thaw, P.plate.skin * d), t = 1 - K.e / (K.hw * 1.8), sag = t > 0 ? 16 * shake * smooth(t) * (1 - smooth(ds / 50)) : 0; let D = skin + sag;
  if (s <= 0) return { D: D + smear, up: roll(W, u, v, s, g), slump: 0, tongue: 0, skin, sag, smear };
  const r2 = ((u - K.A.u) * (u - K.A.u) + (v - K.A.v) * (v - K.A.v)) / (w.moundR * w.moundR * P.polygons.S * P.polygons.S), m = r2 < 1 ? w.mound * (1 - r2) * (0.4 + 0.6 * h1(W.seed + 43, K.A.id)) * (1 - clamp(dw / 62, 0, 1)) : 0;
  return { D: Math.max(D, w.head * Math.min(1, s / w.ramp) + dw - m) + smear, up: 0, smear, slump: Math.min(1, s / w.ramp), tongue, skin, sag, mound: m, high };
}
function lay(W, K, u, v, t) {   // the whole answer at a point: how far down (D) and how far up (up), cold and mild
  const shake = shakeAt(W, u, v), d = coldCut(W, u, v), ds = skidCut(W, u, v), c = t < 1 ? coldDepth(W, K, u, v, d, ds, shake) : null, w = t > 0 ? warmDepth(W, K, u, v, d, ds, shake) : null;
  const flat = ds > 0 ? smooth(ds / 24) * (reliefAt(W, K) + P.relief.troughB) : 0;   // the body planes its floor flat, down to the bottom of the troughs
  return { shake, d, ds, c, w, D: (!w ? c.D : !c ? w.D : mix(c.D, w.D, t)) + flat, up: !w ? c.up : (c ? mix(c.up, w.up, t) : w.up) + t * smooth(w.up / 9) * Math.max(0, -reliefAt(W, K)) };   // a roll of turf fills the troughs it lies on
}
function ground(W, u, v) { const K = cells(W, u, v), a = lay(W, K, u, v, thawed(W)); return W.base(u, v) + reliefAt(W, K) + a.up - a.D; }   // just the height, for the water's sills
// ---- standing water: one flat level a blow, worked out from the place and the list only (once for each blow, not for each point).
const LV = new WeakMap();
function levels(W) {
  if (LV.has(W)) return LV.get(W); const t = thawed(W), fillOf = (b) => mix(b.hot ? P.water.hot : P.water.cold, P.water.warm, t) * (0.6 + 0.8 * (W.climate.wet === undefined ? 0.5 : W.climate.wet));
  const L = W.records.map((b) => { const a = W.base(b.u, b.v), low = b.shape === 'round' ? a : Math.min(a, W.base(b.u + b.cx * b.len, b.v + b.sy * b.len)), skid = b.shape === 'skid', c = Math.sqrt(b.D * b.D + P.plate.Z * P.plate.Z * (b.hot || skid ? 0 : 1)), deep = mix(c, skid ? P.skid.mild * b.D : P.warm.head + P.warm.deep * b.D, t); return b.D < P.plate.soft ? (t > 0.5 ? a - P.water.print : -1e9) : skid && t <= 0.5 ? -1e9 : low - deep * (1 - fillOf(b)); });   // warm: a footprint in the thawed skin fills by seepage; cold: it stays dry
  const on = (b, x, y) => { const s = clamp((x - b.u) * b.cx + (y - b.v) * b.sy, 0, b.len); return [b.u + s * b.cx, b.v + s * b.sy]; };   // the nearest place on a blow's own line
  const out = L.map((l, i) => { W.records.forEach((c, j) => {   // two holes that meet: the higher pond runs down to the sill between them, looked at in three places. Mud dams at the highest, broken plates leak at the lowest
    const b = W.records[i]; if (j === i || L[j] < -1e8 || L[j] >= l) return; const q = on(b, c.u, c.v), p = on(c, q[0], q[1]), x = p[0] - q[0], y = p[1] - q[1]; if (Math.sqrt(x * x + y * y) > (b.R + c.R) * 1.5) return;
    const mud = t > 0.5; let sill = mud ? -1e9 : 1e9; for (let n = -1; n < 2; n++) { const m = clamp(b.R / (b.R + c.R) + n * 0.12, 0, 1); const s = ground(W, q[0] + m * x, q[1] + m * y); sill = mud ? Math.max(sill, s) : Math.min(sill, s); } l = Math.min(l, Math.max(L[j], sill)); }); return l; });
  LV.set(W, out); return out;
}
const turf = (W, K, u, v) => (K.e < K.hw * 1.5 ? C.sedge : h1(W.seed + 51, K.A.id) + 0.35 * noise2(u, v, 70, W.seed + 52) < 0.42 ? C.turfB : C.turfA);

const scorch = (W, u, v) => { for (const b of W.records) if (b.hot && W.inBlow(b, u, v).q < 1.45 + 0.25 * noise2(u, v, 40, W.seed + 58)) return true; return false; };

export function breakAt(W, u, v) {
  const K = cells(W, u, v), H = W.base(u, v) + reliefAt(W, K), t = thawed(W);
  let D = 0, up = 0, mat = turf(W, K, u, v), crack = 0, wet = null, wetMat = t > 0.5 ? C.pond : C.glaze, slump = false, ploughed0 = false, shook = 0;
  if (W.records.length) {
    const a = lay(W, K, u, v, t), c = a.c, w = a.w; D = a.D; up = a.up; shook = a.shake; ploughed0 = a.ds > 1; if (t > 0.5 && !ploughed0) for (const b of W.records) if (b.shape === 'skid' && W.inBlow(b, u, v).q < 1.9) ploughed0 = true;
    if (t < 0.5) { if (c.gone || c.skin > 3 || c.hot > 1 || c.gap || c.groove > 3) { mat = null; if ((c.gone || c.groove > 14) && c.hot < 1 && under(W, K, u, v, D, t) === C.lens) mat = C.floorLens; } else if (a.shake > 0.04 && K.e < P.gap.line && h1(W.seed + 55, K.A.id ^ K.B.id) < a.shake * 2) crack = 1; }
    else if (w.slump) mat = w.slump < 1 ? null : w.tongue > 0.3 ? (noise2(u, v, 46, W.seed + 56) + 0.9 * w.high > 0.62 ? C.turfB : C.mud) : w.mound > 7 ? C.mound : C.mudWet; else if (w.smear > 2) mat = C.mudWet; else if (w.up > 3 && torn(W, u, v)) mat = noise2(u, v, 40, W.seed + 59) > 0.35 ? C.turfB : C.mud; else if (w.skin > 3) mat = C.peat;
    if (t < 0.5 ? c.groove > 8 : w.smear > 4) for (const b of W.records) if (b.shape === 'skid' && scrapeOf(b, W.inBlow(b, u, v), W.seed)) mat = t < 0.5 ? C.scrape : C.mud;   // straight scrape lines along the floor
    slump = !w || w.slump > 0 || w.skin > 6 || w.smear > 6; if (mat && (c ? !c.gone && c.hot < 1 : !w.slump) && scorch(W, u, v)) mat = C.scorch;
  }
  const h = H + up - D, L = levels(W);
  if (slump) for (let i = 0; i < L.length; i++) { const f = W.inBlow(W.records[i], u, v); if (f.q < 1 + P.warm.ext && L[i] > h && (wet === null || L[i] < wet)) wet = L[i]; }
  if (wet === null && D < 1 && up < 1 && shook < 0.35 && h1(W.seed + 27, K.A.id) < P.relief.lowShare) { const l = W.base(K.A.u, K.A.v) - 2; if (l > h && K.e > 20) { wet = l; wetMat = C.pond; } }
  if (wet === null && t > 0.5 && up < 1 && !ploughed0 && K.wide && K.e < K.hw * 0.8 && noise2(u, v, 420, W.seed + 57) > -0.1) wet = h + 2.5;   // warm: the wide troughs stand full of water
  let p = wet === null || wet < h ? piece(W, u, v, t) : null; if (t < 0.5) { const s = tiles(W, u, v); if (s && H + s.h - h > 1 && (!p || H + s.h - h > p.h)) { p = { h: H + s.h - h, mat: s.mat, th: s.th }; if (wet < H + s.h) wet = null; } }
  return { h, mat, crack, piece: p ? p.h : 0, pmat: p ? p.mat : null, pmatAt: p && p.th ? (z) => { const y = h + p.h - z; return y < 5 ? p.mat : y < 13 ? (p.mat === C.frozenB || p.mat === MAT.wedge ? C.frozenA : C.peat) : y > p.th ? C.gap : y > p.th * 0.55 && y < p.th * 0.55 + 4 ? C.lens : C.frozenA; } : null, wet, wetMat };
}
// The pile at a skid's blunt end: broken plates shoved over each other like roof tiles, row on row, each riding up over the one ahead. The rows bow forward. Two rows are looked at.
function tiles(W, u, v) {
  let best = null; const T = P.tiles, clear = (b, a, c, r) => { const x = b.u + a * b.cx - c * b.sy, y = b.v + a * b.sy + c * b.cx; for (const o of W.records) if (o !== b && W.inBlow(o, x, y).q < 1.05 + r / o.R) return false; return true; }, put = (H, th, k) => { if (!best || H > best.h) best = { h: H, th, mat: k < 0.3 ? C.turfA : k < 0.46 ? C.turfB : k < 0.62 ? MAT.wedge : k < 0.78 ? C.frozenA : C.frozenB }; };
  for (const b of W.records) {
    if (b.shape !== 'skid') continue; const f = W.inBlow(b, u, v), R = b.R, c = f.across * R, s = f.a - b.len + 0.3 * c * c / R, sd = W.seed + 301 + b.n * 13, S = T.row * R, len = S * T.lap; if (f.a < 0.1 * b.len || s > 2.8 * R || Math.abs(c) > 2 * R) continue;
    const i0 = cell1(s, S, 0.5, sd)[0], w = R * (1 - f.along / 3), g = c < 0 ? 1 : 2;
    for (let n = 0; n < 2; n++) {
      const i = i0 - n, lo = S * (i + 0.5 * (h1(sd, i) - 0.5));
      if (s > -0.75 * R) {   // the pile
        const off = h1(sd + 1, i) * 500, [j, a0, a1] = cell1(c + off, T.wide * R, 0.6, sd + 2 + i), cm = (a0 + a1) / 2 - off, half = (a1 - a0) / 2, x = c - cm, h = (m) => h3(sd + 3, i, j, m), l = len * (0.75 + 0.4 * h(1)), y = s - lo - x * (h(2) - 0.5) * 0.7, p = (lo + l / 2 - T.at * R) / (T.long * R), m = cm / (1.5 * R), E = (1 - p * p) * (1 - m * m);
        if (y >= 0 && y <= l && Math.abs(x) <= half - 2.5 && p * p < 1 && m * m < 1 && E > 0.1 && h(3) < 0.5 + 1.2 * E && clear(b, lo + l / 2 + b.len - 0.3 * cm * cm / R, cm, half)) put(b.D * T.high * E * (0.8 + 0.4 * h(4)) + (y / l) * S * T.pitch * (0.7 + 0.6 * h(5)) + x * (h(6) - 0.5) * 0.45, 0.24 * R, h(7));
      }
      if (s < 0.2 * R) {   // along each side: one plate to a row, lapped the same way, leaning out, bigger and more of them toward the end
        const e = clamp((lo + b.len) / b.len, 0, 1), h = (m) => h3(sd + 4 + g, i, g, m), size = 0.55 + 0.6 * e, l = len * size * (0.8 + 0.4 * h(1)), cm = w * (1.12 + 0.2 * h(2)), x = Math.abs(c) - cm, half = R * T.side * size * (0.7 + 0.5 * h(3)), y = s - lo - x * (h(4) - 0.2) * 0.8;
        if (e > 0.14 && y >= 0 && y <= l && Math.abs(x) <= half && h(5) < 0.25 + 0.8 * e && clear(b, lo + l / 2 + b.len - 0.3 * cm * cm / R, cm * (g === 1 ? -1 : 1), half)) put(b.D * T.high * 0.5 * e * (0.6 + 0.6 * h(6)) + (y / l) * S * T.pitch * size * (0.7 + 0.6 * h(8)) - x * 0.35, 0.2 * R, h(7));
      }
    }
  }
  return best;
}
// ---- what is under the ground
export function matAt(W, u, v, z) {
  const K = cells(W, u, v), H = W.base(u, v) + reliefAt(W, K), t = thawed(W); let y = H - z;
  if (!W.records.length) return under(W, K, u, v, y, t);
  if (t >= 0.5) return under(W, K, u, v, y + lay(W, K, u, v, t).up, t);
  const d = coldCut(W, u, v), of = (o) => { const pl = plate(W, o, u, v, d); return pl.gone || pl.ledge > 0 ? null : y + tip(W, o, u, v, pl) - pl.sag; }; let mine = of(K.own);   // a leaning plate carries its layers with it
  if (K.e < 12 && (mine === null || mine < -0.5)) { const o = K.own === K.A ? K.B : K.A, x = of(o); if (x !== null && x > -0.5) { K.own = o; mine = x; } }   // in the air beside a wall: this is the wall's own plate
  return under(W, K, u, v, mine === null ? y : mine, t);
}
function under(W, K, u, v, y, t) {
  const l = P.layers, thaw = l.thaw * (1 + 1.4 * t);
  if (y < l.turf) return turf(W, K, u, v); if (y < thaw) return C.peat;
  const x = K.hw * (1 - (y - thaw) / K.Z); if (K.e < x) return Math.floor(K.e / 3.2) & 1 ? MAT.iceDeep : MAT.wedge;   // clear ice with upright bands
  if (y > l.lensZ) return C.deep;
  const s = y + 7 * noise2(u, v, 90, W.seed + 61) + 9 * h1(W.seed + 62, K.own.id), S = l.lensS * (1 + y / 160), [i, lo] = cell1(s, S, 0.7, W.seed + 63);
  return s - lo < l.lensT * (1 + y / 200) ? C.lens : i & 1 ? C.frozenA : C.frozenB;
}
// ---- thrown blocks: their places belong to the ground, so a later blow adds blocks and never moves one. Turf or ice on top, frozen soil on the sides.
function piece(W, u, v, t) {
  let best = null; const p = P.pieces;
  for (let g = 0; g < 3; g++) {
    const S = p.grid[g], i = Math.floor(u / S), j = Math.floor(v / S), s = W.seed + 71 + g * 11, cu = (i + 0.32 + 0.36 * h3(s, i, j, 1)) * S, cv = (j + 0.32 + 0.36 * h3(s, i, j, 2)) * S; let share = 0, inside = false, grow = 0, way = null;
    for (const b of W.records) { if ((b.R < p.minR[g] && b.shape !== 'skid') || b.hot) continue; const f = W.inBlow(b, cu, cv), q = f.q; if (b.shape === 'skid') { const o = looseOf(f); if (o) { share = Math.max(share, o.share * p.skidShare[g] * (1 - 0.8 * t)); if (o.size > grow || (o.size === grow && way && b.n < way.n)) { grow = o.size; way = b; } } continue; } if (q > p.reach || (b.shape === 'body' && f.k < 0.1)) continue; if (q < 0.55) inside = true; else share = Math.max(share, q < 1 ? 0.45 * smooth((q - 0.55) / 0.35) : p.share[g] / (q * q * q)); }
    if (inside || h3(s, i, j, 3) > share) continue;
    const a0 = h3(s, i, j, 4) - 0.5, a1 = h3(s, i, j, 10) - 0.5, al = Math.sqrt(a0 * a0 + a1 * a1) + 1e-9, ca = a0 / al, sa = a1 / al, x = (u - cu) * ca + (v - cv) * sa, y = -(u - cu) * sa + (v - cv) * ca, R0 = S * (0.16 + 0.12 * h3(s, i, j, 5)) * (grow || 1);
    if (x * x + y * y > R0 * R0 * 2) continue; const L = Math.min(R0, cells(W, cu, cv).e * 0.95); if (L < 5) continue;   // a block lies wholly on one polygon, never across a step
    const e = Math.min(L - Math.abs(x), L * 0.8 - Math.abs(y), L * 1.25 - Math.abs(x * 0.6 + y * 0.8), L * 1.2 - Math.abs(x * 0.75 - y * 0.66)); if (e < 0) continue;   // eight sides, uneven
    const T = Math.min(P.plate.Z, L * (0.55 + 0.35 * h3(s, i, j, 6))) * (1 - 0.45 * t), h = T + (x * (h3(s, i, j, 7) - 0.5) + y * (h3(s, i, j, 8) - 0.5)) * 0.7 + (way ? Math.max(-0.4 * T, ((u - cu) * way.cx + (v - cv) * way.sy) * 0.45) : 0), r = h3(s, i, j, 9);
    if (!best || h > best.h) best = { h, mat: e < Math.max(2.5, L * 0.16) ? C.frozenA : r < 0.4 ? turf(W, { e: 99, hw: 1, A: { id: i * 31 + j } }, u, v) : r < 0.62 ? MAT.wedge : C.frozenB };
  }
  for (const b of W.records) if (b.shape === 'body') { const f = W.inBlow(b, u, v), r = P.pieces.roll; if (f.along > 0.6 && f.q > 0.92 && f.q < 0.92 + r.wide) { const s = 1 - Math.abs((f.q - 0.92) / r.wide * 2 - 1), h = r.high * Math.sqrt(s) * smooth((f.along - 0.6) / 0.3); if (h > 2 && (!best || h > best.h)) best = { h, mat: f.q < 0.92 + r.wide * 0.4 ? C.peat : C.turfB }; } }   // the torn skin, rolled up where the body stopped
  return best;
}
