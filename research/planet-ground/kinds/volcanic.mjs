// Lava flows. The rule: every flow cooled into upright many-sided columns, and each column breaks once, at a height of its own: where the cut at its middle says, give or take a seeded draw, at its own nearest cross crack.
// So a wall is organ pipes, a floor is a honeycomb of uneven column tops, and the loose rubble and ash between flows wear back into ledges. The columns belong to the place and the flow, so they line up from crater to crater.
import fs from 'node:fs';
import { h1, h2, h3, clamp, mix, smooth, noise2, looseOf, scrapeOf } from '../lib/world.mjs';
import { MAT } from '../lib/names.mjs';
export const P = JSON.parse(fs.readFileSync(new URL('../rules/volcanic.json', import.meta.url), 'utf8'));
export const rim = P.rim;   // how high it throws its edge up, against soil (1)
export const steep = 1.5;   // only for W.cut, which this kind does not use: it adds up its own asks, one wall steepness to a kind of blow
const SIDE = [[62, 60, 68], [74, 72, 80], [86, 84, 92], [98, 96, 104]], FACE = [[112, 111, 120], [126, 124, 132], [139, 137, 143]], RUB = [MAT.scoria, [146, 80, 60], [108, 56, 48]], ASH = [[164, 150, 130], [150, 136, 118]];
const CRUST = [MAT.basaltTop, [94, 88, 84], [88, 94, 74]], VOID = [16, 13, 15], GLASS = [MAT.glass, [70, 60, 68]], HOT = MAT.hot, WARM = [168, 74, 40], SCRAPE = [186, 182, 184], GRIT = [96, 74, 72], UNDER = [30, 27, 32];

// The cut's outline: bays and spurs where the columns were tighter or looser. A beam melts a clean line.
export function lobe(W, b, u, v) {
  if (b.hot) return 1 + P.roughBeam * noise2(u, v, b.R * 0.9, W.seed + 97);
  return 1 + P.rough * noise2(u + b.n * 911, v - b.n * 577, b.R * P.roughScale, W.seed + 97) + P.rough2 * noise2(u, v, b.R * P.rough2Scale, W.seed + 98);
}
const pick = (t, b) => (t[b.type] !== undefined ? t[b.type] : t[b.shape] !== undefined ? t[b.shape] : t.slam);   // a rule by the blow's name, else by its shape
const bowl = (q, n) => { if (q >= 1) return 0; let p = q * q; if (n === 3) p *= q; else if (n === 4) p *= p; else if (n === 6) p *= p * p; const w = 1 - p; return w * w; };
// The healthy ground. Runny lava floods hollows and buries ridges, so the land is the generator's map after a wide blur (made once for a site, then one read), with a little of the old land showing through.
const FILLED = new WeakMap();
function filled(site) {
  let g = FILLED.get(site); if (g) return g; const n = site.n, r = P.fillBlur; g = Float64Array.from(site.h);
  for (let pass = 0; pass < 3; pass++) for (const [sx, sy] of [[1, 0], [0, 1]]) { const o = new Float64Array(n * n); for (let j = 0; j < n; j++) for (let i = 0; i < n; i++) { let t = 0; for (let k = -r; k <= r; k++) t += g[clamp(j + k * sy, 0, n - 1) * n + clamp(i + k * sx, 0, n - 1)]; o[j * n + i] = t / (2 * r + 1); } g = o; }
  const m = g[(n * n - 1) / 2]; for (let k = 0; k < n * n; k++) g[k] = m + P.slope * mix(g[k] - m, site.h[k] - m, P.oldLand); FILLED.set(site, g); return g;
}
function land(W, u, v) {   // the filled map, read with smooth (quadratic) weights over nine points
  if (!W.site) return 0; const g = filled(W.site), n = W.site.n, x = clamp(u / W.site.step + (n - 1) / 2, 1, n - 2.001), y = clamp(v / W.site.step + (n - 1) / 2, 1, n - 2.001), i = Math.round(x), j = Math.round(y), a = x - i, b = y - j;
  const wa = [0.5 * (0.5 - a) * (0.5 - a), 0.75 - a * a, 0.5 * (0.5 + a) * (0.5 + a)], wb = [0.5 * (0.5 - b) * (0.5 - b), 0.75 - b * b, 0.5 * (0.5 + b) * (0.5 + b)];
  let h = 0; for (let q = 0; q < 3; q++) for (let p = 0; p < 3; p++) h += wa[p] * wb[q] * g[(j + q - 1) * n + i + p - 1]; return h;
}
// On top, the lava's own toes: low lobes, one over another, each ending in a small steep front.
export const H0 = (W, u, v) => { const n = 3 * noise2(u, v, P.toeScale, W.seed + 21) + 0.5 * noise2(u, v, P.toeScale / 4, W.seed + 22), f = Math.floor(n), t = n - f; return land(W, u, v) + P.toe * (f + 0.35 * t + 0.65 * smooth((t - 0.86) / 0.14)); };

