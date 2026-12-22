// A sheet of ice floating on water. The rule: a floating plate breaks by bending, so each blow draws spokes from where it lands and straight cracks across them, one bending length apart.
// The bending length comes from the sheet's thickness, not from the blow: a bigger blow makes more rings of plates, never bigger plates. A plate comes loose, or goes, by the push of all the blows at its middle.
// Every blow has its own web of cracks; a place is water if ANY web says so. That makes the order of the blows nothing, and the ground can only go down: sheet, then plate, then water.
import fs from 'node:fs';
import { h1, h2, h3, cell1, clamp, mix, smooth, noise2, inBlow, looseOf, scrapeOf } from '../lib/world.mjs';
import { MAT } from '../lib/names.mjs';
export const P = JSON.parse(fs.readFileSync(new URL('../rules/ice.json', import.meta.url), 'utf8'));
export const steep = 1;
const S = P.sheet, F = P.surface, B = P.bend, K = P.break, L = P.plate, C = P.crack, Z = P.skid;
const COL = { white: [240, 246, 248], bubbly: [212, 230, 238], bare: [172, 206, 222], bareB: [184, 214, 228], bareC: [160, 198, 216], bandA: [150, 194, 214], bandB: [118, 170, 198], algae: [122, 136, 104], skin: [36, 62, 80], shelf: [92, 166, 184], melt: [120, 184, 206], mud: [62, 66, 70], crack: [110, 160, 190], polish: [146, 190, 211], gap: [88, 128, 152] };

// ---- the sheet: how thick, and how high it stands. Pure functions of the place. climate.ice overrides the thickness (an old, thick floe).
const cold = (W) => (W.climate && W.climate.cold !== undefined ? W.climate.cold : 1);
const thick0 = (W) => (W.climate && W.climate.ice) || mix(S.thickWarm, S.thickCold, cold(W));
function ridge(W, u, v) {   // 0 to 1: how much of a pressure ridge is here. A band of even width along the zero line of a slow noise, broken into lengths by another
  const z = noise2(u, v, F.ridgeScale, W.seed + 11); if (Math.abs(z) > 0.12) return 0;
  const x = (noise2(u + 40, v, F.ridgeScale, W.seed + 11) - z) / 40, y = (noise2(u, v + 40, F.ridgeScale, W.seed + 11) - z) / 40, n = Math.abs(z) / (F.ridgeWidth * Math.sqrt(x * x + y * y) + 1e-6); if (n >= 1) return 0;   // over its slope: the distance to the line
  return (1 - n) * clamp(0.5 + 1.6 * noise2(u, v, F.ridgeScale * 0.45, W.seed + 13), 0, 1);
}
export const thickAt = (W, u, v) => Math.max(S.min, thick0(W) * (1 + S.uneven * noise2(u, v, S.unevenScale, W.seed + 17)) + F.keel * F.ridge * ridge(W, u, v));
const snowAt = (W, u, v) => { const a = (u * W.jc + v * W.js) / F.snowStretch, b = -u * W.js + v * W.jc; return noise2(a, b, F.snowScale, W.seed + 19) - F.snowFrom; };
function heap(W, u, v) {   // the ridge's blocks: uneven rows of uneven lengths, each with its own height, tip and shade
  const s = F.block, y = v - u * 0.4, J = cell1(y, s, 0.7, W.seed + 27), j = J[0], x = u + v * 0.4 + h1(W.seed + 28, j) * 900, I = cell1(x, s * 1.4, 0.8, W.seed + 31 + j), i = I[0], g = W.seed + 29;
  return { h: F.ridge * (0.35 + 0.65 * h3(g, i, j, 1)), tip: F.block * 0.9 * (((x - I[1]) / (I[2] - I[1]) - 0.5) * (h3(g, i, j, 2) - 0.5) + ((y - J[1]) / (J[2] - J[1]) - 0.5) * (h3(g, i, j, 3) - 0.5)), shade: h3(g, i, j, 4) };
}
export function H0(W, u, v) {
  let h = thick0(W) * S.above + F.swell * noise2(u, v, F.swellScale, W.seed + 23) + F.snow * clamp(snowAt(W, u, v) * 8, 0, 1);
  const r = ridge(W, u, v);
  if (r > 0) { const k = heap(W, u, v); h += k.h * r + k.tip * smooth(r * 2); }
  return h;
}
// The sheet from the top down: white bubbly ice, then a band for each season it grew, a brown-green foot where things live, then water, then the bed.
export function sheetMat(W, u, v, d, T) {
  if (d < T * 0.16) return COL.bubbly;
  if (d > T * 0.93) return COL.algae;
  const i = cell1(d, 15, 0.7, W.seed + 37)[0];
  return i & 1 ? COL.bandB : h1(W.seed + 41, i) < 0.3 ? COL.bubbly : COL.bandA;
}
export function matAt(W, u, v, z) {
  const d = W.H0(u, v) - z, T = thickAt(W, u, v);
  if (d < 6 && ridge(W, u, v) > 0.12) { const c = heap(W, u, v).shade; return c < 0.4 ? COL.bandA : c < 0.75 ? COL.bareB : COL.bubbly; }
  if (d < 2.5 && snowAt(W, u, v) > 0.06) return MAT.snow;
  if (d <= T) return sheetMat(W, u, v, d, T);
  return z > S.bed ? MAT.water : COL.mud;
}
export function lobe(W, b, u, v) { return b.hot ? 1 + P.melt.lobe * noise2(u + b.n * 911, v - b.n * 577, b.R * P.melt.lobeScale, W.seed + 97) : 1; }   // only a melted slot has a wandering edge

