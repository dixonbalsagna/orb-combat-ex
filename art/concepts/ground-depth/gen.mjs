// Origin: concept sheets for healthy ground that reads as depth: six biomes seen low, mid and high (deterministic: a fixed integer hash, no external images or fonts). Written by the Art Director session (Claude, claude-sonnet-5-5), 2026-12-18.
// Human direction: Orb, via the EP (ground B, 18 December; docs/ep/proposals/ground-speed-view-2026-12-16.md, "Depth on healthy ground"). Landscape only, no fighters. All flat colour, hard edges, fixed to the place: nothing here depends on the camera except where it is drawn.
// Run from the repo root:  node art/concepts/ground-depth/gen.mjs  ->  <biome>.svg for plains, desert, forest, mountains, tundra, city, plus numbers.json
// The picture model: a camera at height hC pitched down by `tilt`, a lens of F pixels (the game's picture reaches 15 degrees below level: F = 180 / tan 15 = 672 on a 640 x 360 view), the ground a plane with a gentle hill.
import { writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const OUT = dirname(fileURLToPath(import.meta.url));
const KEY = '#0a0d14', INK = '#1b1428', BG = '#e8e5ee';
const PW = 640, PH = 360, F = 672, CY = PH / 2;
const F1 = n => (Math.round(n * 10) / 10).toString();
const esc = t => String(t).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
const FONT = `font-family="'Segoe UI', system-ui, -apple-system, Helvetica, Arial, sans-serif"`;
const text = (x, y, t, { size = 12, weight = 400, fill = INK, anchor = 'start' } = {}) => `<text x="${F1(x)}" y="${F1(y)}" ${FONT} font-size="${size}" font-weight="${weight}" fill="${fill}" text-anchor="${anchor}">${esc(t)}</text>`;
const h2r = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16));
const r2h = a => '#' + a.map(v => Math.round(Math.max(0, Math.min(255, v))).toString(16).padStart(2, '0')).join('');
const mix = (a, b, t) => { const A = h2r(a), B = h2r(b); return r2h(A.map((v, i) => v + (B[i] - v) * t)); };
const rad = d => d * Math.PI / 180;
function hash(a, b, c, d) { let x = Math.imul(a | 0, 374761393) ^ Math.imul(b | 0, 668265263) ^ Math.imul(c | 0, 2246822519) ^ Math.imul(d | 0, 3266489917); x = Math.imul(x ^ (x >>> 13), 1274126177); return ((x ^ (x >>> 16)) >>> 0) / 4294967296; }

// Three views: the nearly level fight camera low down, a middle camera with a small tilt, and the camera high up with the tilt at its cap.
const VIEWS = [
  { id: 'low', label: 'Low: 2 body heights up, no tilt', hC: 150, tilt: 0 },
  { id: 'mid', label: 'Mid: 8 body heights up, tilted 8 degrees', hC: 600, tilt: 8 },
  { id: 'high', label: 'High: 32 body heights up, tilted 22 degrees', hC: 2400, tilt: 22 },
];
// Atmosphere: flat haze steps by ground distance (units; 1 body height = 75), toward the sky's horizon colour.
const HAZE_AT = [750, 2000, 5000, 12000], HAZE_K = [0, 0.12, 0.28, 0.48, 0.70];
const hazeStep = z => { let k = 0; while (k < HAZE_AT.length && z >= HAZE_AT[k]) k++; return k; };
// Slope shading: the ground's facing against a light from the left and above, in three flat steps.
const LIGHT = (() => { const v = [-0.5, 0.8, -0.3], n = Math.hypot(...v); return v.map(c => c / n); })();
const SLOPE_LIT = 0.93, SLOPE_SHADE = 0.68;