// ---- what the blows ask for at a place. Every number only grows with more blows. cold: dug depth, melt: melted depth, q: the smallest distance in radii, hot: how near a deep blow's very bottom.
function asks(W, u, v) {
  const a = { cold: 0, melt: 0, q: 1e9, bottom: 0, hq: 9, strip: 0, open: 0, near: false };
  for (const b of W.records) {
    const f = W.inBlow(b, u, v); if (f.q < a.q) a.q = f.q; a.open = Math.max(a.open, clamp((1.3 - f.q) / 0.5, 0, 1) * (b.shape === 'skid' ? P.skid.open : 1)); if (f.q < (b.shape === 'skid' ? 3.9 : Math.max(P.tube.fallTo, P.pieceReach) + 140 / b.R)) a.near = true; if (b.hot && f.k > 0.86) a.hq = Math.min(a.hq, f.q); const to = pick(P.stripTo, b); if (f.q < to) a.strip = Math.max(a.strip, smooth((to - f.q) / 0.26)); if (f.q >= 1 || b.type === 'stomp') continue;
    const w = f.k * bowl(f.q, pick(P.wall, b)); if (b.hot) a.melt += b.D * w; else a.cold += b.D * w; if (b.D * f.k > P.hotDepth) a.bottom = Math.max(a.bottom, w);
  }
  return a;
}
const only = (W, u, v) => { let d = 0, rag = 0; for (const b of W.records) { if (b.hot || b.type === 'stomp') continue; const f = W.inBlow(b, u, v); if (f.q < 1) { const k = b.D * f.k * bowl(f.q, pick(P.wall, b)); d += k; rag += k * pick(P.ragged, b); } } return [d, rag]; };   // dug depth, and how much of it was done raggedly

// ---- the flows: heights s are measured from the lie of the land, so flows follow the slope they ran down. Flow -1 is the top one; its own top is the ground.
const off = (W, u, v) => land(W, u, v) + P.warp * noise2(u, v, P.warpScale, W.seed + 31);
const edge = (W, i) => { const e = P.T * (i + P.jitter * (h1(W.seed + 41, i) - 0.5)); return i === -1 ? Math.min(e, -P.topMin) : e; };   // the top flow is always thick enough to hold a tube
function flow(W, i) {
  const lo = edge(W, i), hi = edge(W, i + 1), t = hi - lo, ash = mix(P.ash[0], P.ash[1], h1(W.seed + 42, i)), rub = t * mix(P.rub[0], P.rub[1], h1(W.seed + 43, i)), core = t - ash - rub, an = h1(W.seed + 44, i) * 1.04;
  return { i, lo, hi, rub, bot: lo + ash, core, w: clamp(P.width * core, P.wMin, P.wMax), ca: Math.cos(an), sa: Math.sin(an) };
}
const find = (W, s) => { let i = Math.floor(s / P.T); if (s < edge(W, i)) i--; else if (s >= edge(W, i + 1)) i++; return Math.min(-1, i); };