// ---- what the blows ask at a place, summed: push (breaks plates), dent (bruises), melt (beams)
const own = (W, b) => {   // a blow's own constants, from the sheet where it lands: thickness, bending length, how many spokes
  const m = W._ice || (W._ice = new Map()); let o = m.get(b); if (o) return o;
  const g = B.snap, long = b.shape === 'line' || b.shape === 'skid', i = !long, u = i ? (Math.floor(b.u / g) + 0.5) * g : b.u, v = i ? (Math.floor(b.v / g) + 0.5) * g : b.v;   // the web's middle keeps to a fine grid, so blows on the same spot share one web instead of drawing a new one each time
  const T = thickAt(W, u, v), l = B.c * Math.sqrt(T) * Math.sqrt(Math.sqrt(T)), ratio = b.D * Z.opens / T, s = b.shape === 'skid' ? K.gone * ratio : b.D / T * (b.type === 'body' ? K.body : 1), n = clamp(Math.floor(B.spokesFrom + B.spokesPer * Math.sqrt(s)), B.spokesMin, B.spokesMax), id = Math.floor(h3(W.seed + 101, Math.floor(u), Math.floor(v), n) * 1e9);
  o = { u, v, T, l, s: Math.min(K.cap, s), n, id, turn: h1(id, 3) * 4, ratio, open: smooth((ratio - 0.88) / 0.24), gouge: Math.min(b.D * Z.gouge, T * Z.gougeMost) }; m.set(b, o); return o;   // a skid: ratio 1 is where the sheet opens; open 0 to 1 is how far it has gone from a gouge to a lane
};
function ask(W, u, v, web = -1) {   // web: also add up the push of the blows that share this web
  let push = 0, mine = 0, dent = 0, melt = 0, scrape = 0, bruise = 0, gouge = 0;
  for (const b of W.records) {
    const f = W.inBlow(b, u, v), w = b.shape === 'body' ? 1 - 0.55 * f.along : 1, o = own(W, b), r = f.q * b.R * w;
    if (b.hot) { if (f.q < 1) { const a = 1 - f.q * f.q; melt += b.D * f.k * a * a; } continue; }
    if (b.shape === 'skid') {   // it pushes sideways more than down: the same all over its floor, fading past its sides
      const p = o.s * (1 - Z.slows * f.along) * clamp((Z.fadeTo - f.q) / (Z.fadeTo - 0.9), 0, 1); push += p; if (o.id === web) mine += p;
      if (f.q < 1) gouge += o.gouge * f.k * (1 - f.q * f.q * f.q * f.q); continue;
    }
    const q = r / (b.R * w + B.reach * o.l), weak = o.s < P.bruise.below; if (q < 1) { const p = o.s * f.k * (1 - q) * (b.shape === 'line' ? 1 : 1 - q); push += p; if (o.id === web) mine += p; }   // a long blow bends the sheet like a beam, so its push falls off more slowly
    const wq = weak ? Math.sqrt((u - o.u) * (u - o.u) + (v - o.v) * (v - o.v)) / b.R : 1; if (wq < 1) { const a = 1 - wq; dent += b.D * f.k * a * a; bruise += a; }
    if (b.shape === 'body' && f.q < P.slide.wide) scrape += P.slide.deep * (1 - f.q / P.slide.wide * f.q / P.slide.wide) * clamp(6 * (1 - f.along), 0, 1);
  }
  return { push, mine, dent, melt, scrape, bruise, gouge };
}

