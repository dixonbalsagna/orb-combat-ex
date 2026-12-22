// The game's planet as it is now (sim/world: planet.gd ground and surfAt, land.gd, climate.gd), and the same planet with the plates on (plateb.gd, off in the game). Ported to plain JavaScript for pictures.
// Medium size, no dials, no towns, lakes or rivers. The numbers are read from the game's own data files. planet(seed, plates) gives sample(x, y, z): [height, fine biome id].
import { readFileSync } from 'node:fs'; import { fbm, ss, sin, cos, pow, createRng, next, PI } from '../lib/det.mjs'; import { CFG, ground as stored, surf } from './base.mjs'; import { makePlates, plateGround } from './plates.mjs';
const data = (n) => JSON.parse(readFileSync(new URL('../../../data/biomes/' + n + '.json', import.meta.url), 'utf8')), L = data('land'), C = data('climate'), PLATES = data('plates-b').params, clamp = (v, a, b) => Math.max(a, Math.min(b, v));
export const FINE = C.fine.map((f) => f.name);
// ---- land.gd: the plates of today, the ranges and rifts on their edges, the shoreline, plateaus and canyons
const unit = (r) => { const z = -1 + 2 * next(r), a = 2 * PI * next(r), q = Math.sqrt(1 - z * z); return [q * cos(a), z, q * sin(a)]; };
function platesOf(seed) {
  const D = L.plates, r = createRng((seed + D.seed) >>> 0), out = [];
  for (let i = 0; i < D.n; i++) {
    let best = unit(r); if (i > 0) { let bd = -1e9; for (let k = 0; k < D.tries; k++) { const c = k === 0 ? best : unit(r); let m = 1e9; for (const p of out) m = Math.min(m, 1 - (c[0] * p.c[0] + c[1] * p.c[1] + c[2] * p.c[2])); if (m > bd) { bd = m; best = c; } } }
    const u = unit(r), d = u[0] * best[0] + u[1] * best[1] + u[2] * best[2]; let t = [u[0] - d * best[0], u[1] - d * best[1], u[2] - d * best[2]], l = Math.sqrt(t[0] * t[0] + t[1] * t[1] + t[2] * t[2]); if (l < 1e-6) { t = [1, 0, 0]; l = 1; }
    const sp = D.speedMin + (1 - D.speedMin) * next(r); out.push({ c: best, v: t.map((x) => x / l * sp) });
  }
  return out;
}
const bump = (x, w) => { const q = (x / (2.5 * w)) ** 2; return q >= 1 ? 0 : (1 - q) * (1 - q); };
function edges(pl, seed, x, y, z) {   // land.gd _terms: how strongly plates close (ranges) and part (rifts) here
  const D = L.plates, wr = L.ranges.width, wf = L.rifts.width, wm = Math.max(wr, wf), cut = 2.5 * wm, wg = 0.5 * wm, reach = 2.5 * wg, dk = pl.map((p) => x * p.c[0] + y * p.c[1] + z * p.c[2]), b1 = Math.max(...dk); let a = 0, b = 0, wob = null;
  for (let i = 0; i < pl.length; i++) { if (dk[i] < b1 - reach) continue; const gate = bump(b1 - dk[i], wg);
    for (let k = 0; k < pl.length; k++) {
      if (k === i || dk[k] > dk[i] || (dk[k] === dk[i] && k < i) || dk[i] - dk[k] > cut + D.wobAmp) continue; if (wob === null) wob = (fbm(x, y, z, D.wobScale, D.wobOct, seed + D.wobSeed) - 0.5) * 2 * D.wobAmp;
      const e = dk[i] - dk[k] + wob; if (Math.abs(e) > cut) continue; const p = pl[i], q = pl[k]; let t = [q.c[0] - p.c[0], q.c[1] - p.c[1], q.c[2] - p.c[2]]; const dp = t[0] * x + t[1] * y + t[2] * z; t = [t[0] - dp * x, t[1] - dp * y, t[2] - dp * z]; const l = Math.sqrt(t[0] * t[0] + t[1] * t[1] + t[2] * t[2]); if (l < 1e-9) continue;
      const conv = clamp(((p.v[0] - q.v[0]) * t[0] + (p.v[1] - q.v[1]) * t[1] + (p.v[2] - q.v[2]) * t[2]) / l * 0.5, -1, 1), mc = L.ranges.minConv; if (conv > mc) a += (conv - mc) / (1 - mc) * bump(e, wr) * gate; else if (conv < -mc) b += (-conv - mc) / (1 - mc) * bump(e, wf) * gate;
    } }
  return [a, b];
}
function shape(pl, seed, x, y, z, h) {   // land.gd shape
  const [a, b] = edges(pl, seed, x, y, z), g = L.ranges, co = L.coast, p = L.plateaus, c = L.canyons, sm = (v) => ss(clamp(v, 0, 1)), ridged = (sc, o, s) => 1 - Math.abs(2 * fbm(x, y, z, sc, o, s) - 1);
  if (a > 0) h += g.amp * a * (g.ridgeLo + (1 - g.ridgeLo) * ridged(g.ridgeScale, g.ridgeOct, seed + g.ridgeSeed)) * (g.sea + (1 - g.sea) * sm((h + 600) / 900));
  if (b > 0) { const lw = sm((h + 100) / 300); h += b * (L.rifts.seaRidge * (1 - lw) - L.rifts.amp * lw); }
  const w = bump(h, co.band); if (w > 0) h += w * ((fbm(x, y, z, co.scaleA, co.octA, seed + co.seed) - 0.5) * 2 * co.ampA + (fbm(x, y, z, co.scaleB, co.octB, seed + co.seed + 17) - 0.5) * 2 * co.ampB);
  const fi = sm((h - p.above) / p.fade); if (fi > 0) { const s = sm((fbm(x, y, z, p.maskScale, p.maskOct, seed + p.maskSeed) - p.maskLo) / (p.maskHi - p.maskLo)) * fi; if (s > 0) { const t = h / p.step, f = Math.floor(t); h += ((f + sm((t - f - 0.5) / p.riser + 0.5)) * p.step - h) * p.mix * s; const cf = sm((h - c.above) / p.fade); if (cf > 0) h -= c.depth * sm((ridged(c.scale, c.oct, seed + c.seed) - c.edge) / (1 - c.edge)) * s * cf; } }
  return h;
}
// ---- climate.gd: the moisture the wind carries, on its grid; then temperature, moisture and the table
const wetBand = (y) => { const c = Math.sqrt(Math.max(0, 1 - y * y)), c3 = 4 * c * c * c - 3 * c; return 0.5 + 0.5 * (2 * c3 * c3 - 1); }, westerly = (y) => { const c = Math.sqrt(Math.max(0, 1 - y * y)); return 0.5 - 0.5 * (2 * (3 * y - 4 * y * y * y) * (4 * c * c * c - 3 * c)); };
function carry(ground) {
  const { w, h } = C.grid, d = C.moist, ht = new Float32Array(w * h), ways = [new Float32Array(w * h), new Float32Array(w * h)], mix = new Float32Array(w * h), vb = new Float32Array(w * h), adv = new Float32Array(w * h);
  for (let r = 0; r < h; r++) { const y = -1 + (r + 0.5) * 2 / h, c = Math.sqrt(1 - y * y); for (let k = 0; k < w; k++) { const t = 2 * PI * (k + 0.5) / w; ht[r * w + k] = ground(c * cos(t), y, c * sin(t)); } }
  for (let r = 0; r < h; r++) for (let dir = 0; dir < 2; dir++) { let m = 0; for (let lap = 0; lap < 2 * w; lap++) { const k = dir === 0 ? lap % w : w - 1 - lap % w, kp = dir === 0 ? (k - 1 + w) % w : (k + 1) % w, hh = ht[r * w + k]; m = hh < 0 ? Math.min(1, m + d.evap) : Math.max(0, m - d.rain0 - d.rainOro * Math.max(0, hh - Math.max(ht[r * w + kp], 0)) / d.oroH); if (lap >= w) ways[dir][r * w + k] = m; } }
  for (let r = 0; r < h; r++) { const we = westerly(-1 + (r + 0.5) * 2 / h); for (let k = 0; k < w; k++) mix[r * w + k] = ways[0][r * w + k] * we + ways[1][r * w + k] * (1 - we); }
  for (let r = 0; r < h; r++) for (let k = 0; k < w; k++) vb[r * w + k] = mix[r * w + k] * (1 - 2 * d.blur) + mix[Math.max(0, r - 1) * w + k] * d.blur + mix[Math.min(h - 1, r + 1) * w + k] * d.blur;
  for (let r = 0; r < h; r++) for (let k = 0; k < w; k++) adv[r * w + k] = vb[r * w + k] * (1 - 2 * d.blurLon) + vb[r * w + (k - 1 + w) % w] * d.blurLon + vb[r * w + (k + 1) % w] * d.blurLon;
  return (x, y, z) => { const fr = (y + 1) * 0.5 * h - 0.5, r0 = Math.floor(fr), tr = fr - r0, ra = clamp(r0, 0, h - 1), rb = clamp(r0 + 1, 0, h - 1), fk = ((Math.atan2(z, x) / (2 * PI) + 1) % 1) * w - 0.5, k0 = Math.floor(fk), tk = fk - k0, ka = (k0 + w) % w, kb = (k0 + 1) % w; return (adv[ra * w + ka] * (1 - tk) + adv[ra * w + kb] * tk) * (1 - tr) + (adv[rb * w + ka] * (1 - tk) + adv[rb * w + kb] * tk) * tr; };
}
// Ranges as chains of peaks (off in the game; the trial for World's plateb.gd). planet(seed, true, RANGES).
export const RANGES = { wide: 2.6, short: 0.75, rangeH: 6400, apron: 0.25, crestLo: 0.7, peakScale: 1800, knee: 4000, upCap: 6200, seg: 0.17, pass: 0.35, low: 0.6, stray: 0.4, stream: 4010, mountainAbove: 3200, highlandH: 2300 };
// The same width, passes and foothills with jagged peaks, taller. planet(seed, true, JAGGED).
export const JAGGED = { ...RANGES, rangeH: 11000, crestLo: 0.15, peakScale: 1700, peakOct: 3, knee: 4600, upCap: 5400, seg: 0.16, pass: 0.18, low: 0.45, jag: 0.45, jagLo: 0.15, jagW: 0.75 };
// 3b, a trial beside it: fewer, larger summits standing apart on a lower ridge, with the noise kept off their tops. planet(seed, true, JAGGED_B).
export const JAGGED_B = { ...RANGES, rangeH: 11000, apron: 0.29, crestLo: 0.72, peakScale: 1700, peakOct: 3, knee: 4700, upCap: 5900, seg: 0.1, sway: 1.3, pass: 0.26, low: 0.66, stray: 0.35, peakW: 1, even: 1.5, body: 0.7, jag: 0.3, jagLo: 0.15, jagW: 0.75, tip: 0.7 };
// Option 4: 3b with crags. turn: how far tall and short peaks take turns along a range. shrink: how much smaller all round the shortest peak is. best: where two ranges overlap the higher
// mountain stands. shoulder: a second, lower step on about half the peaks. ribs: how many gullies round a peak, higher is more. ribDeep: how much of the height a gully takes. ribRun: how much
// they wander on the way down. ribFrom, ribOff: how far from the top and from the ridge line they start. ribLo: how broad the ribs between them are.
export const RIBBED = { ...JAGGED_B, best: 1, low: 0.5, pass: 0.32, turn: 0.5, shrink: 0.15, even: 2.5, shoulder: 0.45, ribs: 1.6, ribDeep: 0.8, ribRun: 0.4, ribFrom: 0.15, ribOff: 0.35, ribLo: 0.45 };
// params: numbers laid over World's plates-b.json, for a trial ({ landShare: 0.8 })
export function planet(seed, plates, ranges = null, params = {}) {
  const pl = platesOf(seed), S = plates ? makePlates(seed, { ...PLATES, ...params }) : null; if (S) { S.plainY = true; S.ranges = ranges; }
  const cfg = { ...C.planet, mountainAbove: plates ? (ranges && ranges.mountainAbove) || C.b.mountainAbove : CFG.mountainAbove }, highland = plates ? (ranges && ranges.highlandH) || C.b.highlandH : C.highland.h, T = C.temp, M = C.moist, F = (n) => FINE.indexOf(n);
  const ground = plates ? (x, y, z) => plateGround(S, x, y, z) : (x, y, z) => { const e = (fbm(x, y, z, CFG.contScale, CFG.contOct, seed) - 0.5) * 2; let h = (e + CFG.seaShift) * CFG.hMul; if (e > CFG.rangeFrom) h += (e - CFG.rangeFrom) * CFG.rangeMul * (CFG.reliefBase + fbm(x, y, z, CFG.reliefScale, CFG.reliefOct, seed + CFG.sRelief)) * L.keep; return shape(pl, seed, x, y, z, h); };
  const wind = carry(ground), P = { seed, plates, ground, S, why: null, volc: 0 };
  const climate = (x, y, z, h) => { const yj = clamp(y + (fbm(x, y, z, T.jitScale, 2, seed + T.jitSeed) - 0.5) * 2 * T.jit, -1, 1), t = T.eq * pow(Math.sqrt(Math.max(0, 1 - yj * yj)), T.pow) - T.lapse * Math.max(h, 0) / T.hScale + (fbm(x, y, z, T.noiseScale, T.noiseOct, seed + T.seed) - 0.5) * 2 * T.noiseAmp; return [t, clamp(M.wBand * wetBand(yj) + M.wAdv * wind(x, y, z) + M.bias + (fbm(x, y, z, M.noiseScale, M.noiseOct, seed + M.seed) - 0.5) * 2 * M.wNoise, 0, 1)]; };
  const plain = (s, x, y, z, h) => {   // climate.gd plain
    if (h < 0) return F('ocean'); const bv = plates && P.volc > PLATES.volcanic, V = C.volcanic; if (h > cfg.mountainAbove && !bv) return F('mountains'); const [t, m] = climate(x, y, z, h);
    if (bv && t >= C.tempEdges[0] && h >= C.coast.beachH) return F('volcanic'); if (h > cfg.mountainAbove) return F('mountains'); if (!plates && h >= V.hMin && fbm(x, y, z, V.scale, V.oct, seed + V.seed) > V.above) return F('volcanic');
    if (h >= highland) return F('highland'); if (h < C.coast.beachH) return F('beach'); if (m >= C.wetland.moistMin && h < C.wetland.hMax && t >= C.wetland.tempMin) return F('wetland');
    return C.table[C.tempEdges.filter((e) => t >= e).length][C.moistEdges.filter((e) => m >= e).length];
  };
  P.sample = (x, y, z) => {   // planet.gd surfAt: base.mjs has it; the climate's own polar lines go in for this one read, and the wobble of the polar edge
    const keep = { polarY: CFG.polarY, packEdgeY: CFG.packEdgeY, southMaskY: CFG.southMaskY }, po = L.polar; Object.assign(CFG, C.planet); CFG.polarY += (fbm(x, y, z, po.scale, po.oct, seed + po.seed) - 0.5) * 2 * po.amp;
    const r = surf(seed, x, y, z, (s, a, b, c) => { const h = ground(a, b, c); if (S) { P.volc = S.volc; P.why = S.why; } return h; }, plain); Object.assign(CFG, keep); return r;
  };
  return P;
}