// ---- the column a place stands in: the nearest of seven jittered honeycomb middles. e: how far to its edge.
function column(W, F, u, v) {
  const w = F.w, sd = W.seed + 53 + F.i * 7, wn = P.bendCells * w, ws = w * 2.7, mu = u + wn * noise2(u, v, ws, sd + 3), mv = v + wn * noise2(u, v, ws, sd + 4), x = mu * F.ca + mv * F.sa, y = -mu * F.sa + mv * F.ca, r = y / (w * 0.8660254), q = x / w - r / 2;
  let a = Math.round(q), c = Math.round(r); const k = Math.round(-q - r), da = Math.abs(a - q), dc = Math.abs(c - r), dk = Math.abs(k + q + r); if (da > dc && da > dk) a = -c - k; else if (dc > dk) c = -a - k;
  let bx = 0, by = 0, bd = 1e18, bi = 0, bj = 0; const X = [], Y = [];
  for (let n = 0; n < 7; n++) {
    const i = a + HX[n], j = c + HY[n], h = h2(sd, i, j) * 65536, f = Math.floor(h), px = w * (i + j / 2 + P.cellJitter * (f / 65536 - 0.5)), py = w * (0.8660254 * j + P.cellJitter * (h - f - 0.5)), d = (x - px) * (x - px) + (y - py) * (y - py);
    X.push(px); Y.push(py); if (d < bd) { bd = d; bx = px; by = py; bi = i; bj = j; }
  }
  let e = 1e9; for (let n = 0; n < 7; n++) { const l = Math.sqrt((X[n] - bx) * (X[n] - bx) + (Y[n] - by) * (Y[n] - by)); if (l > 0.01) e = Math.min(e, ((x - X[n]) * (x - X[n]) + (y - Y[n]) * (y - Y[n]) - bd) / (2 * l)); }
  const cu = bx * F.ca - by * F.sa, cv = bx * F.sa + by * F.ca;   // back through the bend: near enough, and the same for every point of the column, which is what counts
  return { u: cu - wn * noise2(cu, cv, ws, sd + 3), v: cv - wn * noise2(cu, cv, ws, sd + 4), e, r: h3(sd, bi, bj, 1), r2: h3(sd, bi, bj, 2), i: bi, j: bj };
}
const HX = [0, 1, -1, 0, 0, 1, -1], HY = [0, 0, 0, 1, -1, -1, 1];

// How far a point is from its column's middle along the column's own drawn direction: the way its broken top slopes.
const down = (c, u, v) => { const x = c.r - 0.5, y = c.r2 - 0.5; return ((u - c.u) * x + (v - c.v) * y) / (Math.sqrt(x * x + y * y) + 1e-6); };

// ---- the hollow tube under the crust: a lane of its own, winding down the slope. x: -1 to 1 across it.
function tube(W, u, v) {
  const T = P.tube, cd = Math.cos(T.dir), sd = Math.sin(T.dir), a = u * cd + v * sd, c = -u * sd + v * cd, k = Math.floor((c - T.shift) / T.lane); if (h1(W.seed + 71, k) >= T.share) return null;
  const m = T.shift + (k + 0.35 + 0.3 * h1(W.seed + 72, k)) * T.lane + T.bend * noise2(a, k * 97.3, T.bendScale, W.seed + 73), half = T.half * (1 + 0.25 * noise2(a, k * 53.1, 330, W.seed + 74)), x = (c - m) / half; if (x > 1 || x < -1) return null;
  const j = Math.floor(a / T.chunk + 0.15 * x), ac = (j + 0.5) * T.chunk, mc = T.shift + (k + 0.35 + 0.3 * h1(W.seed + 72, k)) * T.lane + T.bend * noise2(ac, k * 97.3, T.bendScale, W.seed + 73);
  const roof = T.roof * (0.8 + 0.5 * h2(W.seed + 75, k, j)), tall = 2 * T.half * T.tall;
  return { x, floor: -roof - tall, ceil: -roof - tall * (1 - Math.sqrt(1 - x * x)), u: ac * cd - mc * sd, v: ac * sd + mc * cd, draw: h2(W.seed + 76, k, j) };
}
// Does the roof fall here? A blow shakes it down well past its own lip, one length of roof at a time.
function falls(W, t) {
  for (const b of W.records) { if (b.D < P.tube.minD) continue; const to = Math.min(P.tube.fallTo, 1 + P.tube.fallMax / b.R), sure = 1 + 0.25 * (to - 1); if ((to - W.inBlow(b, t.u, t.v).q) / (to - sure) > t.draw) return true; }
  return false;
}
// The floor of a fallen tube: the roof in big tilted plates, always below where the roof was.
function plates(W, t, u, v) {
  const F = { w: P.tube.plate, ca: 0.8, sa: 0.6, i: 900 }, c = column(W, F, u, v), lift = 0.5 + 0.68 * down(c, u, v) / F.w;
  return c.e < 4 ? { s: t.floor, c } : { s: t.floor + 5 + 24 * clamp(lift, 0, 1) * (0.5 + 0.5 * c.r2), c };
}