// ---- one blow's web of cracks. Returns the cell a place is in: four straight sides (as inward normals and offsets), its middle, its name, and which sides are spokes.
// Angles without trigonometry: 0 to 4 round the square, good enough because the spokes are uneven anyway.
const turnOf = (x, y) => { const s = Math.abs(x) + Math.abs(y) || 1; return y >= 0 ? (x >= 0 ? y / s : 1 - x / s) : (x < 0 ? 2 - y / s : 3 + x / s); };
function dirOf(a, k = 1) { a -= 4 * Math.floor(a / 4); const i = Math.floor(a), f = a - i, x = i === 0 ? 1 - f : i === 1 ? -f : i === 2 ? f - 1 : f, y = i === 0 ? f : i === 1 ? 1 - f : i === 2 ? -f : f - 1, l = Math.sqrt(x * x + y * y); return [x / l * k, y / l * k, k]; }
function webRound(o, x, y) {
  const a = turnOf(x, y) + o.turn, n = o.n, st = 4 / n, long = (j) => 1 + B.uneven * (h2(o.id, 7, j) - 0.5), edge = (i) => st * (i + B.spoke * (h2(o.id, 11, ((i % n) + n) % n) - 0.5));
  let t = a - 4 * Math.floor(a / 4), i = Math.floor(t / st); if (t < edge(i)) i--; else if (t >= edge(i + 1)) i++;
  let lo = edge(i), hi = edge(i + 1), loId = ((i % n) + n) % n, hiId = (loId + 1) % n, id = loId + 1, loS = 1, hiS = 1, A = dirOf(lo - o.turn, long(loId)), Z = dirOf(hi - o.turn, long(hiId)), inner = 0, E = B.fork, pn = null, nx, ny, ap, g, fine = 1;
  for (let k = 0; ; k++, fine /= 2) {
    const ex = Z[1] - A[1], ey = A[0] - Z[0], len = Math.sqrt(ex * ex + ey * ey), det = A[0] * Z[1] - A[1] * Z[0]; nx = ex / len; ny = ey / len; ap = det / len * o.l; g = (nx * x + ny * y) / ap;
    if (g < E || k > 6) break;
    pn = [nx, ny, -E * ap]; inner = E; E *= 2;                                             // past the fork: the spoke pair splits in two
    const m = (lo + hi) / 2 + 0.35 * (hi - lo) * (h2(o.id, 13, id) - 0.5), M = dirOf(m - o.turn, (A[2] + Z[2]) / 2 * (1 + (0.22 * h2(o.id, 7, id) - 0.03) * fine)), nm = 1000 + id;
    if (M[0] * y - M[1] * x >= 0) { lo = m; A = M; loId = nm; loS = 0; id = id * 2 + 1; } else { hi = m; Z = M; hiId = nm; hiS = 0; id *= 2; }
    if (id > 1e8) id = Math.floor(h1(o.id, id) * 1e6);
  }
  const at = (k) => (k <= inner ? inner : k >= E ? E : k + B.ring * (h3(o.id, 17, id, k) - 0.5));
  let k = Math.max(inner, Math.floor(g)); if (k > inner && g < at(k)) k--; else if (k + 1 < E && g >= at(k + 1)) k++;
  const g0 = at(k), g1 = at(k + 1), gm = k === 0 ? g1 * 0.62 : (g0 + g1) / 2, sx = (A[0] + Z[0]) / 2, sy = (A[1] + Z[1]) / 2;
  const sides = [[-A[1] / A[2], A[0] / A[2], 0, loId, loS], [Z[1] / Z[2], -Z[0] / Z[2], 0, hiId, hiS], [-nx, -ny, g1 * ap, -1, 0]];
  if (k > 0) sides.push(k <= inner && pn ? [pn[0], pn[1], pn[2], -1, 0] : [nx, ny, -g0 * ap, -1, 0]);
  return { x: gm * o.l * sx, y: gm * o.l * sy, sides, id: h3(o.id, id, k, 5), ring: k };
}
function webLine(o, b, a, c) {   // a long blow breaks the sheet like a ship's track: cross cracks that lean forward, and rows of plates on both sides
  const s = c < 0 ? -1 : 1, y = Math.abs(c), lean = 0.35, len = Math.sqrt(1 + lean * lean), st = 1.25 * o.l, A = cell1(a - lean * y, st, B.spoke, o.id + (s > 0 ? 19 : 23));
  const am = a - lean * y - (A[1] + A[2]) / 2, slope = (k) => (k <= 0 ? 0 : 0.55 * (h3(o.id, 37 + s, A[0], k) - 0.5)), mid = (k) => (k <= 0 ? 0 : o.l * (k - 0.42 + B.ring * 0.8 * (h3(o.id, 29 + s, A[0], k) - 0.5))), at = (k) => mid(k) + slope(k) * am;
  let k = Math.floor(y / o.l + 0.42); if (k > 0 && y < at(k)) k--; else if (y >= at(k + 1)) k++;
  const m0 = mid(k), m1 = mid(k + 1), s0 = slope(k), s1 = slope(k + 1), ym = (m0 + m1) / 2, am0 = (A[1] + A[2]) / 2, n0 = 1 + s0 * lean, n1 = 1 + s1 * lean, l0 = Math.sqrt(n0 * n0 + s0 * s0), l1 = Math.sqrt(n1 * n1 + s1 * s1);
  return { x: (A[1] + A[2]) / 2 + lean * ym, y: s * ym, sides: [[1 / len, -lean * s / len, -A[1] / len, A[0], 0], [-1 / len, lean * s / len, A[2] / len, A[0] + 1, 0], [s1 / l1, -s * n1 / l1, (m1 - s1 * am0) / l1, -1, 0], [-s0 / l0, s * n0 / l0, -(m0 - s0 * am0) / l0, k ? -1 : -2, 0]], id: h3(o.id, A[0], k, 31 + s), ring: k };
}