// ---------- the six biomes ----------
// base, patch tones (share of cells), cell size s0 (units, at the nearest octave), details of a known real size, the hill, the sky
const SPEC = {
  plains: {
    name: 'Plains', s0: 60, base: '#70a246', lit: '#8abd50', shade: '#4e7c36', sky: ['#2f7cc4', '#c4e0ee'],
    patches: [['#8abd50', 0.22], ['#4e7c36', 0.18], ['#86b04c', 0.08]],
    detail: [{ kind: 'tuft', col: '#3b7634', w: 14, h: 18, p: 0.38 }, { kind: 'stone', col: '#7e7a6e', w: 16, h: 9, p: 0.05 }],
    hill: (x, z) => 105 * Math.exp(-(((x - 260) / 280) ** 2 + ((z - 1700) / 420) ** 2)) + 40 * Math.exp(-(((x + 380) / 200) ** 2 + ((z - 900) / 260) ** 2)),
    seam: 0.10,
    cues: 'Dry-earth patches of a second and third tone, each about 60 units across (0.8 body height); tufts 14 wide and 18 tall; a stone now and then.'
  },
  desert: {
    name: 'Desert', s0: 44, sx: 2.8, base: '#d8b868', lit: '#ecd28c', shade: '#a88a44', sky: ['#3c94d0', '#f0e4c0'],
    patches: [['#ecd28c', 0.0], ['#a88a44', 0.0]],
    ripple: ['#d8b868', '#ecd28c', '#c4a456'],
    detail: [{ kind: 'stone', col: '#b87a44', w: 20, h: 11, p: 0.06 }],
    hill: (x, z) => 150 * Math.exp(-(((x - 120) / 520) ** 2 + ((z - 2200) / 900) ** 2)) + 30 * Math.sin(z / 380 + x / 900),
    seam: 0.0, jitter: 0.04,
    cues: 'Sand ripples: bands 44 units deep and 123 wide, three tones in rotation, so the crests run across the view and converge; dune slopes lit left, shaded right; sparse rock.'
  },
  forest: {
    name: 'Forest floor', s0: 54, base: '#487a38', lit: '#5e9446', shade: '#335a2a', sky: ['#2f7cc4', '#c0dce8'],
    patches: [['#335a2a', 0.30], ['#4e3a28', 0.14], ['#5e9446', 0.12]],
    detail: [{ kind: 'fern', col: '#327c3a', w: 20, h: 22, p: 0.30 }, { kind: 'stone', col: '#6e6a5e', w: 14, h: 8, p: 0.04 }],
    hill: (x, z) => 90 * Math.exp(-(((x + 200) / 300) ** 2 + ((z - 1500) / 450) ** 2)),
    seam: 0.08,
    cues: 'A dark floor with leaf-litter patches of soil brown, ferns 20 wide and 22 tall, mossy lit patches; the darkest of the six.'
  },
  mountains: {
    name: 'Mountains', s0: 64, base: '#7e786c', lit: '#aea28a', shade: '#524e46', sky: ['#3a82c8', '#c4daea'],
    patches: [['#aea28a', 0.20], ['#524e46', 0.18]],
    strata: ['#7e786c', '#aea28a', '#6a665c'],
    detail: [{ kind: 'boulder', col: '#524e46', w: 36, h: 26, p: 0.22 }],
    hill: (x, z) => 330 * Math.exp(-(((x - 80) / 360) ** 2 + ((z - 1800) / 620) ** 2)) + 110 * Math.exp(-(((x + 420) / 220) ** 2 + ((z - 1000) / 300) ** 2)) + 26 * Math.abs(Math.sin(x / 210 + z / 330)) + 34 * Math.exp(-(((x - 600) / 260) ** 2 + ((z - 3200) / 900) ** 2)) * 3,
    seam: 0.0,
    cues: 'Rock in strata: the colour changes every 20 units of height, so the bands trace the slope like contour lines; boulders 36 wide and 26 tall, lit left, shaded right.'
  },
  tundra: {
    name: 'Tundra', s0: 58, base: '#738868', lit: '#7a9a59', shade: '#53664c', sky: ['#4a88c4', '#cadce8'],
    patches: [['#e4ecf0', 0.32], ['#5a5448', 0.10], ['#7a9a59', 0.10]],
    detail: [{ kind: 'tuft', col: '#5f7248', w: 16, h: 14, p: 0.30 }, { kind: 'stone', col: '#777472', w: 18, h: 10, p: 0.07 }],
    hill: (x, z) => 95 * Math.exp(-(((x - 300) / 300) ** 2 + ((z - 1600) / 480) ** 2)) + 50 * Math.exp(-(((x + 300) / 240) ** 2 + ((z - 1100) / 300) ** 2)),
    seam: 0.06,
    cues: 'Lichen-green ground with snow in big patches (a third of the cells), bare soil, tussocks 16 wide; the patches shrink and run together with distance.'
  },
  city: {
    name: 'City street', s0: 90, base: '#4b4f5c', lit: '#767a88', shade: '#3a3d48', sky: ['#3a82c8', '#c4daea'],
    patches: [], detail: [], hill: () => 0, seam: 0.14, jitter: 0,
    cues: 'Three greys in large shapes: road, pavement, kerb; paving joints every 90 units; a dashed centre line; street lamps 110 tall every 360, with a hard shadow.'
  },
};