// Where a column breaks: 1e9 if it stands whole, -1e9 if it is gone, else its broken height.
function snap(W, F, c, sTop) {
  const [d, rag] = only(W, c.u, c.v), top = (F.i === -1 ? sTop : F.hi) - F.rub; if (d <= 0) return { b: 1e9, top };
  const own = P.scatter * (c.r - 0.5) + P.bundle * noise2(c.u, c.v, F.w * P.bundleSize, W.seed + 58 + F.i), x = (top - sTop + d) / F.core + own * Math.min(1, 1.5 * rag / F.core), y = Math.max(P.hold * x, 0.5 + P.sharp * (x - 0.5));   // a column holds on at first, then gives way fast: so walls stand up and floors stay uneven
  if (y <= 0) return { b: 1e9, top }; if (y > P.gone) return { b: -1e9, top };
  const g = P.crossGap * F.w, o = c.r2 * g, b = Math.floor((top - y * F.core - o) / g) * g + o; return { b: Math.max(b, F.bot), top };
}

// ---- the raised edge: a collar, not a smooth ring. Next to the hole the columns themselves are jacked up, each by its own amount and leaning out; past them the crust stands in broken plates, the side toward the hole up.
// Returns { up, plate: it is a crust plate, crack, heap, lost }. It is asked at a column's or a plate's middle, far enough from every other crater that dug ground is never raised.
const FLAT = { up: 0, plate: false, crack: 0 };
function collar(W, q, c, w, u, v) {
  const K = P.collar, r = W.rise(c.u, c.v, w * 1.1); if (r.L > 0 && r.q < K.columns) { const f = clamp(((u - c.u) * r.x + (v - c.v) * r.y) / (w * 0.5), -1, 1); return { up: r.L * (K.own + (1.5 - K.own) * c.r) * (1 - K.tip * f), plate: false, crack: 0 }; }
  if (q < 1) return FLAT; const n = W.rise(u, v); if (n.L < 0.5) return FLAT; if (n.heap) return { up: n.L, plate: false, crack: 0, heap: true };
  const pw = clamp(n.b.R * K.plate, K.plateMin, K.plateMax), F = { w: pw, ca: 0.8, sa: 0.6, i: 901 }, p = column(W, F, u, v), t = clamp((K.reach - n.q) / (K.reach - K.columns), 0, 1); if (t <= 0) return { up: n.L, plate: false, crack: 0 };
  const m = W.rise(p.u, p.v, pw * 0.7), near = m.L > 0 ? m : n, a = (p.r - 0.5) * 1.2, x = near.x - near.y * a, y = near.y + near.x * a, f = clamp(((u - p.u) * x + (v - p.v) * y) / (pw * 0.5), -1, 1);
  if (p.r2 < K.lost * t) return { up: n.L * 0.25, plate: false, crack: 0, lost: true };                                       // some plates went with the blast: red rubble shows
  return { up: Math.max(-4, n.L + t * near.L * (0.5 * p.r2 - K.plateTip * f)), plate: true, crack: p.e < 1.5 + 3 * t && t > 0.25 + 0.5 * h3(W.seed + 57, p.i, p.j, 3) ? 1 : 0 };
}