const WHOLE = 0, PLATE = 1, SHELF = 2, WATER = 3;   // how far gone a place is. Each blow's web gives one; the worst wins
export function breakAt(W, u, v) {
  const H = W.H0(u, v), here = ask(W, u, v), T = thickAt(W, u, v), under = Math.max(S.bed + 5, H - T), cd = cold(W), warm = 1 - cd;
  let state = WHOLE, crack = 0, top = H, shade = 0, slab = null, near = false, clean = false, heap = null, skin = null;
  if (here.melt > P.melt.through * T) state = WATER;
  for (const b of W.records) {
    const o = own(W, b), dx = u - b.u, dy = v - b.v, skid = b.shape === 'skid', line = skid || b.shape === 'line', ra = dx * b.cx + dy * b.sy, rc = -dx * b.sy + dy * b.cx, reach = b.R + B.reach * o.l;
    const e0 = b.shape === 'round' ? 0 : clamp(ra, 0, b.len), r = Math.sqrt((ra - e0) * (ra - e0) + rc * rc); if (r > (skid ? Z.far * b.R + 2 * o.l : reach * 2.3 + 2 * o.l)) continue;
    near = true;
    if (b.hot) { crack = Math.max(crack, heatCracks(o, b, ra, rc, r)); continue; }
    if (skid) {
      const g = W.inBlow(b, u, v); if (skidCracks(W, o, b, g, rc)) crack = 1; if (g.q < 1.6 && g.along < 0.45) clean = true;
      const m = shoved(W, b, o, ra, rc, u, v, H); if (m && (!heap || m.top > heap.top)) heap = m;
      const c = skidSkin(W, o, b, g, u, v); if (c) skin = c === 2 || skin === COL.white ? COL.white : COL.polish;
    } else if (b.type !== 'stomp') { const s = thrown(W, b, o, reach, u, v); if (s && (!slab || s.h > slab.h)) slab = s; }
    if (b.shape === 'body') crack = Math.max(crack, chatter(o, b, ra, rc));
    const x = line ? ra : u - o.u, y = line ? rc : v - o.v, c = line ? webLine(o, b, x, y) : webRound(o, x, y), cu = line ? b.u + c.x * b.cx - c.y * b.sy : o.u + c.x, cv = line ? b.v + c.x * b.sy + c.y * b.cx : o.v + c.y;
    const pp = ask(W, cu, cv, o.id), p = Math.min(pp.push, K.help * pp.mine) * o.T / thickAt(W, cu, cv), luck = h1(o.id, Math.floor(c.id * 1e6)) - 0.5, gone = skid ? K.gone * (1 + Z.spread * luck) : mix(K.goneWarm, K.gone, cd) * (1 + K.goneSpread * luck);
    if (p > gone) { state = WATER; continue; }
    const ease = skid ? K.gone * Z.loose : K.loose * (o.s < P.bruise.below ? K.weak : 1) * (1 + K.looseSpread * (h1(o.id, Math.floor(c.id * 1e6) + 7) - 0.5));
    if (p > ease) {   // loose: its own piece, a little smaller than its cell, moved and turned inside its gap. Every side only ever steps inward as the push grows.
      const dmg = clamp((p - ease) / (gone - ease), 0, 1), w = o.l * mix(L.leadMin, L.leadMax, dmg) * (1 + 0.5 * warm), hs = Math.floor(c.id * 1e9), rr = Math.sqrt(c.x * c.x + c.y * c.y) || 1;
      const mx = L.drift * (h1(hs, 1) * 2 - 1) * 0.7 , my = L.drift * (h1(hs, 2) * 2 - 1) * 0.7, tn = L.turn * (h1(hs, 3) * 2 - 1) / (0.6 * o.l), px = x - c.x, py = y - c.y, round = o.l * mix(L.roundCold, L.roundWarm, warm);
      let e1 = 1e9, e2 = 1e9;
      for (const q of c.sides) { const e = q[0] * x + q[1] * y + q[2] - w * Math.max(0.1, 1 + q[0] * mx + q[1] * my + tn * (q[0] * py - q[1] * px)); if (e < e1) { e2 = e1; e1 = e; } else if (e < e2) e2 = e; }
      const e = e1 < round && e2 < round ? round - Math.sqrt((round - e1) * (round - e1) + (round - e2) * (round - e2)) : e1;
      if (e < 0) { state = Math.max(state, -e < mix(L.footWarm, L.footCold, cd) ? SHELF : WATER); continue; }
      if (state < PLATE) state = PLATE;
      const sl = (L.tilt + L.tiltMore * dmg) * (h1(hs, 8) < L.upShare * dmg * 2 ? L.up : 1), lift = skid ? Z.lift * (0.3 + 0.7 * clamp(c.x / b.len, 0, 1)) * (0.5 + h1(hs, 4)) : 0, tx = skid ? 0.6 * lift : sl * (h1(hs, 4) * 2 - 1), ty = skid ? (y < 0 ? -lift : lift) : sl * (h1(hs, 5) * 2 - 1),   // beside a skid every plate is shoved the same way: up at its outer, front corner
        dip = line ? 0 : -sl * 0.5 * (px * c.x + py * c.y) / rr * (h1(hs, 6) * 1.6 - 0.5);
      top += tx * px + ty * py + dip - 2 * dmg; shade = Math.max(shade, h1(hs, 7));
    } else if (!skid || p > K.gone * Z.crackFrom) {   // still part of the sheet: only hairlines, along the spokes and, close in, across them
      for (const q of c.sides) {
        const e = q[0] * x + q[1] * y + q[2]; if (e > C.width) continue;
        let far = 0;
        if (q[3] >= 0) far = q[4] || line ? reach * (C.spokeFrom + C.spokeMore * h2(o.id, 43, q[3])) * (line ? 0.8 : 1) : reach * (C.subFrom + C.subMore * h2(o.id, 43, q[3]));
        else if (q[3] === -2) far = reach * 1.5; else if (p > K.crackFrom) far = r + 40;
        if (r < far && e < C.width * Math.min(1, 0.25 + 0.5 * o.s) * clamp(2.2 * (1 - r / far), 0, 0.8) + 0.9) crack = 1;
      }
    }
  }
  if (!near) return { h: H, mat: null, crack: 0, piece: 0, pmat: null, wet: null };
  if (heap && state !== WHOLE) return heaped(state === PLATE || state === SHELF ? under : S.bed, state === PLATE ? Math.max(top, 0) : 0, heap);
  if (state === WATER) {
    const bit = here.melt < 1 && !clean ? brash(W, u, v, warm) : null; if (bit) return { h: under, mat: null, crack: 0, piece: bit.h - under, pmat: bit.mat, wet: null };
    const freeze = cd > P.skin.coldFrom && Math.max(here.push, here.melt / T * P.skin.hot) < P.skin.openFrom + P.skin.spread * noise2(u, v, P.skin.scale, W.seed + 47);
    return { h: S.bed, mat: null, crack: 0, piece: 0, pmat: null, wet: 0, wetMat: freeze ? COL.skin : MAT.water };
  }
  if (state === SHELF) return { h: under, mat: null, crack: 0, piece: 0, pmat: null, wet: 0, wetMat: COL.shelf };             // the plate's own foot, under the water
  if (state === PLATE) {
    const pm = shade < 0.4 ? COL.bare : shade < 0.75 ? COL.bareB : COL.bareC;
    top -= here.melt; if (top < 0.5) return { h: under, mat: null, crack: 0, piece: 0, pmat: null, wet: 0, wetMat: COL.shelf };   // tipped under: seen through the water
    return { h: under, mat: null, crack: 0, piece: top - under, pmat: pm, wet: null, pmatAt: (z) => (top - z < 3 ? pm : sheetMat(W, u, v, top - z, T)) };   // pmatAt: the plate's own layers, for a drawer that can show them
  }
  const dent = Math.max(Math.min(P.bruise.deep, P.bruise.share * here.dent + here.scrape), Math.min(T * Z.gougeMost, here.gouge)), white = here.bruise > P.bruise.whiteFrom + 0.3 * noise2(u, v, 13, W.seed + 53) || here.scrape > 1.5;
  let h = H - dent - here.melt - (crack ? C.depth : 0); if (h < under + 1) h = under + 1;
  const wet = h < 0 && here.melt > 1 ? 0 : null; if (heap) return heaped(h, h, heap);
  return { h, mat: here.melt > 1.5 ? COL.melt : skin || (white ? COL.white : null), crack, crackMat: COL.crack, piece: slab ? slab.h : 0, pmat: slab ? slab.mat : null, wet, wetMat: COL.shelf };
}
// A hot slot only cracks where the heat shocked the cold ice: a few short cracks straight out from its edge.
function heatCracks(o, b, a, c, r) {
  const s = c < 0 ? 1 : 0, A = cell1(a, b.R * 1.9, 0.8, o.id + 59 + s), e = Math.min(a - A[1], A[2] - a), k = a - A[1] < A[2] - a ? A[0] : A[0] + 1; if (a < 0 || a > b.len || h2(o.id, 61 + s, k) > 0.6) return 0;
  const far = b.R * (1.2 + 0.9 * h2(o.id, 67 + s, k)); return r < far && e < 3 * (1 - r / far) + 0.9 ? 1 : 0;
}
// A sliding body leaves curved cracks across its path at even steps.
function chatter(o, b, a, c) {
  const t = a / b.len; if (t < 0.04 || t > 1) return 0; const w = b.R * (1 - 0.55 * t) * P.slide.chatterWide; if (Math.abs(c) > w) return 0;
  const A = cell1(a + P.slide.bow * c * c, P.slide.chatter, 0.3, o.id + 71); return Math.min(a + P.slide.bow * c * c - A[1], A[2] - a - P.slide.bow * c * c) < 2.6 * (1 - Math.abs(c) / w) + 0.8 ? 1 : 0;
}
// Bits left in the water. Where they can be is a matter of the place alone, and a harder push only takes them away, so nothing comes back up.
function brash(W, u, v, warm) {
  const s = P.brash.step, i = Math.floor(u / s), j = Math.floor(v / s), g = W.seed + 73, sh = P.brash.share * (1 - P.brash.warm * warm), n = h3(g, i, j, 1); if (n > sh) return null;
  const cu = (i + 0.35 + 0.3 * h3(g, i, j, 2)) * s, cv = (j + 0.35 + 0.3 * h3(g, i, j, 3)) * s, d = dirOf(4 * h3(g, i, j, 4)), x = (u - cu) * d[0] + (v - cv) * d[1], y = -(u - cu) * d[1] + (v - cv) * d[0], l = s * (0.14 + 0.2 * h3(g, i, j, 5));
  if (Math.abs(x) > l || Math.abs(y) > l * 0.75 || Math.abs(x) + Math.abs(y) > l * 1.35) return null;
  if (n > sh * (1 - ask(W, cu, cv).push / P.brash.fade)) return null;
  return { h: 3 + 7 * h3(g, i, j, 6) + x * 0.15, mat: h3(g, i, j, 7) < 0.5 ? COL.bubbly : COL.bareB };
}
// Slabs thrown out on the sheet: flat, straight-sided, at most one in a cell, fewer and smaller further out.
function thrown(W, b, o, reach, u, v) {
  const Q = P.slab, s = Q.grid * o.l, i = Math.floor(u / s), j = Math.floor(v / s), g = o.id + 79, cu = (i + 0.35 + 0.3 * h3(g, i, j, 2)) * s, cv = (j + 0.35 + 0.3 * h3(g, i, j, 3)) * s;
  const dx = cu - b.u, dy = cv - b.v, a = dx * b.cx + dy * b.sy, c = -dx * b.sy + dy * b.cx, e = b.shape === 'round' ? 0 : clamp(a, 0, b.len), q = Math.sqrt((a - e) * (a - e) + c * c) / reach;
  if (q < Q.from || q > Q.reach || h3(g, i, j, 1) > Q.share * Math.min(1, o.s) * clamp(0.6 + 1.8 * noise2(cu, cv, 420, o.id), 0, 1.6) / (q * q * q)) return null;
  const d = dirOf(4 * h3(g, i, j, 4)), x = (u - cu) * d[0] + (v - cv) * d[1], y = -(u - cu) * d[1] + (v - cv) * d[0], l = o.l * Q.size * (0.5 + 0.5 * h3(g, i, j, 5)) * clamp(1.5 / q, 0.5, 1), w = l * (0.5 + 0.4 * h3(g, i, j, 6)), k = 0.3 * (h3(g, i, j, 8) - 0.5);
  if (Math.abs(x + k * y) > l || Math.abs(y - k * x) > w || x / l + y / w > 1.5) return null;
  return { h: o.T * Q.thick * (0.6 + 0.5 * h3(g, i, j, 9)) + Math.max(0, (x + l) * Q.tip * (h3(g, i, j, 7) - 0.35)), mat: h3(g, i, j, 10) < 0.5 ? COL.bandA : COL.bareB };
}