// ---------- the projection ----------
function project(v, x, z, h) {
  const th = rad(v.tilt), hc = v.hC - h, yc = hc * Math.cos(th) - z * Math.sin(th), zc = z * Math.cos(th) + hc * Math.sin(th);
  if (zc <= 4) return null;
  return [PW / 2 + F * x / zc, CY + F * yc / zc, zc];
}
function zNearOf(v) { let lo = 5, hi = 60000; for (let i = 0; i < 50; i++) { const m = (lo + hi) / 2, p = project(v, 0, m, 0); if (p && p[1] <= PH + 30) hi = m; else lo = m; } return hi; }
function zFarOf(v) { const th = rad(v.tilt), horizonY = CY - F * Math.tan(th); if (horizonY > -6) return 90000; let lo = 5, hi = 400000; for (let i = 0; i < 50; i++) { const m = (lo + hi) / 2, p = project(v, 0, m, 0); if (p && p[1] <= -12) hi = m; else lo = m; } return hi; }
const Z0 = 600;           // the nearest octave of the ground pattern: cells of s0 up to 1200 units away, then 2 x s0, 4 x s0 ...
const octave = z => Math.max(0, Math.floor(Math.log2(Math.max(z, 1) / Z0)));

// ---------- drawing one biome view ----------
function drawView(sp, v, seed) {
  const out = [], th = rad(v.tilt), horizonY = CY - F * Math.tan(th), pal = id => id;
  const add = s => out.push(s);
  const hazeCol = sp.sky[1];
  const poly = (pts, fill, stroke, sw) => add(`<polygon points="${pts.map(p => F1(p[0]) + ',' + F1(p[1])).join(' ')}" fill="${fill}"${stroke ? ` stroke="${stroke}" stroke-width="${sw}" stroke-linejoin="round"` : ''}/>`);
  // the sky: three flat bands above the horizon (none when it is out of the picture)
  if (horizonY > 0) { const y = Math.min(horizonY, PH); add(`<rect x="0" y="0" width="${PW}" height="${F1(y * 0.45)}" fill="${sp.sky[0]}"/><rect x="0" y="${F1(y * 0.45)}" width="${PW}" height="${F1(y * 0.3 + 0.5)}" fill="${mix(sp.sky[0], sp.sky[1], 0.5)}"/><rect x="0" y="${F1(y * 0.75)}" width="${PW}" height="${F1(y * 0.25 + 0.5)}" fill="${sp.sky[1]}"/>`); }
  const farCol = mix(sp.base, hazeCol, HAZE_K[4]);
  add(`<rect x="0" y="${F1(Math.max(horizonY, 0))}" width="${PW}" height="${F1(PH - Math.max(horizonY, 0))}" fill="${farCol}"/>`);
  const zN = zNearOf(v) * 0.55, zF = zFarOf(v);
  const hazed = (c, z) => { const k = HAZE_K[hazeStep(z)]; return k ? mix(c, hazeCol, k) : c; };
  const rows = []; let z = zN;
  while (z < zF && rows.length < 700) { const k = octave(z), s = sp.s0 * Math.pow(2, k), nextOct = Z0 * Math.pow(2, k + 1), z2 = Math.min(z + s, k === 0 && z < Z0 ? Z0 : nextOct, zF); rows.push({ z, z2: Math.max(z2, z + 1), k, s }); z = Math.max(z2, z + 1); }
  const H = sp.hill || (() => 0);
  const drawable = [];
  for (let ri = rows.length - 1; ri >= 0; ri--) { // far to near
    const { z: za, z2: zb, k, s } = rows[ri], sx = s * (sp.sx || 1), jz = Math.round(za / s);
    const pa = project(v, 0, za, 0), pb = project(v, 0, zb, 0); if (!pa || !pb) continue;
    const zcMax = Math.max(pa[2], pb[2]), X = (PW / 2 + 40) / F * zcMax;
    const i0 = Math.floor(-X / sx), i1 = Math.ceil(X / sx);
    for (let i = i0; i < i1; i++) {
      const JIT = sp.jitter === undefined ? 0.26 : sp.jitter, jx = (ii, zz) => ii * sx + (hash(seed + 3, k, ii, Math.round(zz * 4)) - 0.5) * 2 * JIT * sx;
      const xaA = jx(i, za), xbA = jx(i + 1, za), xaB = jx(i, zb), xbB = jx(i + 1, zb), xa = i * sx, xb = xa + sx, xm = xa + sx / 2, zm = (za + zb) / 2;
      const h00 = H(xa, za), h10 = H(xb, za), h01 = H(xa, zb), h11 = H(xb, zb);
      const q = [project(v, xaA, za, h00), project(v, xbA, za, h10), project(v, xbB, zb, h11), project(v, xaB, zb, h01)];
      if (q.some(p => !p)) continue;
      if (q.every(p => p[1] < -10 || p[1] > PH + 10) || q.every(p => p[0] < -10) || q.every(p => p[0] > PW + 10)) continue;
      // the cell's tone
      const r = hash(seed, k, i, jz);
      let c = sp.base;
      if (sp.name === 'City street') c = cityTone(xm, zm, i, jz, k, r);
      else {
        let acc = 0; for (const [pc, share] of sp.patches) { acc += share; if (r < acc) { c = pc; break; } }
        if (sp.ripple) c = sp.ripple[((jz % 3) + 3) % 3];
        if (sp.strata) { const hm = (h00 + h10 + h01 + h11) / 4; if (hm >= 40) c = sp.strata[((Math.floor(hm / 20) % 3) + 3) % 3]; }
      }
      // the slope: three flat steps by the facing of the cell
      const dx = sx, dz = zb - za, hx = ((h10 - h00) + (h11 - h01)) / (2 * dx), hz = ((h01 - h00) + (h11 - h10)) / (2 * dz), nn = Math.hypot(hx, 1, hz);
      const d = (-hx * LIGHT[0] + 1 * LIGHT[1] + -hz * LIGHT[2]) / nn;
      if (d > SLOPE_LIT) c = mix(c, '#fff4dc', 0.12); else if (d < SLOPE_SHADE) c = mix(c, '#171a30', 0.20);
      const col = hazed(c, zm);
      const screenW = F * sx / Math.max(q[0][2], q[3][2]);
      const seam = sp.seam && screenW >= 7 && k <= 3 ? mix(col, '#1a1410', sp.seam) : null;
      drawable.push([ri, q, col, seam]);
    }
  }
  // draw row by row from the far side, each row's details after its cells
  let ri = -1, rowCells = [];
  const flush = () => {};
  for (const [r, q, col, seam] of drawable) poly(q, col, seam, 0.6);
  // details of a known size: near octaves only, each with a hard contact shadow
  const det = [];
  for (let rj = rows.length - 1; rj >= 0; rj--) {
    const { z: za, z2: zb, k, s } = rows[rj]; if (k > 1 || !sp.detail.length) continue;
    const sx = s * (sp.sx || 1), jz = Math.round(za / s), pa = project(v, 0, za, 0); if (!pa) continue;
    const X = (PW / 2 + 40) / F * pa[2];
    for (let i = Math.floor(-X / sx); i < Math.ceil(X / sx); i++) {
      sp.detail.forEach((dd, di) => {
        if (hash(seed + 7 + di, k, i, jz) > dd.p) return;
        const x = i * sx + hash(seed + 11 + di, i, jz, k) * sx, zz = za + hash(seed + 13 + di, i, jz, k) * (zb - za), hh = H(x, zz), zm = zz;
        const b0 = project(v, x - dd.w / 2, zz, hh), b1 = project(v, x + dd.w / 2, zz, hh), tp = project(v, x, zz, hh + dd.h); if (!b0 || !b1 || !tp) return;
        if (tp[1] < -20 || tp[1] > PH + 40 || tp[0] < -20 || tp[0] > PW + 20) return;
        const sh = [project(v, x - dd.w / 2, zz, hh), project(v, x + dd.w * 1.1, zz, hh), project(v, x + dd.w * 1.3, zz + dd.w * 0.5, hh), project(v, x - dd.w * 0.1, zz + dd.w * 0.5, hh)];
        if (sh.every(p => p)) det.push([zm, 'shadow', sh, hazed(mix(sp.base, '#171a30', 0.45), zm)]);
        const colr = hazed(dd.col, zm), litc = hazed(mix(dd.col, '#fff4dc', 0.18), zm);
        if (dd.kind === 'tuft' || dd.kind === 'fern') { const m = project(v, x, zz, hh + dd.h * 0.4); det.push([zm, 'tri', [b0, [m[0] - (b1[0] - b0[0]) * 0.12, m[1]], tp], litc]); det.push([zm, 'tri', [b1, [m[0] + (b1[0] - b0[0]) * 0.12, m[1]], tp], colr]); det.push([zm, 'tri', [b0, b1, [m[0], m[1]]], colr]); }
        else if (dd.kind === 'stone' || dd.kind === 'boulder') { const mid = project(v, x, zz, hh + dd.h * 0.6), lft = project(v, x - dd.w * 0.5, zz, hh + dd.h * 0.35), rgt = project(v, x + dd.w * 0.5, zz, hh + dd.h * 0.35); if (mid && lft && rgt) { det.push([zm, 'tri', [b0, lft, tp, mid], litc]); det.push([zm, 'tri', [b1, rgt, tp, mid], colr]); det.push([zm, 'tri', [b0, b1, mid], mix(colr, '#171a30', 0.2)]); } }
      });
    }
  }
  if (sp.name === 'City street') cityProps(v, det, hazed);
  det.sort((a, b) => b[0] - a[0]);
  for (const [zm, kind, pts, col] of det) poly(pts, col, kind === 'seam' ? mix(col, '#1a1410', 0.18) : null, 0.6);
  return out.join('');
}
// the city: road, kerb, pavement, apron: three greys in large shapes
function cityTone() { return '#3a3d48'; } // the plot beyond the street; the road and the pavement are laid on it as strips of real width, so they never shrink to nothing in the distance
function cityProps(v, det, hazed) {
  // the road (540 wide) and the two pavements (252 wide each) as strips at every distance, then paving tiles and asphalt patches near the camera
  const seg = z => Math.max(200, z * 0.25);
  const strip = (x0, x1, col, key) => { for (let z = 100; z < 60000; z += seg(z)) { const z2 = z + seg(z) + 2, a = project(v, x0, z, 0), b = project(v, x1, z, 0), c = project(v, x1, z2, 0), d = project(v, x0, z2, 0); if (a && b && c && d) det.push([z + 3e6, 'tri', [a, b, c, d], hazed(col, z)]); } };
  strip(-270, 270, '#4b4f5c'); strip(288, 540, '#767a88'); strip(-540, -288, '#767a88');
  const tile = (x0, x1, z0, col, key) => { const a = project(v, x0, z0, 0), b = project(v, x1, z0, 0), c = project(v, x1, z0 + 90, 0), d = project(v, x0, z0 + 90, 0); if (a && b && c && d) det.push([z0 + 2e6, 'seam', [a, b, c, d], hazed(col, z0)]); };
  for (let zi = 0; zi < 30; zi++) { const z0 = 90 * Math.round(240 / 90) + zi * 90; for (let xi = -6; xi < 6; xi++) { const r = hash(77, xi, zi, 5); if (r < 0.14) tile(xi * 90 + 0, xi * 90 + 90, z0, '#454957'); else if (r < 0.24) tile(xi * 90, xi * 90 + 90, z0, '#51556a'); } for (const side of [-1, 1]) for (let xi = 0; xi < 3; xi++) { const x0 = side > 0 ? 288 + xi * 84 : -288 - (xi + 1) * 84, r = hash(78, xi * side, zi, 6); tile(x0, x0 + 84, z0, r < 0.14 ? '#6c7080' : r < 0.26 ? '#80849a' : '#767a88'); } }
  // the kerb (18 wide) and the dashed centre line (14 wide, 50 long every 120) as strips of a known size, laid on the ground
  for (const side of [-1, 1]) for (let z = 200; z < 30000; z += Math.max(200, z * 0.25)) { const z2 = z + Math.max(200, z * 0.25) + 2, a = project(v, side * 270, z, 0), b = project(v, side * 288, z, 0), c = project(v, side * 288, z2, 0), d = project(v, side * 270, z2, 0); if (a && b && c && d) det.push([z + 1e6, 'tri', [a, b, c, d], hazed('#9a9eab', z)]); }
  for (let z = 400; z < 3600; z += 120) { const a = project(v, -7, z, 0), b = project(v, 7, z, 0), c = project(v, 7, z + 50, 0), d = project(v, -7, z + 50, 0); if (a && b && c && d) det.push([z + 1e6, 'tri', [a, b, c, d], hazed('#d8cfae', z)]); }
  for (const side of [-1, 1]) for (let z = 480; z < 4400; z += 360) {
    const x = side * 470, b = project(v, x, z, 0), t = project(v, x, z, 110), b2 = project(v, x + 6, z, 0), t2 = project(v, x + 6, z, 110); if (!b || !t || !b2 || !t2) continue;
    const sh = [project(v, x, z, 0), project(v, x + 5, z, 0), project(v, x + 150 * -side * -1, z + 90, 0), project(v, x + 140 * -side * -1 - 5, z + 90, 0)];
    if (sh.every(p => p)) det.push([z, 'shadow', sh, hazed('#33353f', z)]);
    det.push([z, 'tri', [b, b2, t2, t], hazed('#2d3038', z)]);
    const arm = project(v, x - side * 34, z, 110), arm2 = project(v, x - side * 34, z, 104); if (arm && arm2) det.push([z, 'tri', [t, t2, arm, arm2], hazed('#2d3038', z)]);
  }
}