function ground(W, u, v) {
  const H = W.raw(u, v), a = asks(W, u, v); if (!a.near) return { h: H, mat: crust(W, u, v), crack: 0, q: a.q };
  const o = off(W, u, v), S = H - o, G = S - a.cold, soft = G - P.softDeeper * a.cold * (1 + noise2(u, v, P.softScale, W.seed + 68));
  let F = flow(W, find(W, Math.min(S - 0.01, G + 1.2 * P.T))), s = -1e9, pit = 1e9, pitMat = null, mat = null, crack = 0, crackMat = null, mid = null;
  for (let n = 0; n < 6; n++) {
    const c = column(W, F, u, v), oc = off(W, c.u, c.v), sTop = W.raw(c.u, c.v) - oc, k = snap(W, F, c, sTop), hi = F.i === -1 ? S : F.hi;
    mid = c; let key = 0, lean = 0, plough = 0, streak = -1, plane = 1e9;
    for (const b of W.records) {
      if (b.type === 'stomp') { const q = W.inBlow(b, c.u, c.v).q; if (q < P.keyTo) key += P.key * b.R / 80 * Math.floor(h3(W.seed + 61, c.i, c.j, F.i) * (P.keySteps + 0.99) * (1 - 0.5 * q)); }
      if (b.shape === 'body') { const f = W.inBlow(b, c.u, c.v); if (f.q < 1) lean += P.lean * F.w * (1 - f.q * f.q) * clamp(0.5 + ((u - c.u) * b.cx + (v - c.v) * b.sy) / F.w, 0, 1); }
      if (b.shape === 'skid') { const f = W.inBlow(b, u, v); if (f.q < P.skid.plane) { plane = Math.min(plane, G - P.skid.shave - P.skid.groove * h2(W.seed + 62, b.n, Math.floor(f.across * b.R / P.skid.line))); streak = scrapeOf(b, f, W.seed) ? 2 : h2(W.seed + 60, b.n, Math.floor(f.across * b.R / P.skid.line)) < P.skid.grit * (0.5 + 0.5 * noise2(f.a, f.across * 40, 260, W.seed + 60)) ? 3 : 1; } }   // a skidding body rubs the stumps smooth, in lines
      if (b.type === 'trench') { const q = W.inBlow(b, u, v).q; if (q < 0.9) { const l = h2(W.seed + 62, b.n, Math.floor((-(u - b.u) * b.sy + (v - b.v) * b.cx) / P.ploughWidth)); plough += P.plough * (1 - q) * l; if (q < 0.72) streak = l; } }
    }
    if (F.i === -1) {   // the tube runs in the top flow: its roof falls column by column
      const t = tube(W, c.u, c.v); if (t && (k.b < t.ceil || falls(W, t))) { const p = plates(W, t, u, v); pit = p.s; pitMat = p.s === t.floor ? RUB[2] : p.c.r < 0.6 ? CRUST[0] : SIDE[2]; }
    }
    if (k.b === -1e9) {                                                                                              // the column is gone: the ash it stood on wears back
      if (soft < F.lo) { F = flow(W, F.i - 1); continue; }
      s = Math.max(F.lo, Math.min(F.bot, soft)); break;
    }
    const gap = Math.max(key || lean ? 2.5 : 0, F.w * (P.crack + P.crackOpen * a.open) / 2);
    if (k.b === 1e9) {                                                                                               // it stands whole: only the rubble on it is dug or swept
      const sweep = F.i === -1 ? F.rub * a.strip : 0, lump = a.cold > 0.5 || sweep > 0.5 ? P.clinker * h2(W.seed + 63, Math.floor(u / P.clinkerSize), Math.floor(v / P.clinkerSize)) : 0;
      s = Math.max(k.top, Math.min(hi, soft, hi - sweep) - lump); if (s <= k.top) { mat = FACE[Math.floor(c.r2 * 3)]; if (c.e < gap) crack = 1; }
      if (key || lean) { s = Math.max(F.bot, s - key - lean); if (c.e < gap) crack = 1; if (key < 2 * P.key && !lean && !mat && !lump) mat = crust(W, u, v); }
    } else {
      s = k.b - P.tilt * F.w * clamp(0.5 + down(c, u, v) / F.w, 0, 1) - key - lean - plough; s = Math.max(F.bot, Math.min(s, hi, plane)); mat = FACE[Math.floor(c.r2 * 3)]; if (streak >= 1) mat = streak === 2 ? SCRAPE : streak === 3 ? GRIT : mat; else if (streak >= 0) mat = streak < 0.25 ? RUB[0] : streak < 0.5 ? RUB[2] : FACE[streak < 0.75 ? 0 : 2]; if (c.e < gap) crack = streak >= 0 ? 0.4 : 1;   // under a plough's smear the gaps are there but packed with grit
    }
    break;
  }
  if (s === -1e9) s = F.hi;
  s = Math.min(s, S); const t = a.melt > 0 ? smooth(a.melt / 26) : 0;   // molten rock runs smooth: it takes the steps off and fills the cracks, always by less than it melts away
  if (crack) s = Math.max(Math.min(s, F.bot), s - P.crackDepth * (1 - t));
  if (pit < s) { s = pit; mat = pitMat; crack = 0; }
  if (t > 0) { s = s - t * Math.max(0, s - (G - P.glassUnder)) - a.melt; if (a.melt > 2) { mat = GLASS[noise2(u, v, 34, W.seed + 65) > 0.2 ? 1 : 0]; crack = 0; } if (F.i === -1) { const c = column(W, F, u, v), t2 = tube(W, u, v); if (t2 && s < t2.ceil) s = Math.min(s, t2.floor); } }
  // heat: only in the deepest part of a deep blow, in the gaps between columns; and down the middle of a beam's gutter
  if (mid && a.bottom > P.hotShare && S - s > P.hotDepth) { const l = Math.abs(noise2(mid.u, mid.v, P.hotScale, W.seed + 66)); if (l < P.hotSeam) crackMat = [600, 290, 100]; if (l < P.hotSeam * 0.3 && crack < 0.5 && mat) mat = WARM; }
  if (a.melt > 0 && a.hq < P.beamGlow * (0.4 + 1.6 * noise2(u, v, 70, W.seed + 67))) mat = HOT;
  let h = Math.min(H, s + o);
  if (W.records.length && pit > s && F.i === -1 && a.melt <= 0) {   // the thrown-up edge goes on last, over whatever stands
    const e = collar(W, a.q, mid, F.w, u, v); if (e.plate) { h = H + e.up; mat = crust(W, u, v); crack = e.crack; crackMat = null; if (crack) h -= P.crackDepth; } else { h += e.up; if (e.heap && e.up > 3) mat = noise2(u, v, 26, W.seed + 69) > 0.1 ? RUB[1] : GRIT; else if (e.lost) mat = RUB[Math.floor(3 * h2(W.seed + 63, Math.floor(u / 13), Math.floor(v / 13)))]; }
    return { h, mat: mat || (s <= F.bot + 1 ? null : a.strip < 0.05 && h > H - 1 ? crust(W, u, v) : RUB[Math.floor(3 * h2(W.seed + 63, Math.floor(u / 13), Math.floor(v / 13)))]), crack, crackMat, q: a.q };
  }
  return { h, mat: mat || (h > H - 1 ? crust(W, u, v) : null), crack, crackMat, q: a.q };
}
const crust = (W, u, v) => { const n = noise2(u, v, 210, W.seed + 23) + 0.5 * noise2(u, v, 60, W.seed + 24); return n > 0.75 - 0.6 * (W.climate.wet || 0) ? CRUST[2] : n < -0.25 ? CRUST[1] : CRUST[0]; };