// ---- a skid. On thick ice: a shallow polished groove full of scratches. On thin ice: a lane of open water. Both end in cracks that say where the body stopped.
const heaped = (h, over, m) => ({ h, mat: null, crack: 0, piece: Math.max(over, m.top) - h, pmat: m.mat, wet: null, pmatAt: (z) => { let d = m.top - z; if (d < 2.5) return m.mat; if (z < 0) return MAT.water; if (m.stack) d -= Math.floor(d / m.stack) * m.stack; return d > m.th ? COL.gap : d < m.th * 0.4 ? COL.bubbly : COL.bandB; } });   // seen from the side: plate, dark gap, plate
// Colour of the groove: polished dark ice, white where it was scratched, white and crushed where the body landed, along the lip, and where it stopped.
function skidSkin(W, o, b, f, u, v) {
  if (f.q > 1.25) { const x = f.past - Z.stop, d = Math.sqrt(x * x + f.across * f.across); return d < 0.5 + 0.35 * noise2(u, v, b.R * 0.3, W.seed + 131) ? 2 : 0; }
  const n = 0.6 * noise2(f.a, f.across * b.R * 9, b.R * 0.9, W.seed + 131) + 0.4 * noise2(u, v, b.R * 0.2, W.seed + 133); if (f.q > 1 + 0.14 * n) return 0;
  if (f.q > 0.86 + 0.1 * n || scrapeOf(b, f, W.seed)) return 2;
  return n > 7 * f.along - 0.12 ? 2 : 1;
}
// The cracks: one jagged line behind the body, its branches pointing the way it went, then a burst of them ahead of the stop.
function skidCracks(W, o, b, f, c) {
  const wide = (0.8 + 1.7 * Math.min(1.2, o.ratio)) * b.R / 139, from = clamp(1.05 - Z.line * o.ratio, 0.2, 0.95) * b.len, a = f.a, x = a - b.len;
  if (a > from && x < b.R * Z.stop) {
    const A = cell1(a, b.R * 0.75, 0.6, o.id + 301), at = (k) => b.R * 0.16 * (h1(o.id + 303, k) * 2 - 1), t = (a - A[1]) / (A[2] - A[1]), y = mix(at(A[0]), at(A[0] + 1), t), w = wide * (0.4 + 0.9 * (a - from) / (b.len - from + 1));
    if (Math.abs(c - y) < w) return 1;
    for (let k = 0; k < 2; k++) { const i = A[0] - k, e = a - b.R * 0.75 * (i + 0.6 * (h1(o.id + 301, i) - 0.5)), s = h1(o.id + 305, i) < 0.5 ? -1 : 1, l = b.R * (0.5 + 0.8 * h1(o.id + 307, i)); if (e > 0 && e < l && Math.abs(c - at(i) - s * e * 0.75) < w * 1.1 * (1 - e / l) + 0.6) return 1; }
  }
  const X = x - b.R * Z.stop, ac = Math.abs(c); if (X < -0.1 * b.R || X + ac < 1) return 0;
  const m = c / (Math.max(X, 0) + ac), rad = Math.sqrt(X * X + c * c) / b.R, size = Z.burst * (0.55 + 0.5 * Math.min(1.4, o.ratio));
  for (let g = 0; g < 2; g++) {   // long cracks from the stop, then finer ones that only start farther out, as the long ones fork
    const st = g ? 0.13 : 0.25, A = cell1(m, st, 0.7, o.id + 311 + g), lo = m - A[1] < A[2] - m, i = lo ? A[0] : A[0] + 1, mb = lo ? A[1] : A[2]; if (Math.abs(mb) > 0.72) continue;
    const l = size * (g ? 0.35 + 0.5 * h1(o.id + 315, i) : 0.5 + 0.5 * h1(o.id + 313, i)) * (1 - 0.45 * Math.abs(mb)), start = g ? 0.35 * size : 0.12; if (rad < start || rad > l) continue;
    const k = mb / (1 - Math.abs(mb)), e = Math.abs(c - k * X) / Math.sqrt(1 + k * k); if (e < wide * 1.5 * (1 - rad / l) + 0.8) return 1;
    if (!g && Math.abs(m) < 0.6) { const j = A[0], rr = b.R * size * (0.2 + 0.22 * h1(o.id + 317, j)); if (h1(o.id + 319, j) < 0.6 && Math.abs(X + 0.6 * ac - rr) < wide * 0.8) return 1; }   // and here and there a crack straight across
  }
  return 0;
}
// What the body pushed along: hardly any at the start, bigger and closer toward the end. Thick ice gives thin flakes, tipped forward; thin ice gives whole plates, shoved up both sides and jammed at the blunt end.
function shoved(W, b, o, a, c, u, v, H) {
  let best = null;
  for (let g = 0; g < 3; g++) {
    const s = b.R * Z.grid[g], i = Math.floor(a / s), j = Math.floor(c / s), k = o.id + 331 + g * 17, ca = (i + 0.3 + 0.4 * h3(k, i, j, 1)) * s, cc = (j + 0.3 + 0.4 * h3(k, i, j, 2)) * s, cu = b.u + ca * b.cx - cc * b.sy, cv = b.v + ca * b.sy + cc * b.cx;
    const f = inBlow(b, cu, cv), lo = Math.abs(f.across) < 2.3 ? looseOf(f) : null; if (!lo || (f.q < 0.95 && f.past < 0.3)) continue;
    const end = f.past > 0.3, jam = end && f.past < 1.7, side = f.across < 0 ? -1 : 1, share = lo.share * (jam ? Z.pack[g] * mix(0.55, 1, o.open) : end ? 0.8 : mix(Z.chips, 0.95, o.open)); if (h3(k, i, j, 3) > share) continue;
    const dy = (end ? 0.6 * f.across : 0.75 * side) + 0.7 * (h3(k, i, j, 4) - 0.5), dl = Math.sqrt(1 + dy * dy), pa = a - ca, pc = c - cc, x = (pa + pc * dy) / dl, y = (pc - pa * dy) / dl;
    const L1 = s * 0.42 * (0.65 + 0.35 * h3(k, i, j, 5)) * lo.size * mix(jam || f.along > 0.75 ? 0.9 : 0.55, 1.1, o.open), w = L1 * (0.65 + 0.55 * h3(k, i, j, 6)), q = 0.9 * (h3(k, i, j, 7) - 0.5), e = 0.6 * (h3(k, i, j, 12) - 0.5); if (Math.abs(x + q * y) > L1 || Math.abs(y + e * x) > w || (q > 0 ? 1 : -1) * y / w - x / L1 > 1.1) continue;   // a flat plate with four or five straight sides
    const other = ask(W, cu, cv, o.id); if (other.push - other.mine > K.gone * 0.6 || other.melt > o.T * 0.5) continue;   // another blow has opened the water here
    const p = (f.past - 0.95) / 0.95, m = f.across / 1.3, base = jam ? b.D * Z.jam * o.open * Math.max(0, 1 - p * p) * Math.max(0, 1 - m * m) * (0.6 + 0.6 * h3(k, i, j, 8)) : 0;
    const th = Math.min(mix(o.T * Z.flake, o.T, o.open) * (0.75 + 0.4 * h3(k, i, j, 9)), L1 * Z.flat), tip = Math.min((jam ? Z.tipEnd : end ? 0.12 : Z.tipSide * (0.35 + 0.65 * f.along)) * (0.5 + h3(k, i, j, 10)), b.D * Z.rise / (2 * L1)), top = Math.max(H, 0) + base + th + (x + L1) * tip;
    if (!best || top > best.top) { const c = h3(k, i, j, 11); best = { top, th, stack: base > th ? th * 1.3 : 0, mat: c < 0.35 ? COL.bubbly : c < 0.7 ? COL.bareB : COL.bandA }; }
  }
  return best;
}