// ---------- the sheet ----------
function sheet(id) {
  const sp = SPEC[id], W = 3 * PW + 4 * 20, HH = 20 + 70 + PH + 190, o = [];
  o.push(`<rect width="${W}" height="${HH}" fill="${BG}"/>`);
  o.push(text(20, 40, `${sp.name}: healthy ground read for depth`, { size: 26, weight: 700 }));
  o.push(text(20, 62, sp.cues, { size: 12.5, fill: '#4a4560' }));
  o.push(text(20, 80, 'Landscape only. Flat colour, hard edges, fixed to the planet. One scene, three cameras: the pattern is the same real size in all three, so only the distance changes how it looks.', { size: 12, fill: '#8a2e3a', weight: 600 }));
  VIEWS.forEach((v, i) => {
    const x = 20 + i * (PW + 20), y = 90;
    o.push(`<svg x="${x}" y="${y}" width="${PW}" height="${PH}" viewBox="0 0 ${PW} ${PH}" overflow="hidden">${drawView(sp, v, 41 + id.length)}</svg>`);
    o.push(`<rect x="${x}" y="${y}" width="${PW}" height="${PH}" fill="none" stroke="#8a849c" stroke-width="1.2"/>`);
    o.push(text(x + 8, y + 18, v.label, { size: 13, weight: 700, fill: '#fbf9fd' }));
  });
  // the numbers: tones, the haze steps, the pattern's size on screen
  const ny = 90 + PH + 26;
  o.push(text(20, ny, 'Ground tones (lit, base, shade) and the same base through the five haze steps, near to far', { size: 13, weight: 700 }));
  const tones = [sp.lit, sp.base, sp.shade], ramp = HAZE_K.map(k => mix(sp.base, sp.sky[1], k));
  tones.forEach((c, i) => { o.push(`<rect x="${20 + i * 58}" y="${ny + 12}" width="54" height="30" fill="${c}" stroke="${KEY}"/>`); o.push(text(20 + i * 58, ny + 56, c, { size: 10.5, fill: '#4a4560' })); });
  ramp.forEach((c, i) => { o.push(`<rect x="${240 + i * 74}" y="${ny + 12}" width="70" height="30" fill="${c}" stroke="${KEY}"/>`); o.push(text(240 + i * 74, ny + 56, c + ' ' + HAZE_K[i], { size: 10.5, fill: '#4a4560' })); });
  o.push(text(240, ny + 72, `Haze steps begin at ${HAZE_AT.map(z => z + ' u').join(', ')}; the haze colour is the sky's horizon, ${sp.sky[1]}.`, { size: 11, fill: '#4a4560' }));
  const sizes = [600, 1200, 2400, 6000, 12000].map(z => `${z}: ${F1(F * sp.s0 * (sp.sx || 1) * Math.pow(2, octave(z)) / (z)) } px`).join('   ');
  o.push(text(20, ny + 100, `Pattern cell ${sp.s0}${sp.sx ? ' x ' + Math.round(sp.s0 * sp.sx) : ''} units at the nearest octave, doubling every doubling of distance beyond 600 u. On-screen width at ground distance (level camera): ${sizes}.`, { size: 11.5 }));
  o.push(text(20, ny + 118, `Seams only where a cell is 7 px or wider on screen. Details only in the first two octaves. Slope: lit above ${SLOPE_LIT} (lighten 12%), shade below ${SLOPE_SHADE} (darken 20%), against a light from the left and above.`, { size: 11.5 }));
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${HH}" viewBox="0 0 ${W} ${HH}">${o.join('')}</svg>\n`;
}

const numbers = {};
for (const id of Object.keys(SPEC)) {
  writeFileSync(join(OUT, id + '.svg'), sheet(id));
  const sp = SPEC[id]; numbers[id] = { base: sp.base, lit: sp.lit, shade: sp.shade, patches: sp.patches, cell_units: sp.s0, cell_x_factor: sp.sx || 1, details: sp.detail.map(d => ({ kind: d.kind, colour: d.col, width: d.w, height: d.h, per_cell: d.p })), haze_colour: sp.sky[1], haze_ramp: HAZE_K.map(k => mix(sp.base, sp.sky[1], k)) };
}
writeFileSync(join(OUT, 'numbers.json'), JSON.stringify({ views: VIEWS, haze_at_units: HAZE_AT, haze_mix: HAZE_K, slope: { light: LIGHT.map(v => Math.round(v * 100) / 100), lit_above: SLOPE_LIT, shade_below: SLOPE_SHADE }, octave_start_units: Z0, lens_px: F, biomes: numbers }, null, 2) + '\n');
console.log('wrote', Object.keys(SPEC).join(', '));