export function breakAt(W, u, v) {
  const g = ground(W, u, v), p = g.q < 3.9 ? piece(W, u, v) : null, r = { h: g.h, mat: g.mat, crack: g.crack, piece: 0, pmat: null, wet: null }; if (g.crackMat) r.crackMat = g.crackMat;
  if (p && p.top > g.h) { r.piece = p.top - g.h; r.pmat = p.mat; if (p.under > g.h) r.pmatAt = (z) => (z < p.under ? UNDER : p.mat); }   // below a leaning column there is shadow, not rock: the lab can only draw heights
  return r;
}

// ---- what is under the ground: rubble, upright columns, ash, and the dark of a tube.
export function matAt(W, u, v, z) {
  let s = z - off(W, u, v); if (W.records.length && s > -P.topMin) { const T = flow(W, -1), c = column(W, T, u, v), r = W.rise(c.u, c.v, T.w * 1.1); if (r.L > 0 && r.q < P.collar.columns) s = Math.min(Math.max(Math.min(s, T.bot + 1), s - collar(W, 0, c, T.w, u, v).up), W.raw(u, v) - off(W, u, v) - T.rub - 1); else s = Math.max(Math.min(s, T.bot + 1), s - W.rise(u, v).L); }   // a jacked-up column takes its own rock up with it, and so does the ground behind it
  const F = flow(W, find(W, s)), hi = F.i === -1 ? W.raw(u, v) - off(W, u, v) : F.hi, r = Math.floor(3 * h3(W.seed + 64, Math.floor(u / 17), Math.floor(v / 17), Math.floor(s / 11)));
  if (F.i === -1) { const t = tube(W, u, v); if (t && s < t.ceil && s > t.floor) return falls(W, t) ? (r ? RUB[2] : SIDE[1]) : VOID; }
  if (s > hi - F.rub && (F.i < -1 || !W.records.length || asks(W, u, v).strip < 0.5)) return RUB[r]; if (s < F.bot) return ASH[r ? 0 : 1];
  return SIDE[Math.floor(column(W, F, u, v).r * SIDE.length)];
}

// ---- loose columns, lying like logs on whatever is there: at most one in each cell of a coarse and a fine grid. Where they lie belongs to the place, so a later blow does not shuffle them.
const higher = (a, b) => (!a || (b && b.top > a.top) ? b : a);
// One loose column: middle, heading, half its length L and width w. lift: raised by this much (it lies on others); lean: its far end stands this much higher than its near one.
function log(W, cu, cv, a, L, w, lift, lean, r, u, v) {
  const ca = Math.cos(a), sa = Math.sin(a), x = (u - cu) * ca + (v - cv) * sa, y = -(u - cu) * sa + (v - cv) * ca; if (Math.abs(x) > L || Math.abs(y) > w) return null;
  const e0 = ground(W, cu - ca * L * 0.8, cv - sa * L * 0.8).h, e1 = ground(W, cu + ca * L * 0.8, cv + sa * L * 0.8).h; if (!lean && Math.abs(e0 - e1) > 1.2 * L) return null;   // too steep to lie on
  const lo = Math.max(e0, e1) - 0.7 * L, t = (x / L + 1) / 2, bed = (lean ? e0 - w * 0.6 + lean * t : mix(Math.max(lo, e0), Math.max(lo, e1), clamp((x / L / 0.8 + 1) / 2, 0, 1)) - (lift ? 0 : w * P.sink)) + lift, ay = Math.abs(y) / w, H = 1.73 * w * (ay < 0.5 ? 1 : 1 - (ay - 0.5));   // a six-sided bar on its flat
  const drum = Math.abs(((x / (w * 1.5) + r) % 1 + 1) % 1 - 0.5) > 0.44; return { top: bed + H - (drum ? 3 : 0), under: bed + (ay < 0.5 ? 0 : 1.73 * w * (ay - 0.5)) - 2, mat: drum ? SIDE[0] : ay < 0.5 ? FACE[Math.floor(3 * r)] : SIDE[1] };
}
// What a skidding body does with the columns it snaps, in its own frame. Along both sides they lean outward and forward, more and longer toward the end; past the blunt end they jam in a heap, mostly along the way it went; past that a fan of them, thinner and smaller.
function wreck(W, b, u, v) {
  const K = P.skid, at = W.inBlow(b, u, v); if (at.q > 3.8) return null; let best = null; const x = u - b.u, y = v - b.v, a = x * b.cx + y * b.sy, c = -x * b.sy + y * b.cx, sd = W.seed + 89 + b.n * 101;
  const spot = (pa, pc) => [b.u + pa * b.cx - pc * b.sy, b.v + pa * b.sy + pc * b.cx], clear = (pu, pv) => { for (const o of W.records) if (o !== b && W.inBlow(o, pu, pv).q < 0.9) return false; return true; };
  const Se = b.R * K.every, side = c < 0 ? -1 : 1, i0 = Math.floor(a / Se);                                             // the leaning ones: one row on each side, five places looked at
  if (at.past < 0.6) for (let i = i0 - 3; i <= i0 + 1; i++) {
    const t = (i + 0.5) * Se / b.len, k = side * 7; if (t < 0.1 || t > 1.02 || h3(sd, i, k, 1) > K.leanFrom + (1 - K.leanFrom) * t) continue;
    const L = b.R * (K.leanShort + (K.leanLong - K.leanShort) * t) * (0.75 + 0.5 * h3(sd, i, k, 2)), an = K.out + 0.35 * (h3(sd, i, k, 3) - 0.5), w = b.R * K.thick * (0.8 + 0.5 * h3(sd, i, k, 4));
    const [pu, pv] = spot((i + 0.2 + 0.6 * h3(sd, i, k, 5)) * Se + Math.cos(an) * L * 0.8, side * (b.R * (1 - t / 3) * 0.98 + Math.sin(an) * L * 0.8)); if (!clear(pu, pv)) continue;
    best = higher(best, log(W, pu, pv, b.dir + side * an, L, w, 0, L * K.rise * (0.7 + 0.6 * h3(sd, i, k, 6)), h3(sd, i, k, 7), u, v));
  }
  const lc = b.R * K.wide;                                                                              // the heap and the fan: three layers of long narrow cells, three rows looked at in each
  for (let g = 0; g < 3; g++) { const la = b.R * K.long * (g === 2 ? 0.5 : 1), ia = Math.floor(a / la + g * 0.5), jc = Math.floor(c / lc + g * 0.5); for (let j = jc - 1; j <= jc + 1; j++) {
    const pa = (ia - g * 0.5 + 0.38 + 0.24 * h3(sd + g, ia, j, 1)) * la, pc = (j - g * 0.5 + 0.3 + 0.4 * h3(sd + g, ia, j, 2)) * lc, [pu, pv] = spot(pa, pc), f = W.inBlow(b, pu, pv), l = looseOf(f); if (!l || (f.past < 0.4 && f.q > 0.95) || h3(sd + g, ia, j, 3) > l.share * (f.past > 1.9 ? 1.2 : g < 2 ? 1 : f.past > 0.6 && f.past < 1.6 && Math.abs(f.across) < 0.75 ? 0.7 : 0) || !clear(pu, pv)) continue;
    const size = Math.min(1.25, l.size), L = la * 0.4 * size * (0.6 + 0.4 * h3(sd + g, ia, j, 4)), w = Math.min(L * 0.5, b.R * K.thick * (0.55 + 0.45 * size) * (0.75 + 0.5 * h3(sd + g, ia, j, 5)));
    best = higher(best, log(W, pu, pv, b.dir + 0.45 * clamp(f.across, -1.5, 1.5) + 0.8 * (h3(sd + g, ia, j, 6) - 0.5), L, w, f.past > 0.4 && f.past < 1.9 ? w * 1.3 * g : 0, 0, h3(sd + g, ia, j, 7), u, v));
  } }
  return best;
}
function piece(W, u, v) {
  let best = null; for (const b of W.records) if (b.shape === 'skid') best = higher(best, wreck(W, b, u, v));
  for (let g = 0; g < 2; g++) {
    const S = P.pieceGrid[g], i = Math.floor(u / S), j = Math.floor(v / S), s = W.seed + 83 + g * 11, cu = (i + 0.38 + 0.24 * h3(s, i, j, 1)) * S, cv = (j + 0.38 + 0.24 * h3(s, i, j, 2)) * S;
    let share = 0, dir = 0, big = 1, swept = false;
    for (const b of W.records) {
      const f = W.inBlow(b, cu, cv); if (b.shape === 'skid') { if (f.q < 1.3 || (f.past > 0 && f.q < 3)) swept = true; continue; } if (f.q > P.pieceReach) continue; if (f.q < 0.5) { swept = true; break; } if (g === 0 && b.D < 40) continue;
      const k = (f.q < 1 ? 0.4 * smooth((f.q - 0.45) / 0.5) : P.pieceShare / (f.q * f.q * f.q)) * (b.type === 'stomp' ? 0.35 : b.hot ? 0.3 : b.shape === 'body' ? (f.along > 0.95 ? 2.4 : 0.35) : 1); if (k > share) { share = k; big = clamp(b.R / 420, 0.65, 1.25); dir = Math.atan2(cv - b.v, cu - b.u); if (b.shape !== 'round') dir = b.dir; }
    }
    if (swept || h3(s, i, j, 3) > share) continue;
    const w = big * (g ? 11 + 5 * h3(s, i, j, 5) : 17 + 5 * h3(s, i, j, 5));   // w: half the column's width
    best = higher(best, log(W, cu, cv, dir + (h3(s, i, j, 4) - 0.5) * 2.2, w * (g ? 1 + 1.6 * h3(s, i, j, 6) : 1.8 + 2 * h3(s, i, j, 6)), w, 0, 0, h3(s, i, j, 7), u, v));
  }
  return best;
}
