// The fight's own camera on broken ground (docs/camera/broken-ground.md): level, the eye a little above the feet, everything
// in front of the fighters' line pressed down under the sight line, so each hole is seen cut open along the fight.
// Sizes: docs/design/ground-that-breaks.md sections 1.4, 1.5 and 1.9. A column by column draw of a height field, no browser needed.
// Usage: node fightview.mjs <out-dir> [only-view]   writes <out-dir>/fv-<view>.png and fv.html (the sheet, for one capture)
import * as G from './lib.mjs';
import ROCK from './kinds/rock.mjs';
import SOIL from './kinds/soil.mjs';
import PAVING from './kinds/paving.mjs';
import SAND from './kinds/sand.mjs';
import ICE from './kinds/ice.mjs';
import { KINDS, SHAPE, pattern, pieces } from './rockkinds.mjs';
import { writeFileSync } from 'node:fs';
import { deflateSync } from 'node:zlib';
import { join, resolve } from 'node:path';

if (!process.argv[2]) throw new Error('usage: node fightview.mjs <out-dir> [only-view]');
const BH = 75, out = resolve(process.argv[2]), only = process.argv[3];
const TAN = 0.2679491924;                 // the game's lens: 30 degrees
const DEEP = [0.18, 0.32, 0.44];                // how much the cut face darkens, in three steps down
const DROP = 0.08;                        // how fast the near ground is held under the sight line
const rad = Math.PI / 180;

// ---------- the ground's beds ----------
const rock = { ...ROCK, layers: [...ROCK.layers.slice(0, 8), { to: 214, label: 'sandstone', tones: ['#94836d'] }, { to: 268, label: 'granite', tones: ['#a39a8b'] },
  { to: 286, label: 'shale', tones: ['#655d55'] }, { to: 345, label: 'limestone', tones: ['#a79d88'] }, { to: 400, tones: ['#a39a8b'] }, { to: 420, tones: ['#655d55'] }, { to: 488, tones: ['#857663'] }, { to: 512, tones: ['#a79d88'] }, { to: 580, tones: ['#94836d'] }, { to: 600, tones: ['#655d55'] }, { to: 9999, label: 'granite', tones: ['#a39a8b'] }] };
const soil = { ...SOIL, crest: '#47702f', rubble: ['#8a6d4a', '#5e4a31'], piece: { ...SOIL.piece, top: G.mix(SOIL.piece.top, G.RULES.shadeTo, 0.18), top2: SOIL.piece.top2 && G.mix(SOIL.piece.top2, G.RULES.shadeTo, 0.18) }, layers: [{ to: 24, tones: ['#4e7c36'] }, { to: 58, tones: ['#55402a'] }, { to: 112, tones: ['#74593b'] }, { to: 126, tones: ['#9a8663'] }, { to: 150, tones: ['#6b5338'] }, { to: 9999, every: 60, tones: ['#7e7a6e', '#5a574e'] }] };
const bed = (K, d) => G.layerTone(K, Math.max(1, d));

// ---------- holes: many cornered, a ledge on each hard bed, some ledges running out ----------
function hole({ x, r, depth, sides, rough, seed, ledges, slumps = [], rim, floorU = 0.45, scarp = 0, soft = false, prof = null, jags = [0.45, 1.1] }) {
  const corner = Array.from({ length: sides }, (_, i) => ({ a: i / sides * Math.PI * 2, rr: r * (1 + (i % 2 ? 0.45 : -0.45) * rough * (0.4 + G.hash(i, seed, 10)) + (G.hash(i, seed, 9) - 0.5) * rough * 0.5) }));
  const pts = corner.map((c) => [Math.cos(c.a) * c.rr, Math.sin(c.a) * c.rr]);
  // the shares of the radius where each riser stands, corner by corner: treads vary in width and some run out
  const steps = ledges ? ledges.length : 0;
  const risers = corner.map((_, i) => {
    const v = [1];
    for (let k = 1; k <= steps; k++) {
      const even = (1 - floorU) / steps, gone = G.hash(i, k, seed + 3) < 0.2;
      v.push(v[k - 1] - (gone ? 0.004 : even * (0.55 + G.hash(i, k, seed + 4) * 1.0)));
    }
    const scale = (1 - floorU) / Math.max(0.01, 1 - v[steps]);
    return v.map((u) => 1 - (1 - u) * scale);
  });
  return {
    x, r, depth, seed, rim, scarp, floorU,
    at(px, pz) {
      const dx = px - x, ang = (Math.atan2(pz, dx) + Math.PI * 2) % (Math.PI * 2), i = Math.floor(ang / (Math.PI * 2) * sides) % sides, j = (i + 1) % sides;
      const A = pts[i], B = pts[j], ex = B[0] - A[0], ez = B[1] - A[1], cs = Math.cos(ang), sn = Math.sin(ang);
      const R = (A[0] * ez - A[1] * ex) / (cs * ez - sn * ex), rho = Math.hypot(dx, pz) / R, t = (ang / (Math.PI * 2) * sides) % 1;
      let n = [-ez, ex]; if (n[0] * cs + n[1] * sn > 0) n = [-n[0], -n[1]];          // the wall's facet looks into the hole
      const v = (k) => risers[i][k] * (1 - t) + risers[j][k] * t;
      return { rho, R, ang, facet: i, n, v };
    },
    depthAt(q) {
      if (q.rho > 1) return 0;
      if (prof) return prof(q);
      if (scarp) {
        if (q.rho > 0.9 - 0.05 * G.hash(q.facet, seed, 71)) return scarp * (0.75 + 0.5 * G.hash(q.facet, seed, 72));
        return Math.min(depth, scarp + (depth - scarp) * Math.max(0, (0.9 - q.rho) / (0.9 - floorU)) + (G.hash(q.facet, seed, 73) - 0.5) * 34);
      }
      if (!ledges) return depth * Math.min(1, Math.pow((1 - q.rho) / (1 - floorU), 0.8));
      for (let k = 1; k <= steps; k++) if (q.rho > q.v(k)) return ledges[k - 1];
      return depth;
    },
    rimAt(q) {
      if (!rim || q.rho > (soft ? 1.34 : 1.28)) return 0;
      if (soft) return rim * Math.max(0, Math.min(1, (1.34 - q.rho) / 0.34));
      const u = q.ang * 11, i = Math.floor(u), w = u - i, jag = jags[0] + jags[1] * (G.hash(i, seed, 12) * (1 - w) + G.hash(i + 1, seed, 12) * w);
      return rim * jag * Math.max(0, Math.min(1, (1.28 - q.rho) / 0.28));
    },
    slumpAt(q) {
      let best = -1e9, side = 0;
      for (const s of slumps) {
        let da = q.ang - s.a; da = Math.atan2(Math.sin(da), Math.cos(da));
        const w = s.w * (1 + (1 - Math.min(1, q.rho)) * 1.4), e = 1 - Math.abs(da) / w;
        if (e <= 0 || q.rho > 1) continue;
        const u = Math.max(0, Math.min(1, (q.rho - floorU + 0.2) / (1.02 - floorU + 0.2)));
        const y = -depth + (depth - s.from) * u * Math.min(1, e * 1.7) + (G.hash(Math.round(q.rho * 11), Math.round(q.ang * 9), 31) - 0.5) * 9;
        if (y > best) { best = y; side = da > 0 ? 1 : -1; }
      }
      return { y: best, side };
    },
  };
}
const boxes = (list) => (x, z) => { for (const b of list) { const dx = x - b.x, dz = z - b.z, c = Math.cos(b.rot), s = Math.sin(b.rot), u = dx * c + dz * s, v = -dx * s + dz * c; if (Math.abs(u) < b.w / 2 && Math.abs(v) < b.d / 2 && Math.abs(u) / b.w + Math.abs(v) / b.d < 0.8) return { b, u, v, c, s }; } return null; };

// ---------- the worlds ----------
const rubbleSides = (K) => K.rubble || ['#a0937b', '#776d5e'];
const rubbleTones = (K) => [K.piece.top, K.piece.side, K.piece.top2 || K.piece.top, K.piece.side2 || K.piece.side];
function craterWorld({ K, holes, floorBlocks, slabs = [] }) {
  const inBox = boxes(floorBlocks || []);
  const slabAt = (x, z) => { for (const b of slabs) { const u = (x - b.cx) * b.c + z * b.s, v = -(x - b.cx) * b.s + z * b.c; if (u >= b.r0 && u <= b.r1 && Math.abs(v) <= b.hw * (1 - 0.25 * (u - b.r0) / (b.r1 - b.r0))) return { b, y: b.y0 + (b.y1 - b.y0) * (u - b.r0) / (b.r1 - b.r0) }; } return null; };
  const base = (x, z) => {
    let y = null, top = null, rimH = 0, rimOf = null, q = null;
    for (const h of holes) {
      const s = h.at(x, z), d = h.depthAt(s);
      if (s.rho <= 1) { const yy = -d; if (y === null || yy < y) { y = yy; top = h; q = s; } }
      else { const rr = h.rimAt(s); if (rr > rimH) { rimH = rr; rimOf = s; } }
    }
    if (y === null) return { y: rimH, kind: rimH > 4 ? 'rim' : 'ground', n: rimOf && rimOf.n };
    const sl = top.slumpAt(q);
    if (sl.y > y) return { y: sl.y, kind: 'rubble', q, side: sl.side };
    return { y, kind: top.scarp && q.rho < 0.85 && -y < top.depth - 2 ? 'talus' : 'wall', q, hole: top };
  };
  return {
    K,
    h(x, z) {
      let g = base(x, z);
      const sl = slabs.length && slabAt(x, z);
      if (sl && sl.y > g.y) g = { y: sl.y, kind: 'slab', slab: sl.b };
      const hit = inBox(x, z);
      if (!hit) return g;
      const sit = base(hit.b.x, hit.b.z).y, tip = (G.hash(hit.b.seed, 61) - 0.5) * 1.3, top = sit + hit.b.h * (0.75 + tip * hit.u / hit.b.w);
      return top > g.y && g.y > sit - 14 ? { y: top, kind: 'box', box: hit, sit } : g;
    },
    colour(p) {
      const { x, z, y, g, face, prev } = p;
      if (g.kind === 'slab') {
        const b = g.slab, enter = !prev || prev.slab !== b;
        if (face && enter) return y > g.y - b.thick ? b.side : G.floorL(G.mix(bed(K, -y), G.RULES.shadeTo, 0.3), G.RULES.minDugL);
        return K.flat ? K.flat(x, z, b.top) : b.top;
      }
      if (g.kind === 'box' && !(face && y < g.sit - 3)) {
        const T = g.box.b.T || K.piece, b = g.box.b;
        if (face) { const n = Math.abs(g.box.u) / b.w > Math.abs(g.box.v) / b.d ? [Math.sign(g.box.u) * g.box.c, 0, Math.sign(g.box.u) * g.box.s] : [0, 0, -1]; return G.faceTone(b.seed % 3 ? T.side : T.side2 || T.side, n); }
        return b.seed % 3 ? T.top : T.top2 || T.top;
      }
      if (g.kind === 'rubble') { const t = rubbleSides(K)[g.side < 0 ? 0 : 1], c = G.hash(Math.floor((x + y * 0.8) / 60), Math.floor((y - x * 0.3) / 44), 7); return c < 0.16 ? G.mix(t, G.RULES.litTo, 0.12) : c > 0.84 ? G.mix(t, G.RULES.shadeTo, 0.14) : t; }
      if (g.kind === 'ground' && !face) return K.flat ? K.flat(x, z) : ground(K, x, z);
      if (K.wall && g.kind === 'wall' && y < 0) return K.wall(x, y, g.q, face, g.hole);
      if (g.kind === 'rim') { const t = K.rim.tone || bed(K, 1); return face && y < 0 ? G.floorL(G.faceTone(G.mix(bed(K, -y), G.RULES.shadeTo, 0.1), [g.n ? g.n[0] : 0, 0, g.n ? g.n[1] : -1]), G.RULES.minDugL) : face ? G.mix(t, G.RULES.shadeTo, 0.12) : G.mix(t, G.RULES.litTo, 0.1); }
      if (g.kind === 'talus') { const k = g.q.facet, t = ['#7d6142', '#6b5338', '#8a6d4a'][Math.floor(G.hash(k, 81) * 3)], c = G.hash(Math.floor((x + z * 0.5) / 70), Math.floor((y * 3 + x * 0.2) / 40), 82); return c < 0.12 ? G.mix(t, G.RULES.litTo, 0.13) : c > 0.88 ? G.mix(t, G.RULES.shadeTo, 0.2) : face ? G.mix(t, G.RULES.shadeTo, 0.06) : t; }
      const q = g.q, hl = g.hole;
      if (!q) return G.floorL(G.faceTone(bed(K, -y), [0, 0, -1]), G.RULES.minDugL);
      if (face && q) {
        const run = q.ang * q.R, cell = Math.floor(run / 150), at = (cell + 0.2 + 0.6 * G.hash(cell, 52)) * 150 + (-y % 70) * (G.hash(cell, 53) - 0.5) * 0.3, from = G.hash(cell, 54) * 220;
        if (G.hash(cell, 55) < 0.6 && Math.abs(run - at) < 3.2 * (1 - (-y - from) / 190) && -y > from && -y < from + 190) return G.floorL(G.mix(bed(K, -y), G.RULES.shadeTo, 0.45), G.RULES.minThroatL);
      }
      if (face) {
        const n = q ? [q.n[0], Math.hypot(...q.n) * (p.slope || 0), q.n[1]] : [0, 0, -1];
        const turn = n[0] / Math.hypot(n[0], n[2] || 1e-9);
        return G.floorL(turn < -0.2 ? G.mix(bed(K, -y), G.RULES.litTo, 0.1) : turn > 0.2 ? G.mix(bed(K, -y), G.RULES.shadeTo, 0.3) : G.mix(bed(K, -y), G.RULES.shadeTo, 0.1), G.RULES.minDugL);
      }
      if (hl && -y >= hl.depth - 2) { const t = K.floorTone || G.floorL(G.mix(bed(K, hl.depth - 1), G.RULES.shadeTo, G.RULES.floorMix), G.RULES.minDugL), c = G.hash(Math.floor((x + z * 0.6) / 90), Math.floor(z / 64), 5); return c < 0.2 ? G.mix(t, G.RULES.litTo, 0.07) : c > 0.82 ? G.mix(t, G.RULES.shadeTo, 0.12) : t; }
      return G.floorL(G.mix(bed(K, -y), G.RULES.litTo, G.RULES.ledgeLit), G.RULES.minDugL);
    },
  };
}
function ground(K, x, z) {
  const S = K.surface, cw = S.cellW || 70, cd = S.cellD || cw, row = Math.floor(z / cd), i = Math.floor((x + G.hash(row, 7) * cw) / cw);
  let p = G.hash(i, row, 3);
  for (const [c, share] of S.patches) { if (p < share) return c; p -= share; }
  return S.base;
}

// ---------- the trench a skidding body leaves: he came from the left ----------
function trenchWorld({ K, x0, x1, width, depth }) {
  const len = x1 - x0;
  const half = (t) => width / 2 * (t < 0.1 ? 1.1 + 0.55 * Math.sin(Math.PI * t / 0.1) : 1.1 - 0.4 * (t - 0.1) / 0.9);
  const dep = (t) => t < 0.05 ? depth * 0.8 * t / 0.05 : t < 0.22 ? depth * (0.8 + 0.2 * (t - 0.05) / 0.17) : depth * (1 - 0.45 * (t - 0.22) / 0.78);
  const heapLen = 2.6 * BH, blocks = [];
  const r = G.rng(33);
  for (let i = 0; i < 16; i++) { const u = r(); blocks.push({ x: x1 + 30 + u * u * 5.5 * BH, z: (r() - 0.15) * width * 1.3, w: 56 - 34 * u + r() * 14, d: 40, h: 34 - 20 * u, rot: r() * 3, seed: i }); }
  for (let i = 0; i < 14; i++) { const t = 0.2 + Math.sqrt(r()) * 0.78; blocks.push({ x: x0 + len * t, z: (r() - 0.2) * half(t) * 1.2, w: 14 + 40 * t * t + r() * 8, d: 30, h: 8 + 24 * t * t, rot: r() * 3, seed: 40 + i, inside: true }); }
  const inBox = boxes(blocks);
  const base = (x, z) => {
    const t = (x - x0) / len;
    if (t > 0 && x <= x1 - 70) {
      const w = half(t), seg = Math.floor(x / 95), jag = 1 + ((G.hash(seg, z > 0 ? 1 : 2, 8) * (1 - (x / 95 - seg)) + G.hash(seg + 1, z > 0 ? 1 : 2, 8) * (x / 95 - seg)) - 0.5) * 0.3;
      const rho = Math.abs(z) / (w * jag), d = dep(t);
      if (rho <= 0.62) return { y: -d, kind: 'floor', d, rho };
      if (rho <= 1) return { y: -d * (G.hash(Math.floor(x / 160), 4) < 0.18 ? 0.22 : 0.46), kind: 'step', n: [0, z > 0 ? -1 : 1] };
      if (rho <= 1.34) {   // raised edges: slabs leaning forward, rising along the way he went and dropping sharply
        const saw = (((x + (z > 0 ? 0 : 90)) / 160) % 1 + 1) % 1, k = Math.floor((x + (z > 0 ? 0 : 90)) / 160);
        const lift = G.hash(k, 10) < 0.25 ? 0 : depth * (0.06 + 0.17 * saw * (0.5 + G.hash(k, 9))) * Math.min(1, t * 5) * Math.min(1, (1.34 - rho) / 0.34 * 1.6);
        return { y: Math.min(depth * 0.55, lift), kind: 'lip', saw, k, n: [0, z > 0 ? -1 : 1] };
      }
    }
    if (x > x1 - 70 && x < x1 + heapLen) {
      const u = Math.max(0, (x - x1) / heapLen), ramp = Math.min(1, (x - x1 + 70) / 150), w = half(1) * 1.6, e = 1 - (z / w) ** 2;
      if (e > 0) return { y: -depth * 0.55 * (1 - ramp) + depth * 0.42 * ramp * Math.pow(1 - u, 0.8) * Math.sqrt(e) + (G.hash(Math.floor(x / 36), Math.floor(z / 36), 12) - 0.5) * 22, kind: 'heap', n: [1, 0] };
    }
    return { y: 0, kind: 'ground' };
  };
  return {
    K,
    h(x, z) {
      const g = base(x, z), hit = inBox(x, z);
      if (!hit) return g;
      const sit = base(hit.b.x, hit.b.z).y, top = sit + hit.b.h * (0.75 + (G.hash(hit.b.seed, 61) - 0.5) * 1.3 * hit.u / hit.b.w);
      return top > g.y && g.y > sit - 14 ? { y: top, kind: 'box', box: hit, sit } : g;
    },
    colour(p) {
      const { x, z, y, g, face } = p, T = K.piece;
      if (g.kind === 'box' && face && y < g.sit - 3) return G.floorL(G.faceTone(G.mix(bed(K, -y), G.RULES.shadeTo, 0.08), [0, 0, -1]), G.RULES.minDugL);
      if (g.kind === 'box') { const b = g.box.b; return face ? G.faceTone(b.seed % 3 ? T.side : T.side2 || T.side, [0, 0, -1]) : b.seed % 3 ? T.top : T.top2 || T.top; }
      if (g.kind === 'ground') return K.flat ? K.flat(x, z) : ground(K, x, z);
      if (g.kind === 'lip') { const t = g.saw > 0.5 ? T.top : T.top2 || T.top; return face ? (y < 0 ? G.floorL(G.faceTone(bed(K, -y), [0, 0, -1]), G.RULES.minDugL) : G.faceTone(g.k % 2 ? T.side : T.side2 || T.side, [0, 0, -1])) : t; }
      if (g.kind === 'heap') { const t = rubbleTones(K), k = Math.floor(G.hash(Math.floor((x + z * 0.4) / 44), Math.floor((y + x * 0.3) / 30), 7) * 4); return face ? G.mix(t[k], G.RULES.shadeTo, 0.16) : t[k]; }
      if (face) return G.floorL(G.faceTone(G.mix(bed(K, -y), G.RULES.shadeTo, 0.08), [0, 0, -1]), G.RULES.minDugL);
      if (g.kind === 'floor') { const t = G.floorL(G.mix(bed(K, g.d - 1), G.RULES.shadeTo, G.RULES.floorMix), G.RULES.minDugL); const lane = G.hash(Math.floor(z / 26), 15), run = Math.floor((x + lane * 700) / 260); return G.hash(run, Math.floor(z / 26), 16) < 0.22 ? K.scuffTone && G.mix(t, K.scuffTone, 0.3) : t; }
      return G.floorL(G.mix(bed(K, -y), G.RULES.litTo, G.RULES.ledgeLit), G.RULES.minDugL);
    },
  };
}

// ---------- draw: one column at a time, near to far ----------
function render(world, { W, H, tall, cx: ex, feet, face }) {
  const S = 2, w = W * S, h = H * S, f = h / 2 / TAN, D = tall / 2 / TAN;
  const ey = feet + tall * (0.5 - 3.5 / 12), cy = h / 2, cxp = w / 2;
  const img = new Uint8Array(w * h * 3), rgb = new Map();
  const col = (c) => { let v = rgb.get(c); if (!v) rgb.set(c, v = G.hex(c)); return v; };
  const put = (X, Y, c) => { const v = col(c), o = (Y * w + X) * 3; img[o] = v[0]; img[o + 1] = v[1]; img[o + 2] = v[2]; };
  const K = world.K, skyT = col(K.sky.top), skyH = col(K.sky.horizon);
  for (let X = 0; X < w; X++) {
    const sx = (X + 0.5 - cxp) / f;
    // sky, and two far ranges to stand the skyline against
    const lx = ex + sx * D, far = (k, a, b) => cy - h * (a + b * (G.hash(Math.floor((sx * 40 + k * 17) / 3), k) * (1 - ((sx * 40 + k * 17) / 3 % 1 + 1) % 1) + G.hash(Math.floor((sx * 40 + k * 17) / 3) + 1, k) * (((sx * 40 + k * 17) / 3 % 1 + 1) % 1)));
    const r1 = K.sky.peaks ? cy - h * K.sky.peaks(sx, 1) : far(1, 0.11, 0.1), r2 = K.sky.peaks ? cy - h * K.sky.peaks(sx, 2) : far(2, 0.05, 0.07);
    for (let Y = 0; Y < h; Y++) { const c = Y > r2 ? col(K.sky.far2 || '#7d8b9c') : Y > r1 ? col(K.sky.far1 || '#98a9bb') : Y > h * 0.22 ? skyH : skyT, o = (Y * w + X) * 3; img[o] = c[0]; img[o + 1] = c[1]; img[o + 2] = c[2]; }
    // behind the fighters' line: march away, filling upward what each step shows above the last
    const g0 = world.h(lx, 0), lineY = Math.round(cy - f * (g0.y - ey) / D);
    let top = Math.min(h, Math.max(0, lineY)), prev = g0.y, crest = false, prevG = g0;
    for (let z = 2; z < 30 * BH; z += 2 + z * 0.0016) {
      const x = ex + sx * (z + D), g = world.h(x, z), Y = Math.round(cy - f * (g.y - ey) / (z + D));
      if (Y < top) {
        const rise = g.y - prev, isFace = rise > 3.4;
        const sm = isFace ? null : world.colour({ x, z, y: g.y, g, face: false, prev: prevG });
        for (let p = Math.max(0, Y); p < top; p++) put(X, p, isFace ? world.colour({ x, z, y: ey - (p + 0.5 - cy) * (z + D) / f, g, face: true, slope: 2 / Math.max(rise, 0.5), prev: prevG }) : sm);
        // a thin lit edge where a tread's front corner catches the light
        if (isFace && rise > 16 && Y >= 0 && Y + 3 < top && (g.kind === 'wall' || (K === street && (g.kind === 'step' || g.kind === 'floor')))) { const c = G.floorL(G.mix(bed(K, Math.max(1, -g.y)), G.RULES.litTo, 0.34), G.RULES.minDugL); for (let p = Y; p < Y + 3; p++) put(X, p, c); }
        top = Math.max(0, Y);
        crest = g.kind === 'rim';
      }
      prev = g.y; prevG = g;
    }
    if (crest && K.crest) for (let p = top; p < Math.min(h, top + 7 * S); p++) put(X, p, p < top + 2 * S ? G.mix(K.crest, G.RULES.litTo, 0.25) : K.crest);
    let dip = g0.y;
    if (world.smooth && g0.y < -6) { let sum = 0; for (let k = -24; k <= 24; k++) sum += Math.min(0, world.h(lx + k * 7, 0).y); dip = sum / 49; }
    // in front of the line: nothing stands above the sight line to the line's own ground; each point keeps its own colour
    const old = Math.round(cy - f * (0 - ey) / D);
    // solid: a raised line is a mound down to the old level. smooth: the near ground is laid out from the old level, so the steps behind don't cut it into blocks
    const level = world.solid || world.smooth ? old : lineY;
    // smooth: the cut's lower edge is one broken line taken from the smoothed depth, not a copy of the steps above it
    const chip = (k, v) => { const q = lx / k, i = Math.floor(q), w = q - i; return G.hash(i, v, 131) * (1 - w) + G.hash(i + 1, v, 131) * w - 0.5; };
    const foot = world.smooth ? old + f * (-dip * 1.75) * (1 + 0.2 * chip(95, 1) + 0.09 * chip(31, 2)) / D : lineY + f * (-dip * 0.75) / D;
    for (let Y = Math.max(0, lineY); Y < h; Y++) {
      if ((face === 'cut' || (face === 'band' && Y < foot)) && (g0.y < -6 || g0.kind === 'heap' || g0.kind === 'box' || g0.kind === 'floe')) {   // the fix: the near side painted as the cut face, beds level by height
        const y = ey - (Y + 0.5 - cy) * D / f;
        let c = y > 0 ? K.rim.tone || bed(K, 1) : bed(K, -y);
        if (g0.kind === 'rubble' || g0.kind === 'box') c = y > g0.y - 22 ? world.colour({ x: lx, z: 0, y, g: g0, face: true }) : c;
        if (world.cut) c = world.cut(y, g0, lx);
        put(X, Y, G.floorL(Y - lineY < 6 ? G.mix(c, G.RULES.litTo, 0.5) : G.mix(c, G.RULES.shadeTo, y > world.floor - 40 ? (K.deep || DEEP)[0] : y > world.floor - 170 ? (K.deep || DEEP)[1] : (K.deep || DEEP)[2]), G.RULES.minDugL));
        continue;
      }
      if ((world.solid || world.smooth) && g0.y > 0 && Y < level) { put(X, Y, world.cut(ey - (Y + 0.5 - cy) * D / f, g0, lx)); continue; }
      const k = (Y + 0.5 - level) / (f * DROP), z = D * k / (1 + k), t = z / D, x = ex + (lx - ex) * (1 - t), g = world.h(x, -z);
      put(X, Y, world.colour({ x, z: -z, y: g.y, g, face: false }));
    }
  }
  const small = Buffer.alloc((W * 3 + 1) * H);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) for (let c = 0; c < 3; c++) {
    let v = 0; for (let j = 0; j < S; j++) for (let i = 0; i < S; i++) v += img[((y * S + j) * w + x * S + i) * 3 + c];
    small[y * (W * 3 + 1) + 1 + x * 3 + c] = Math.round(v / (S * S));
  }
  const scale = f / D / S;   // pixels to a game unit at the fighters' line
  return { png: png(W, H, small), at: (x, y) => [W / 2 + (x - ex) * scale, H / 2 - (y - ey) * scale], scale };
}
const CRC = Array.from({ length: 256 }, (_, n) => { for (let k = 0; k < 8; k++) n = n & 1 ? 0xedb88320 ^ (n >>> 1) : n >>> 1; return n >>> 0; });
function png(W, H, raw) {
  const chunk = (type, data) => { const len = Buffer.alloc(4), body = Buffer.concat([Buffer.from(type), data]), sum = Buffer.alloc(4); len.writeUInt32BE(data.length); let c = 0xffffffff; for (const b of body) c = CRC[(c ^ b) & 255] ^ (c >>> 8); sum.writeUInt32BE((c ^ 0xffffffff) >>> 0); return Buffer.concat([len, body, sum]); };
  const head = Buffer.alloc(13); head.writeUInt32BE(W, 0); head.writeUInt32BE(H, 4); head[8] = 8; head[9] = 2;
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', head), chunk('IDAT', deflateSync(raw, { level: 9 })), chunk('IEND', Buffer.alloc(0))]);
}

// ---------- the two craters of section 1.5, soil's at its own size, and the trench ----------
const floorBlocks = (cx, r, floor, n, seed) => { const q = G.rng(seed); return Array.from({ length: n }, (_, i) => { const a = 0.15 + q() * 2.84, d = 0.34 + q() * 0.34; return { x: cx + Math.cos(a) * r * d, z: 90 + Math.sin(a) * r * d * 0.85, w: 26 + q() * (i < 3 ? 60 : 24), d: 36, h: 18 + q() * (i < 3 ? 34 : 12), rot: q() * 3, seed: i }; }); };
const ledgeBlocks = (h, n, seed) => { const q = G.rng(seed), list = []; for (let i = 0; i < n * 3 && list.length < n; i++) { const a = 0.25 + q() * 2.64, s = h.at(h.x + Math.cos(a) * h.r, Math.sin(a) * h.r), k = 1 + Math.floor(q() * 5), u0 = s.v(Math.min(k, 5)), u1 = s.v(Math.min(k, 5) - 1); if ((u1 - u0) * s.R < 34) continue; const rr = (u0 + (u1 - u0) * 0.6) * s.R; list.push({ x: h.x + Math.cos(a) * rr, z: Math.sin(a) * rr, w: 30 + q() * 46, d: 30, h: 20 + q() * 30, rot: q() * 3, seed: i }); } return list; };
const older = hole({ x: -13 * BH, r: 5.3 * BH, depth: 2.2 * BH, sides: 18, rough: 0.2, seed: 6, ledges: [56, 106], rim: 0.35 * BH, slumps: [{ a: 1.9, w: 0.34, from: 40 }] });
const newer = hole({ x: 0, r: 10.2 * BH, depth: 4.3 * BH, sides: 28, rough: 0.2, seed: 4, ledges: [56, 106, 160, 214, 286], rim: 0.8 * BH, slumps: [{ a: 0.95, w: 0.15, from: 106 }, { a: 2.2, w: 0.12, from: 160 }] });
const rockWorld = craterWorld({ K: rock, holes: [older, newer], floorBlocks: [...floorBlocks(0, 10.2 * BH, -4.3 * BH, 11, 91).filter((b) => Math.abs(b.x) > 2.2 * BH || b.z > 4 * BH), ...floorBlocks(-13 * BH, 5.3 * BH, -2.2 * BH, 5, 92), ...ledgeBlocks(newer, 12, 94)] });
rockWorld.floor = -4.3 * BH;
const soilWorld = craterWorld({ K: soil, holes: [hole({ x: 0, r: 14.6 * BH, depth: 3.2 * BH, sides: 20, rough: 0.14, seed: 5, rim: 1.3 * BH, floorU: 0.55 })], floorBlocks: floorBlocks(0, 14.6 * BH, -3.2 * BH, 9, 93) });
soilWorld.floor = -3.2 * BH;
const soilFix = craterWorld({ K: soil, holes: [hole({ x: 0, r: 14.6 * BH, depth: 3.2 * BH, sides: 44, rough: 0.16, seed: 5, rim: 0.9 * BH, floorU: 0.55, scarp: 1.5 * BH, slumps: [{ a: 1.25, w: 0.12, from: 130 }, { a: 2.0, w: 0.1, from: 150 }] })], floorBlocks: [...floorBlocks(0, 14.6 * BH, -3.2 * BH, 9, 93), ...floorBlocks(0, 17 * BH, 0, 14, 95)] });
soilFix.floor = -3.2 * BH;
const trench = trenchWorld({ K: rock, x0: -10 * BH, x1: 8 * BH, width: 4.6 * BH, depth: 2.2 * BH });


// ---------- the street: paving over road base over soil; the fight runs along a wide road with town behind ----------
const PAINT = '#d8cfae';
const street = {
  ...PAVING,
  deep: [0.14, 0.26, 0.38],
  layers: [{ to: 30, tones: ['#8a8e99'] }, { to: 100, tones: ['#4f5362'] }, { to: 120, tones: ['#b29c72'] }, { to: 225, tones: ['#6b5338'] }, { to: 243, tones: ['#5a574e'] }, { to: 320, tones: ['#7e7a6e'] }, { to: 340, tones: ['#5a574e'] }, { to: 460, tones: ['#7e7a6e'] }, { to: 9999, every: 70, tones: ['#6e6a60', '#5a574e'] }],
  rim: { tone: '#646874' },
  flat(x, z, slab) {
    const az = Math.abs(z), m = (v, p) => ((v % p) + p) % p;
    if (az < 520) {
      if ((az < 9 && m(x, 210) < 120) || (Math.abs(az - 180) < 10 && m(x + 60, 210) < 120) || (Math.abs(az - 360) < 10 && m(x + 120, 210) < 120) || Math.abs(az - 495) < 11) return PAINT;
      return slab || (m(x, 260) < 5 ? '#565a66' : '#4b4f5c');
    }
    if (az < 546) return '#9a9eab';
    return slab || (m(x, 90) < 5 || m(z, 90) < 5 ? '#5f636f' : '#6c707c');
  },
};
const WALLS = ['#8d8f98', '#a59a88', '#7f8794', '#94877f'];
function town(world, from, floorY) {   // a row of fronts behind the broken ground, so it reads as a street
  const h0 = world.h, c0 = world.colour;
  const block = (x) => { const i = Math.floor(x / 430), u = x / 430 - i; return u > 0.1 && u < 0.92 ? { i, tall: (4.2 + 4 * G.hash(i, 3)) * BH } : null; };
  return { ...world,
    h(x, z) { if (z > from && z < from + 260) { const b = block(x); if (b) return { y: b.tall, kind: 'house', b }; } return h0(x, z); },
    colour(p) {
      if (p.g.kind !== 'house') return c0(p);
      const t = WALLS[Math.floor(G.hash(p.g.b.i, 4) * WALLS.length)], wx = ((p.x / 62) % 1 + 1) % 1, wy = ((p.y / 74) % 1 + 1) % 1;
      return p.y > 26 && p.y < p.g.b.tall - 30 && wx > 0.26 && wx < 0.74 && wy > 0.3 && wy < 0.78 ? (G.hash(Math.floor(p.x / 62), Math.floor(p.y / 74)) < 0.14 ? '#262c38' : '#3c4658') : p.y > p.g.b.tall - 16 ? G.mix(t, G.RULES.litTo, 0.2) : t;
    } };
}
// plates of the old surface standing round a hole, their inner ends dropped into it; their markings stay on them
function plates({ R, n, seed, lift, drop, top, side, thick }) {
  const r = G.rng(seed), out = [];
  for (let i = 0; i < n; i++) {
    if (r() < 0.14) continue;
    const a = (i + 0.2 + r() * 0.6) / n * Math.PI * 1.06 - 0.09, rr = R * (0.99 + r() * 0.08);
    out.push({ cx: 0, c: Math.cos(a), s: Math.sin(a), r0: rr - 60 - r() * 60, r1: rr + 50 + r() * 70, hw: R * Math.PI / n * (0.32 + r() * 0.14), y0: -drop * (0.5 + r() * 0.8), y1: lift * (0.3 + r() * 0.9), top, side, thick });
  }
  return out;
}
function streetCrater(r, depth, seed) {
  const R = r * BH, D = depth * BH;
  const w = craterWorld({ K: street, holes: [hole({ x: 0, r: R, depth: D, sides: 26, rough: 0.16, seed, rim: 0, floorU: 0.55, scarp: Math.min(118, D * 0.7) })],
    slabs: plates({ R, n: Math.round(r * 1.6), seed, lift: 40, drop: 62, top: '#737785', side: '#2f323c', thick: 26 }),
    floorBlocks: [...floorBlocks(0, R, -D, 9, seed + 40).filter((b) => Math.abs(b.x) > 1.8 * BH || b.z > 3 * BH), ...floorBlocks(0, R * 1.25, 0, 10, seed + 41)] });
  const t = town(w, R + 420);
  t.floor = -D;
  return t;
}
const streetTrench = town(trenchWorld({ K: street, x0: -10 * BH, x1: 8 * BH, width: 4.6 * BH, depth: 1.6 * BH }), 1100);
streetTrench.floor = -1.6 * BH;

// ---------- sand: wide, shallow, its walls slid ----------
const sandK = { ...SAND, deep: [0.14, 0.26, 0.38], floorTone: '#c7a65a', layers: [{ to: 24, tones: ['#d8b868'] }, { to: 90, tones: ['#a07a44'] }, { to: 104, tones: ['#8a6a3c'] }, { to: 200, tones: ['#a07a44'] }, { to: 216, tones: ['#b58a4c'] }, { to: 330, tones: ['#94703f'] }, { to: 346, tones: ['#b58a4c'] }, { to: 9999, tones: ['#8a6a3c'] }], rubble: ['#d9bd74', '#b89652'], rim: { tone: '#dcbd6e' },
  flat(x, z) { const row = Math.floor((z + 26 * Math.sin(x / 190)) / 74), u = ((z + 26 * Math.sin(x / 190)) / 74) - row; return G.hash(Math.floor((x + row * 130) / 520), row, 4) < 0.6 ? (u < 0.2 ? '#e3c77c' : u < 0.36 ? '#c3a259' : '#d8b868') : '#d8b868'; },
  // the walls have run: wide flat sheets that lie level, packed sand bare in long patches, a smooth floor
  wall(x, y, q, face) { const d = -y, run = Math.floor((x + d * 3) / 420), band = Math.floor(d / 30); const t = d > 100 ? '#c7a65a' : d > 40 && d < 82 && G.hash(run, 6) < 0.45 ? '#a07a44' : ['#d8b868', '#cdae62', '#d8b868'][Math.floor(G.hash(run, band, 7) * 3)]; return face ? G.mix(t, G.RULES.shadeTo, 0.04) : t; },
};
function sandCrater() {
  const R = 19 * BH, D = 1.6 * BH;
  const w = craterWorld({ K: sandK, holes: [hole({ x: 0, r: R, depth: D, sides: 48, rough: 0.05, seed: 11, rim: 0.9 * BH, soft: true, floorU: 0.3 })] });
  w.floor = -D;
  return w;
}

// ---------- glacier ice: thick, so it takes ledges and plates ----------
const iceK = { ...ICE, deep: [0.14, 0.26, 0.38], floorTone: '#b9d3de', rubble: ['#d6e9ef', '#9fc4d4'], rim: { tone: '#bdd8e1' },
  flat(x, z, slab) { if (slab) return slab; const i = Math.floor((x + z * 0.3) / 210), j = Math.floor(z / 150), v = G.hash(i, j, 9); return v < 0.14 ? '#8fbccc' : v < 0.3 ? '#dfe4e7' : '#ebe8e2'; },
};
function glacier() {
  const R = 14.6 * BH, D = 1.9 * BH;
  const w = craterWorld({ K: iceK, holes: [hole({ x: 0, r: R, depth: D, sides: 20, rough: 0.3, seed: 13, ledges: [62, 96], rim: 0.25 * BH })],
    slabs: plates({ R, n: 22, seed: 13, lift: 54, drop: 30, top: '#d6e9ef', side: '#5f8ca1', thick: 24 }),
    floorBlocks: floorBlocks(0, R, -D, 12, 131).filter((b) => Math.abs(b.x) > 2.2 * BH || b.z > 4 * BH) });
  w.floor = -D;
  return w;
}

// ---------- lake ice: about 0.8 of a body thick, straight over water ----------
function lake() {
  const R = 7.2 * BH, rim = hole({ x: 0, r: R, depth: 24, sides: 11, rough: 0.34, seed: 17, rim: 0 });
  const r = G.rng(177), floes = [{ x: 0, z: 30, w: 250, d: 190, rot: 0.12, lo: -4, hi: 6, seed: 0 }];
  for (let i = 1; i < 15; i++) { const a = 0.1 + r() * 2.94, d = 0.3 + r() * 0.62; floes.push({ x: Math.cos(a) * R * d, z: Math.sin(a) * R * d, w: 70 + r() * 150, d: 60 + r() * 90, rot: r() * 3, lo: -30 - r() * 20, hi: -8 + r() * 56, seed: i }); }
  const inFloe = boxes(floes), K = iceK;
  return {
    K, floor: -24,
    h(x, z) {
      const q = rim.at(x, z);
      if (q.rho > 1) return { y: q.rho < 1.1 ? 20 * G.hash(Math.floor(q.ang * 14), 8) * (1.1 - q.rho) / 0.1 : 0, kind: 'ground' };
      const hit = inFloe(x, z);
      if (hit) { const t = 0.5 + hit.u / hit.b.w; return { y: hit.b.lo + (hit.b.hi - hit.b.lo) * t, kind: 'floe', box: hit }; }
      return { y: -24, kind: 'water' };
    },
    colour({ x, z, y, g, face }) {
      if (g.kind === 'water') { const row = Math.floor(z / 46); return G.hash(Math.floor((x + row * 97) / 190), row, 21) < 0.14 ? '#47849c' : '#1b3f57'; }
      if (g.kind === 'floe') return face ? (y < g.y - 34 ? '#1b3f57' : '#7fa9bb') : g.box.b.seed % 3 ? '#e6ecee' : '#cfe4ec';
      if (face) return y < -24 ? '#1b3f57' : y < -2 ? '#8fbccc' : '#cfe4ec';
      return K.flat(x, z);
    },
    cut(y, g0) {
      const top = g0.kind === 'floe' ? g0.y : null;
      if (top !== null && y > top - 56) return y > top - 16 ? '#d6e9ef' : '#8fbccc';
      return y > -70 ? '#2f6a84' : y > -170 ? '#1b3f57' : '#143047';
    },
  };
}


// ---------- Game Design's narrower sizes (section 1.4, 5795aa2e0): does a fighter in the middle see the edge? ----------
// soil 13.2 x 3.9: a steep edge 1.5 tall in two steps under the turf, then fallen soil at 25 degrees easing into the floor
function soilEdge(radius = 13.2) {
  const R = radius * BH, D = 3.9 * BH, step = 0.75 * BH, shelf = BH, top = 2 * step, L = Math.min(610, R - shelf - 4 * BH), ease = Math.max(1.2, Math.tan(25 * rad) * L / (D - top));
  const prof = (q) => {
    const s = (1 - q.rho) * R, wide = shelf * (0.65 + 0.7 * G.hash(q.facet, 5, 74)), k = 0.85 + 0.25 * G.hash(q.facet, 5, 75);
    if (s < wide) return step * k;
    const t = Math.min(1, (s - wide) / L);
    return Math.min(D, top * (0.92 + 0.16 * G.hash(q.facet, 5, 76)) + (D - top) * (1 - Math.pow(1 - t, ease)));
  };
  const h = hole({ x: 0, r: R, depth: D, sides: 46, rough: 0.09, seed: 5, rim: 0.9 * BH, floorU: 4 / radius, scarp: top, prof, jags: [0.75, 0.45] });
  const clods = (() => { const r = G.rng(97); return Array.from({ length: 16 }, (_, i) => { const a = 0.2 + r() * 2.74, d = i < 6 ? 0.955 : 0.42 + r() * 0.42; return { x: Math.cos(a) * R * d, z: Math.max(3 * BH, Math.sin(a) * R * d), w: 30 + r() * (i < 6 ? 60 : 40), d: 40, h: 16 + r() * 24, rot: r() * 3, seed: i }; }); })();
  const w = craterWorld({ K: soil, holes: [h], floorBlocks: clods.filter((b) => Math.abs(b.x) > 2 * BH || b.z > 4 * BH) });
  w.floor = -D; w.hole = h;
  return w;
}
// sand 9.5 x 2.9: a soft cone, its walls slid to 30 degrees; slid sand lies flat, ripples shaken out, to 17
function sandCone() {
  const R = 9.5 * BH, D = 2.9 * BH, slope = Math.tan(30 * rad);
  const prof = (q) => { const s = (1 - q.rho) * q.R, soft = 60; return Math.min(D, s < soft ? slope * s * s / (2 * soft) : slope * (s - soft / 2)); };
  const K = { ...sandK,
    flat(x, z) { const d = Math.hypot(x, z) / BH, a = Math.atan2(z, x), edge = 17 * (0.9 + 0.2 * G.hash(Math.floor((a + 4) * 3.4), 41)); if (d < edge) return G.hash(Math.floor((a + 4) * 5), Math.floor(d / 3.5), 42) < 0.3 ? '#e6cd8b' : '#dfc27a'; return sandK.flat(x, z); },
    // no edge, so the shape is told by the light: the side turned to it, the far side, the side turned away
    wall(x, y, q) { const turn = q.n[0] / Math.hypot(q.n[0], q.n[1]), t = turn < -0.3 ? '#e6cb84' : turn > 0.3 ? '#a98a4c' : '#cbab5e'; return -y >= D - 3 ? '#c2a055' : G.hash(q.facet, Math.floor(q.rho * 7), 43) < 0.18 ? G.mix(t, '#a07a44', 0.25) : t; },
  };
  const h = hole({ x: 0, r: R, depth: D, sides: 40, rough: 0.04, seed: 11, rim: 0.4 * BH, soft: true, floorU: 0.45, prof });
  const w = craterWorld({ K, holes: [h] });
  w.floor = -D; w.hole = h;
  return w;
}
// glacier ice 9.5 x 2.6: a broken upright edge in steps of no more than 0.8, plates tipped along it
function iceEdge() {
  const R = 9.5 * BH, D = 2.6 * BH;
  const h = hole({ x: 0, r: R, depth: D, sides: 20, rough: 0.14, seed: 13, ledges: [58, 116, 158], rim: 0.25 * BH, floorU: 0.55 });
  const w = craterWorld({ K: iceK, holes: [h], slabs: plates({ R, n: 16, seed: 29, lift: 54, drop: 30, top: '#d6e9ef', side: '#5f8ca1', thick: 24 }),
    floorBlocks: floorBlocks(0, R, -D, 10, 133).filter((b) => Math.abs(b.x) > 2.2 * BH || b.z > 4 * BH) });
  w.floor = -D; w.hole = h;
  return w;
}

// ---------- the eight kinds of rock (docs/research/planet-history.md): the same tier 3 full hit in each ----------
function kindWorld(kind, C, o = {}) {   // C: what lies over the rock (soil, plants, snow); none for the bare sheet
  const R = o.R ?? 7.3 * BH, D = o.D ?? 3 * BH, S = SHAPE[kind.short];
  const tone = (x, y) => { if (C) { const b = C.band(x, -y); if (b) return b; } return pattern(kind, x, y); };
  const bare = (x, z) => { const h = G.hash(Math.floor((x + G.hash(Math.floor(z / 90), 12) * 130) / 130), Math.floor(z / 90), 13); return h < 0.22 ? G.mix(kind.base, kind.light, 0.45) : h > 0.8 ? G.mix(kind.base, kind.dark, 0.35) : G.mix(kind.base, kind.light, 0.15); };
  const top = C ? C.top : bare;
  const K = {
    sky: rock.sky, deep: [0.04, 0.1, 0.17], layers: [{ to: 9999, tones: [kind.base] }], rubble: [kind.base, kind.dark],
    rim: { tone: C ? C.rim : G.mix(kind.base, kind.light, 0.2) },
    piece: { top: G.mix(kind.base, kind.light, 0.6), side: kind.base, top2: G.mix(kind.base, kind.light, 0.25), side2: kind.dark },
    floorTone: G.mix(kind.base, kind.dark, 0.25),
    flat: kind.short === 'old' && !C ? (x, z) => { const h = G.hash(Math.floor(x / 11), Math.floor(z / 11), 14); return h < 0.03 ? G.mix(kind.base, kind.dark, 0.5) : h > 0.97 ? kind.light : top(x, z); } : top,
    wall(x, y, q, face) {
      const t = tone(x, y), turn = q.n[0] / Math.hypot(q.n[0], q.n[1]);
      if (S.ragged && face) {   // shade that turns smoothly round the wall, and slanting clefts: no square facets
        const side = -Math.cos(q.ang), cleft = q.ang * 6 + y / 260 + 0.7 * G.hash(Math.floor(y / 52), Math.floor(q.ang * 6), 94), c = cleft - Math.floor(cleft), open = G.hash(Math.floor(y / 70), Math.floor(cleft), 95) < 0.55;
        return G.floorL(open && c < 0.055 ? G.mix(t, G.RULES.shadeTo, 0.26) : side < 0 ? G.mix(t, G.RULES.litTo, -side * 0.08) : G.mix(t, G.RULES.shadeTo, 0.06 + side * 0.12), G.RULES.minDugL);
      }
      return G.floorL(!face ? G.mix(t, G.RULES.litTo, 0.16) : turn < -0.2 ? G.mix(t, G.RULES.litTo, 0.08) : turn > 0.2 ? G.mix(t, G.RULES.shadeTo, 0.26) : G.mix(t, G.RULES.shadeTo, 0.08), G.RULES.minDugL);
    },
  };
  // ragged: each step's edge wanders in and out and up and down, with fans of fallen rubble across it
  const wander = (a, k, at) => { const q = a * at, i = Math.floor(q), w = q - i; return G.hash(i, k, 91) * (1 - w) + G.hash(i + 1, k, 91) * w - 0.5; };
  const prof = S.ragged && ((q) => {
    let d = 0;
    for (let k = 0; k < S.ledges.length; k++) {
      const at = 0.86 - 0.24 * k + wander(q.ang, k, 5) * 0.17 + wander(q.ang, k + 9, 14) * 0.05;
      const in_ = Math.max(0, Math.min(1, (at + 0.05 - q.rho) / 0.05));   // a broken slope at each edge, not a riser
      if (in_ > 0) d += (S.ledges[k] + wander(q.ang, k + 19, 8) * 26 + Math.max(0, at - q.rho) * 55 - d) * in_;
    }
    return q.rho < 0.45 ? D : Math.min(D, d);
  });
  const slumps = S.ragged ? [{ a: 0.95, w: 0.16, from: 80 }, { a: 2.2, w: 0.14, from: 50 }] : [];
  const h = hole({ x: 0, r: R, depth: D, sides: S.sides, rough: S.rough, seed: 5, rim: o.rim ?? 0.55 * BH, floorU: 0.45, ledges: S.ledges, jags: [0.6, 0.7], prof: prof || null, slumps: o.slumps?.length ? [...slumps, ...o.slumps] : slumps });
  const slabs = kind.short === 'folded' ? plates({ R, n: 14, seed: 31, lift: 120, drop: 46, top: G.mix(kind.base, kind.light, 0.55), side: kind.dark, thick: 30 }) : [];
  const shape = kind.short === 'old' ? 'dome' : kind.short === 'lava' ? 'spike' : null;
  const w = craterWorld({ K, holes: o.intact ? [] : [h], floorBlocks: o.intact ? [] : o.blocks ?? (shape ? [] : pieces(kind.short, R)), slabs: o.intact || o.blocks ? [] : slabs });
  w.hole = h;
  w.floor = -D; w.smooth = true; w.cut = (y, g0, lx) => tone(lx, y);
  if (!shape || o.lumps === false) return C ? covered(w, C, R) : w;
  const list = pieces(kind.short, R).map((b) => ({ ...b, sit: w.h(b.x, b.z).y }));
  const lumpy = { ...w,
    h(x, z) {
      let g = w.h(x, z);
      for (const b of list) {
        const u = (x - b.x) / (b.w / 2), d = Math.hypot(u, (z - b.z) / (b.d / 2));
        if (d >= 1) continue;
        const y = b.sit + b.h * (shape === 'dome' ? Math.sqrt(1 - d * d) : 1 - d);
        if (y > g.y) g = { y, kind: 'lump', u, b };
      }
      return g;
    },
    colour(p) {
      if (p.g.kind !== 'lump') return w.colour(p);
      if (C && C.cap && p.y > p.g.b.sit + p.g.b.h * 0.6) return p.g.u > 0.35 ? '#b9c6da' : '#eef2f7';
      const t = shape === 'dome' ? G.mix(kind.base, kind.light, 0.2) : kind.base;
      return G.floorL(p.g.u < -0.3 ? G.mix(t, G.RULES.litTo, 0.22) : p.g.u > 0.35 ? G.mix(t, G.RULES.shadeTo, 0.3) : p.face ? G.mix(t, G.RULES.shadeTo, 0.08) : G.mix(t, G.RULES.litTo, 0.12), G.RULES.minDugL);
    },
  };
  return C ? covered(lumpy, C, R) : lumpy;
}

const W = 1776, H = 999;
const CUT = 'Under the hole, below the fighters’ line, each bed is drawn level at its true height, with a lit edge along the line.';
const base4 = [
  { id: 'near', title: 'Rock: the newer crater at the fight’s usual size', world: rockWorld, tall: 12 * BH, cx: 0, feet: -4.3 * BH, who: 0, note: '10.2 body heights in radius, 4.3 deep: wider than the picture.' },
  { id: 'both', title: 'Rock: both craters, zoomed out', world: rockWorld, tall: 18 * BH, cx: -4.4 * BH, feet: -4.3 * BH, who: 0, note: 'The older one, 5.3 by 2.2, on the left. The same rust seam sits at the same height in both.' },
  { id: 'soil', title: 'Soil: its own full crater at the fight’s usual size', world: soilWorld, tall: 12 * BH, cx: 0, feet: -3.2 * BH, who: 0, note: '14.6 in radius, 3.2 deep, a round bowl with sloped walls.' },
  { id: 'trench', title: 'Rock: the trench a skidding body leaves (he came from the left)', world: trench, tall: 14 * BH, cx: 0.5 * BH, feet: -1.5 * BH, who: 1.5 * BH, note: '4.6 wide, 2.2 deep: scoop, raised edges, the heap where he stopped.' },
];
const street2 = streetCrater(6.4, 2.3, 21), street4 = streetCrater(12.4, 4.4, 23), sandW = sandCrater();
const soilE = soilEdge(), soilN = soilEdge(9.5), sandE = sandCone(), iceE = iceEdge();
// how far each lip stands from the fighter along his own line, in body heights (the picture reaches 10.6 each way)
const lips = (w) => [Math.PI, 0].map((a) => (w.hole.at(Math.cos(a) * BH, Math.sin(a) * BH).R / BH).toFixed(1)).join(' left, ') + ' right';
const NEW = {
  edge: { title: 'The new sizes: does a fighter in the middle see the edge?', views: [
    { id: 'edge-soil', title: 'Soil, 13.2 by 3.9', note: 'A torn edge in two steps under the turf, then fallen soil. Lips ' + lips(soilE) + '; the picture reaches 10.6 each way.', world: soilE, tall: 12 * BH, cx: 0, feet: -3.9 * BH, who: 0, face: 'band' },
    { id: 'edge-soil95', title: 'Soil again, brought down to 9.5 by 3.9', note: 'The same edge and fallen soil. Lips ' + lips(soilN) + '.', world: soilN, tall: 12 * BH, cx: 0, feet: -3.9 * BH, who: 0, face: 'band' },
    { id: 'edge-sand', title: 'Sand, 9.5 by 2.9', note: 'Walls slid to 30 degrees, no edge, smooth slid sand lying out to 17. Lips ' + lips(sandE) + '.', world: sandE, tall: 12 * BH, cx: 0, feet: -2.9 * BH, who: 0, face: 'band' },
    { id: 'edge-ice', title: 'Glacier ice, 9.5 by 2.6', note: 'A broken upright edge in short steps, plates tipped along it. Lips ' + lips(iceE) + '.', world: iceE, tall: 12 * BH, cx: 0, feet: -2.6 * BH, who: 0, face: 'band' },
  ] },
  street: { title: 'The street from the fight’s own camera', views: [
    { id: 'st2-today', title: 'A full hit at tier 2, the near ground as today', note: '6.4 body heights in radius, 2.3 deep. Road, kerb and town behind.', world: street2, tall: 12 * BH, cx: 0, feet: -2.3 * BH, who: 0 },
    { id: 'st2-cut', title: 'The same hole with the cut face', note: 'Paving, road base, a gravel line, soil. Both lips are inside the picture.', world: street2, tall: 12 * BH, cx: 0, feet: -2.3 * BH, who: 0, face: 'cut' },
    { id: 'st2-band', title: 'A better cut: only as tall as the hole is deep there', note: 'It tapers to nothing at the lips, so it has no straight ends; the pressed ground stays below it.', world: street2, tall: 12 * BH, cx: 0, feet: -2.3 * BH, who: 0, face: 'band' },
    { id: 'st4-cut', title: 'A full hit at tier 4: wider than the picture', note: '12.4 in radius, 4.4 deep, down to rock.', world: street4, tall: 12 * BH, cx: 0, feet: -4.4 * BH, who: 0, face: 'band' },
    { id: 'sttr-cut', title: 'The strip a skidding body leaves (he came from the left)', note: '4.6 wide, 1.6 deep: paving gone, slabs lying along the sides, a heap where he stopped.', world: streetTrench, tall: 14 * BH, cx: 0.5 * BH, feet: -1.1 * BH, who: 1.5 * BH, face: 'band' },
  ] },
  sandice: { title: 'Sand and ice from the fight’s own camera, with the tapered cut face', views: [
    { id: 'sand', title: 'Sand: a full hit at tier 4, at the fight’s usual size', note: '19 in radius, 1.6 deep, walls slid. The picture is 21 wide: neither lip is in it.', world: sandW, tall: 12 * BH, cx: 0, feet: -1.6 * BH, who: 0, face: 'band' },
    { id: 'sand-wide', title: 'Sand: the same hole, zoomed far out', note: 'The picture 43 body heights wide, the whole 38 of the hole inside it.', world: sandW, tall: 24 * BH, cx: 0, feet: -1.6 * BH, who: 0, face: 'band' },
    { id: 'glacier', title: 'Glacier ice: thick, so ledges and plates', note: '14.6 in radius, 1.9 deep.', world: glacier(), tall: 12 * BH, cx: 0, feet: -1.9 * BH, who: 0, face: 'band' },
    { id: 'lake', title: 'Lake ice: 0.8 thick over water', note: '7.2 in radius. The fighter stands on a floe; under the line, the water.', world: lake(), tall: 12 * BH, cx: 0, feet: 1, who: 0, face: 'cut' },
  ] },
};
const SHEETS = {
  ...NEW,
  today: { title: 'Broken ground from the fight’s own camera, near ground as the game treats it today', views: base4 },
  fix: { title: 'The same four with the fix: the near side painted as a cut face', views: base4.map((v) => ({ ...v, id: v.id + '-fix', face: 'cut', world: v.id === 'soil' ? soilFix : v.world, note: v.id === 'soil' ? 'Also changed: a short steep scarp under a turf lip, then a fan of fallen soil, in place of one smooth slope.' : v.note + ' ' + CUT })) },
};
for (const [name, sheet] of Object.entries(SHEETS)) {
  const panels = [];
  let y = 96;
  for (const v of sheet.views) {
    const r = only && only !== v.id ? null : render(v.world, { W, H, tall: v.tall, cx: v.cx, feet: v.feet, face: v.face });
    if (r) writeFileSync(join(out, `fv-${v.id}.png`), r.png);
    const scale = (H / 2 / TAN) / (v.tall / 2 / TAN), ey = v.feet + v.tall * (0.5 - 3.5 / 12);
    const g = v.world.h(v.who, 0), sx = W / 2 + (v.who - v.cx) * scale, sy = H / 2 - (g.y - ey) * scale;
    panels.push(`<div style="position:absolute;left:14px;top:${y}px;font:700 24px Segoe UI">${G.esc(v.title)}</div><div style="position:absolute;left:14px;top:${y + 34}px;font:17px Segoe UI">${G.esc(v.note)}</div>`
      + `<img src="fv-${v.id}.png" style="position:absolute;left:12px;top:${y + 64}px;width:${W}px;height:${H}px">`
      + `<svg style="position:absolute;left:12px;top:${y + 64}px" width="${W}" height="${H}"><ellipse cx="${sx.toFixed(1)}" cy="${sy.toFixed(1)}" rx="${(24 * scale).toFixed(1)}" ry="${(5 * scale).toFixed(1)}" fill="#0d0f18" fill-opacity="0.35"/>${G.figure(sx, sy, BH * scale, G.FIGHTERS[0])}</svg>`);
    y += H + 92;
  }
  writeFileSync(join(out, `fv-${name}.html`), `<!doctype html><meta charset="utf-8"><body style="margin:0;background:#e2e0da;color:#1d2026;width:1800px;height:${y}px;position:relative">`
    + `<div style="position:absolute;left:14px;top:14px;font:700 32px Segoe UI">${G.esc(sheet.title)}</div><div style="position:absolute;left:14px;top:58px;font:18px Segoe UI">Level with the ground, the eye a little above the feet. Sizes from Game Design. A colour stand-in, not a fighter.</div>${panels.join('')}`);
  console.log(`fightview ${name}: 1800x${y}`);
}
// the eight side by side, two to a row, with the same eight tones as the eye and three kinds of colour blindness get them
if (!only || only.startsWith('rock')) {
  const PW = 884, PH = Math.round(PW * H / W), k = PW / W, panels = [];
  KINDS.forEach((kind, i) => {
    const id = 'rock-' + kind.short, world = kindWorld(kind), feet = -3 * BH, tall = 12 * BH;
    if (!only || only === id || only === 'rocks') writeFileSync(join(out, `fv-${id}.png`), render(world, { W, H, tall, cx: 0, feet, face: 'band' }).png);
    const scale = (H / 2 / TAN) / (tall / 2 / TAN), ey = feet + tall * (0.5 - 3.5 / 12), sx = W / 2, sy = H / 2 - (world.h(0, 0).y - ey) * scale;
    const x = 12 + (i % 2) * (PW + 8), y = 96 + Math.floor(i / 2) * (PH + 70);
    panels.push(`<div style="position:absolute;left:${x}px;top:${y}px;font:700 22px Segoe UI"><span style="display:inline-block;width:20px;height:20px;background:${kind.base};margin-right:8px;vertical-align:-3px"></span>${G.esc(kind.name)}</div><div style="position:absolute;left:${x}px;top:${y + 32}px;font:16px Segoe UI">${G.esc(kind.tell)}</div>`
      + `<img src="fv-${id}.png" style="position:absolute;left:${x}px;top:${y + 58}px;width:${PW}px;height:${PH}px">`
      + `<svg style="position:absolute;left:${x}px;top:${y + 58}px" width="${PW}" height="${PH}" viewBox="0 0 ${W} ${H}">${G.figure(sx, sy, BH * scale, G.FIGHTERS[0])}</svg>`);
  });
  const M = { 'As drawn': null, 'No red (protan)': [0.152286, 1.052583, -0.204868, 0.114503, 0.786281, 0.099216, -0.003882, -0.048116, 1.051998], 'No green (deutan)': [0.367322, 0.860646, -0.227968, 0.280085, 0.672501, 0.047413, -0.01182, 0.04294, 0.968881], 'No blue (tritan)': [1.255528, -0.076749, -0.178779, -0.078411, 0.930809, 0.147602, 0.004733, 0.691367, 0.3039], 'No colour': [0.2126, 0.7152, 0.0722, 0.2126, 0.7152, 0.0722, 0.2126, 0.7152, 0.0722] };
  const lin = (v) => v <= 0.04045 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4, srgb = (v) => v <= 0.0031308 ? v * 12.92 : 1.055 * v ** (1 / 2.4) - 0.055;
  const see = (hex, m) => { if (!m) return hex; const c = [1, 3, 5].map((i) => lin(parseInt(hex.slice(i, i + 2), 16) / 255)); return '#' + [0, 1, 2].map((i) => Math.round(255 * srgb(Math.max(0, Math.min(1, m[i * 3] * c[0] + m[i * 3 + 1] * c[1] + m[i * 3 + 2] * c[2])))).toString(16).padStart(2, '0')).join(''); };
  let y = 96 + 4 * (PH + 70) + 6;
  for (const [label, m] of Object.entries(M)) {
    panels.push(`<div style="position:absolute;left:14px;top:${y + 8}px;font:700 17px Segoe UI">${label}</div>` + KINDS.map((kind, i) => `<div style="position:absolute;left:${200 + i * 198}px;top:${y}px;width:192px;height:40px;background:${see(kind.base, m)}"></div>`).join(''));
    y += 46;
  }
  panels.push(KINDS.map((kind, i) => `<div style="position:absolute;left:${200 + i * 198}px;top:${y}px;width:192px;font:14px Segoe UI">${G.esc(kind.name)}</div>`).join(''));
  y += 34;
  writeFileSync(join(out, 'fv-rocks.html'), `<!doctype html><meta charset="utf-8"><body style="margin:0;background:#e2e0da;color:#1d2026;width:1800px;height:${y}px;position:relative">`
    + `<div style="position:absolute;left:14px;top:14px;font:700 32px Segoe UI">Eight kinds of rock, the same tier 3 full hit in each</div><div style="position:absolute;left:14px;top:58px;font:18px Segoe UI">The fight’s own camera, 7.3 body heights in radius and 3 deep. Bare rock: soil, plants and weather sit over it in the game.</div>${panels.join('')}`);
  console.log(`fightview rocks: 1800x${y}`);
}

// ---------- the first milestone's still (docs/ep/week-plan-2026-12-22.md, "The throw"): a tier 3 skid on a folded range ----------
// 39 long (docs/combat/the-throw.md), 6.8 wide and deep at the touch, 3.6 and shallow where the body stopped; he came from the left
const duskRock = (k) => ({ ...k, base: G.mix(k.base, '#3a3f66', 0.24), light: G.mix(k.light, '#3a3f66', 0.3), dark: G.mix(k.dark, '#2b3050', 0.2) });
const THROWS = {
  folded: { rock: KINDS.find((k) => k.short === 'folded'), blocks: false, TURF: '#465a39', TURF2: '#566c43', SOIL2: '#4a3728', SOIL3: '#62492f', CRACK: '#241d1c',
    lit: '#6d8a48', heapTop: '#62793f', far: '#526844', blade: ['#788744', '#364b2d'], patch: ['#4f6540', '#3d5133'], fallen: ['#332a26', '#4f6340', '#6b78a6'], fleck: '#7380b0',
    plants: ['#56733b', '#3f5c33', '#6a7f42'], grit: ['#97a3cc', '#7683b4', '#546199', '#9a7a50', '#7a5c3a'],
    sky: { top: '#2b3458', horizon: '#a3879a', far1: '#625d80', far2: '#46465f' }, cover: (y) => y > -7 ? '#465a39' : y > -22 ? '#4a3728' : null },
  snow: { rock: duskRock(KINDS.find((k) => k.short === 'old')), blocks: true, TURF: '#8793ae', TURF2: '#a9b4ca', SOIL2: '#4f4149', SOIL3: '#6c5a62', CRACK: '#3a3344',
    lit: '#b4bfd4', heapTop: '#a9b4ca', far: '#95a1bb', blade: ['#a2adc4', '#6f7b98'], patch: ['#8f9bb6', '#7e8aa6'], fallen: ['#4f4149', '#a9b4ca', '#8d7280'], fleck: '#c3ccdd',
    plants: ['#2f4046', '#27343c', '#45464a'], grit: ['#c3ccdd', '#a2adc4', '#a98e98', '#6c5a62', '#d6dcea'],
    sky: { top: '#1e2645', horizon: '#776c8c', far1: '#4f5378', far2: '#383d5c' }, cover: (y) => y > -34 ? '#9aa6c0' : y > -48 ? '#6f7b98' : y > -62 ? '#4f4149' : null },
};
for (const [ground, P] of Object.entries(THROWS)) {
  const prefix = ground === 'folded' ? 'throw' : 'throw-' + ground;
  if (only && !only.startsWith('throw')) continue;
  const rockK = P.rock;
  const { TURF, TURF2, SOIL2, SOIL3, CRACK } = P;
  const light = (c, t) => G.mix(c, G.RULES.litTo, t), dim = (c, t) => G.floorL(G.mix(c, G.RULES.shadeTo, t), G.RULES.minDugL);
  const lerp = (a, b, t) => a + (b - a) * t, clamp = (v) => Math.max(0, Math.min(1, v));
  const broken = (x, y) => {   // granite broken into unequal blocks, each its own shade, snow lodged in some seams
    const gx = Math.floor(x / 120), gy = Math.floor(y / 80);
    let a = 9e9, b = 9e9, id = 0, dy = 0;
    for (let i = gx - 1; i <= gx + 1; i++) for (let j = gy - 1; j <= gy + 1; j++) {
      const px = (i + 0.15 + 0.7 * G.hash(i, j, 111)) * 120, py = (j + 0.15 + 0.7 * G.hash(i, j, 112)) * 80, d = Math.abs(x - px) * 0.75 + Math.abs(y - py) * 1.1 + Math.abs(x - px + y - py) * 0.2;
      if (d < a) { b = a; a = d; id = G.hash(i, j, 113); dy = y - py; } else if (d < b) b = d;
    }
    if (b - a < 7) return id < 0.3 && dy > 0 ? P.lit : rockK.dark;
    const t = id < 0.25 ? G.mix(rockK.base, rockK.dark, 0.45) : id < 0.5 ? G.mix(rockK.base, rockK.dark, 0.18) : id < 0.8 ? rockK.base : G.mix(rockK.base, rockK.light, 0.45);
    return dy > 24 && b - a > 20 ? G.mix(t, G.RULES.litTo, 0.14) : t;
  };
  const rockAt = (x, y) => P.blocks ? broken(x, y) : pattern(rockK, x, y);
  const bedAt = (x, y) => P.cover(y + 8 * Math.sin(x / 47) + 5 * Math.sin(x / 19 + 2)) || rockAt(x, y);
  // wide bases and broken, jagged tops: heights as shares of the picture above the eye line
  const peaks = (sx, layer) => {
    const set = layer === 1 ? [[-0.42, 0.25, 0.3], [-0.17, 0.33, 0.34], [0.13, 0.22, 0.26], [0.37, 0.36, 0.36]] : [[-0.3, 0.14, 0.24], [0.0, 0.17, 0.3], [0.25, 0.12, 0.2], [0.5, 0.15, 0.22]];
    let v = layer === 1 ? 0.07 : 0.03;
    for (const [c, top, half] of set) { const u = Math.abs(sx - c) / half; if (u < 1) v = Math.max(v, top * Math.pow(1 - u, 1.15) + 0.02); }
    const n = (k, p) => { const q = sx * k + 50, i = Math.floor(q), w = q - i; return lerp(G.hash(i, p), G.hash(i + 1, p), w) - 0.5; };
    return v + (n(38, layer) * 0.05 + n(96, layer + 3) * 0.022) * clamp(v * 7);
  };
  const sky = { ...P.sky, peaks };
  const throwWorld = (x1) => {
    const x0 = x1 - 30 * BH, at = (x) => clamp((x - x0) / (x1 - x0));
    const step = (a, b, v) => { const u = clamp((v - a) / (b - a)); return u * u * (3 - 2 * u); };
    const half = (t) => {   // half widths, in body heights along the skid
      const d = t * 30, main = lerp(2.55, 1.5, clamp(d / 26)), scoop = 1 + (1 - step(3.8, 6.4, d)) * step(0, 1.2, d);
      return lerp(main * scoop, 0.75, step(25, 27, d)) * BH * clamp(0.3 + d);
    };
    const deep = (t) => { const d = t * 30; return lerp(lerp(1.6, 0.9, clamp(d / 26)), 0.3, step(25, 27, d)) * BH * clamp(d / 1.2) * clamp((30 - d) / 0.6 + 0.6); };
    const heapLen = 3.8 * BH, r = G.rng(71);
    // torn plates of the beds, big where he hit and smaller on the way, all rising the way he went
    const slabs = [];
    for (let x = x0 + 150; x < x1 - 60;) {
      const t = at(x), big = lerp(1.4, 0.55, t) * (0.8 + 0.4 * r());
      slabs.push(P.blocks ? { x, z: half(t) * 1.08 + r() * 130, w: (120 + r() * 120) * big, d: 110 + r() * 80, tilt: 0.1 + r() * 0.36, thick: (86 + r() * 46) * big, turf: true }
        : { x, z: half(t) * 1.08 + r() * 120, w: (200 + r() * 140) * big, d: 90 + r() * 70, tilt: 0.3 + r() * 0.36, thick: (66 + r() * 28) * big, turf: r() < 0.6 });
      x += (250 + r() * 130) * big;
    }
    // the scoop: the biggest plates, thrown out all round it, some back the way he came
    slabs.push({ x: x0 - 40, z: 200, w: 300, d: 140, tilt: -0.5, thick: 100, turf: true });
    for (const [at_, out_, w, tilt, thick] of [[0.6, 1.18, 260, -0.42, 92], [2.4, 1.24, 330, 0.3, 104], [4.6, 1.16, 250, 0.62, 86]]) slabs.push({ x: x0 + at_ * BH, z: half(at_ / 30) * out_, w, d: 150, tilt, thick, turf: tilt > 0 });
    slabs.forEach((b, i) => { b.seed = 300 + i; b.k1 = -0.45 + r() * 0.4; b.k2 = 0.2 + r() * 0.45; b.s = [0.55 + r() * 0.3, 1 + r() * 0.4, 0.3 + r() * 0.5]; });
    // the plate's line, in three straight pieces, and how far it is torn below that line at x
    const lineAt = (b, x) => {
      const h = b.w / 2, a = b.k1 * h, c = b.k2 * h, d = x - b.x, run = d < a ? (d - a) * b.s[0] : d < c ? (d - a) * b.s[1] : (c - a) * b.s[1] + (d - c) * b.s[2];
      return b.y0 + b.tilt * (run + a);
    };
    const tear = (b, x) => {
      const u = (x - b.x) / (b.w / 2), end = clamp((Math.abs(u) - 0.45) / 0.55), n = G.hash(Math.floor(x / 31), b.seed, 92), m = G.hash(Math.floor(x / 57), b.seed, 93);
      const gap = Math.abs(u - b.k2) < 0.045 ? b.thick * 0.5 : Math.abs(u - b.k1) < 0.03 ? b.thick * 0.3 : 0;
      return (n * 10 + end * end * b.thick * (0.25 + 1.0 * m * m + 0.25 * n) + gap) * (P.blocks ? 0.7 : 1);
    };
    const heapY = (x, z) => {
      const u = (x - (x1 - 0.6 * BH)) / (heapLen + 0.6 * BH), w = 2.4 * BH, e = 1 - (z / w) ** 2;
      if (u <= 0 || u >= 1 || e <= 0) return null;
      const env = u < 0.34 ? Math.sin(u / 0.34 * Math.PI / 2) : Math.cos((u - 0.34) / 0.66 * Math.PI / 2);
      // rucked up like a rug: three folds across the way he went
      const fold = Math.abs(Math.sin(u * 3 * Math.PI + z * 0.004 + 0.4)), clod = (G.hash(Math.floor(x / (P.blocks ? 56 : 34)), Math.floor(z / 40), 12) - 0.5) * (P.blocks ? 26 : 9);
      return { y: env * Math.sqrt(e) * 0.76 * BH * (P.blocks ? 0.84 + 0.1 * fold : 0.72 + 0.28 * fold) + clod * clamp(env * 3) - (1 - clamp(u * 5)) * deep(1), fold, u };
    };
    const trench = (x, z) => {
      const t = (x - x0) / (x1 - x0);
      if (t > 0 && x <= x1) {
        const tt = clamp(t), seg = x / 110, i = Math.floor(seg), jag = 1 + (lerp(G.hash(i, z > 0 ? 1 : 2, 8), G.hash(i + 1, z > 0 ? 1 : 2, 8), seg - i) - 0.5) * 0.2;
        const rho = Math.abs(z) / (half(tt) * jag), d = deep(tt);
        if (rho <= 0.28) return { y: -d, kind: 'floor' };
        if (rho <= 1) return { y: -d * (1 - rho) / 0.72 + (G.hash(Math.floor(x / 90), Math.floor(z / 50), 4) - 0.5) * 14 * Math.min(1, (1 - rho) * 5), kind: 'side' };
        if (rho <= 1.4) { const q = (((x + (z > 0 ? 0 : 90)) / 170) % 1 + 1) % 1; return { y: (0.12 + 0.34 * q) * BH * lerp(1.3, 0.6, tt) * (tt < 0.2 ? 1.7 - 3.5 * tt : 1) * Math.min(1, (1.4 - rho) / 0.4 * 1.5) * Math.min(1, t * 14), kind: 'lip', q }; }
      }
      return { y: 0, kind: 'ground' };
    };
    const plants = [];
    for (let i = 0; i < 300; i++) { const big = i % 13 === 0, x = x0 - 400 + r() * (x1 - x0 + 2600), z = 3.4 * BH + r() * r() * 1600; plants.push({ x, z, w: big ? 56 + r() * 50 : 12 + r() * 10, h: big ? (P.blocks ? 70 + r() * 70 : 26 + r() * 30) : 12 + r() * 20, big, tone: P.plants[i % 3] }); }
    const lumps = P.blocks ? Array.from({ length: 16 }, (_, i) => { const x = x0 + 300 + r() * (x1 - x0 + 100), t = at(x), w = (90 + r() * 110) * lerp(1.3, 0.7, t); return { x, z: half(t) * 1.3 + r() * r() * 420, w, h: w * (0.34 + r() * 0.22) }; }) : [];
    const solidY = (x, z) => { const t = trench(x, z), hp = heapY(x, z); return hp && hp.y > t.y ? { y: hp.y, kind: 'heap', fold: hp.fold, u: hp.u } : t; };
    const near = x1 - 6.9 * BH, low = 0.6 * BH;   // five body heights behind him, and all that is ahead
    const seat = (b) => { b.y0 = Math.max(0, solidY(b.x, b.z).y) - 12 + b.tilt * b.w / 2 + (P.blocks ? b.thick * 0.6 : 0); };
    for (const b of slabs) {
      seat(b);
      while (b.x + b.w / 2 > near && lineAt(b, b.x + b.w / 2) > low && b.w > 40) { b.tilt *= 0.86; b.thick *= 0.93; b.w *= 0.95; seat(b); }
    }
    for (const m of lumps) if (m.x + m.w / 2 > near) m.h = Math.min(m.h, low);
    for (let i = lumps.length - 1; i >= 0; i--) if (lumps[i].x + lumps[i].w / 2 > x1) lumps.splice(i, 1);
    for (const p of plants) if (p.x > near && p.x < x1 + 14 * BH) if (p.h > 0.42 * BH) { p.w *= 0.42 * BH / p.h; p.h = 0.42 * BH; }
    for (const p of plants) { const g = solidY(p.x, p.z); p.y = g.y; p.ok = g.kind === 'ground'; }

    // the near ground, which can only be painted: cracks off the trench, plates lying flat, clods and tufts
    const quads = [];
    for (let i = 0; i < 130; i++) {
      const t = i < 30 ? r() * 0.2 : i < 70 ? 0.8 + r() * 0.35 : r() * 1.1, x = lerp(x0, x1 + 300, t), far = r(), k = (1 - 0.6 * far * r()) * (i % 11 === 0 ? 1.8 : 1);
      quads.push({ x: x + (r() - 0.3) * 260, z: -(half(clamp(t)) + 80 + far * 1300), w: (26 + r() * 52) * k, d: (60 + r() * 100) * k, rot: 0.2 + r() * 0.9, seed: i });
    }
    const jagged = (v, slot) => { const i = Math.floor(v / 85), q = v / 85 - i; return lerp(G.hash(i, slot, 35), G.hash(i + 1, slot, 35), q) - 0.5; };
    const flat = (x, z) => {
      const t = at(x), az = Math.abs(z), edge = half(t) * 1.05, live = x > x0 - 100 && x < x1 + 450;
      const past = x - (x1 + 2.6 * BH);
      if (past > 0 && past < 6 * BH && z < 0) {
        const fade = 1 - past / (6 * BH);
        for (const [z0, run, slot, reach] of [[1.6, 1.5, 71, 6], [3.6, 2.6, 72, 4]]) {
          if (past < reach * BH && Math.abs(az - (z0 * BH + run * past + 90 * jagged(x, slot))) < 34 * (1 - past / (reach * BH)) + 6) return CRACK;
        }
        const gx = Math.floor((x + Math.floor(az / 130) * 23) / 36), gz = Math.floor(az / 130), du = (x + gz * 23) / 36 - gx - 0.5, dv = az / 130 - gz - 0.5;
        if (az < 2 * BH + past * 2.4 && G.hash(gx, gz, 73) < 0.34 * fade && Math.abs(du) * 1.3 + Math.abs(dv) < 0.55) return [rockK.base, rockK.dark, P.fallen[0], P.fleck][Math.floor(G.hash(gx, gz, 74) * 4)];
      }
      if (z < 0) {
        if (live) {
          for (const q of quads) {
            if (q.x + q.w > x1 - 4 * BH) continue;
            const dx = x - q.x, dz = z - q.z, c = Math.cos(q.rot), sn = Math.sin(q.rot), u = dx * c + dz * sn, v = -dx * sn + dz * c, m = Math.abs(u) / (q.w / 2) + Math.abs(v) / (q.d / 2) * 0.55;
            if (Math.abs(u) < q.w / 2 && Math.abs(v) < q.d / 2 && m < 1.15) return m > 0.95 || v < -q.d / 2 + 22 ? P.fallen[0] : q.seed % 3 === 0 ? P.fallen[1] : (((v + u * 0.25) % 66 + 66) % 66 < 13 && !P.blocks ? P.fallen[2] : q.seed % 2 ? G.mix(rockK.base, '#20242f', 0.2) : rockK.dark);
          }
          const slot = Math.floor(x / 210), len = edge + 500 + 1000 * G.hash(slot, 31), mid = (slot + 0.5) * 210 + 70 * jagged(az, slot) - (az - edge) * (0.06 + 0.14 * G.hash(slot, 32));
          if (x < x1 && az > edge && az < len && G.hash(slot, 36) < 0.6 && Math.abs(x - mid) < 6 * (1 - az / len) + 1.5) return CRACK;
          if (az < edge * 1.25) return G.hash(Math.floor(x / 50), Math.floor(az / 42), 33) < 0.35 ? rockK.dark : SOIL2;
          const gx = Math.floor(x / 15), gz = Math.floor(az / 34), c = G.hash(gx, gz, 34), du = x / 15 - gx - 0.5, dv = az / 34 - gz - 0.5;
          if (Math.abs(du) * (0.7 + 2.4 * G.hash(gx, gz, 37)) + Math.abs(dv + (G.hash(gx, gz, 38) - 0.5) * du) * (0.8 + 1.6 * G.hash(gx, gz, 39)) < 0.55 && c < 0.13 * clamp(1.2 - (az - edge) / 1500)) return c < 0.012 ? P.fleck : c < 0.05 ? rockK.dark : c < 0.09 ? SOIL2 : P.fallen[0];
        }
        const col = Math.floor(x / 18), row = Math.floor((az + col * 13) / 40), h = G.hash(col, row, 64), du = x / 18 - col - 0.5, dv = (az + col * 13) / 40 - row;
        if (h < 0.1 && Math.abs(du) < dv * 0.5) return h < 0.03 ? P.blade[0] : P.blade[1];
        const patch = G.hash(Math.floor((x + Math.floor(az / 130) * 90) / 260), Math.floor(az / 130), 65);
        return patch < 0.25 ? P.patch[0] : patch > 0.86 ? P.patch[1] : TURF;
      }
      if (live && az < edge * 1.5) return G.hash(Math.floor(x / 45), Math.floor(az / 38), 66) < 0.3 ? rockK.dark : SOIL2;
      const h = G.hash(Math.floor((x + G.hash(Math.floor(z / 70), 61) * 120) / 120), Math.floor(z / 70), 62);
      return h < (P.blocks ? 0.05 : 0.14) ? SOIL2 : h > 0.78 ? P.far : TURF;
    };
    const K = { sky, deep: [0.06, 0.14, 0.22], layers: [{ to: 9999, tones: [rockK.base] }], rim: { tone: SOIL2 }, flat };
    const heapTone = (x, y, top) => {   // inside the pushed-up ground: turf rucked over, soil under it, rock dragged up in lumps
      const s = top - y;
      if (s < (P.blocks ? 14 : 9) && (!P.blocks || G.hash(Math.floor(x / 52), 141) < 0.45)) return P.heapTop;   // under snow the cap is in patches: an unbroken lip reads as hose
      if (P.blocks) {
        const gx = Math.floor((x + y * 0.6) / 62), gy = Math.floor((y - x * 0.25) / 44), h = G.hash(gx, gy, 121);
        return h < 0.1 ? TURF : h < 0.58 ? SOIL2 : h < 0.7 ? SOIL3 : broken(x + gx * 31, y + gy * 17);
      }
      if (s < 30) return SOIL3;
      const k = G.hash(Math.floor((x + y * 0.9) / 46), Math.floor((y - x * 0.35) / 34), 21);
      return k < 0.16 ? rockK.base : k < 0.22 ? rockK.light : k < 0.5 ? SOIL3 : SOIL2;
    };
    const world = {
      K, floor: -2.4 * BH, solid: true, x0, x1,
      cut: (y, g0, lx) => { if (g0.kind === 'heap') return heapTone(lx, y, g0.y); if (g0.kind === 'bent') return dim(bedAt(lx, y), 0.12); return bedAt(lx, y); },
      h(x, z) {
        let g = solidY(x, z);
        for (const b of slabs) {
          const u = (x - b.x) / (b.w / 2), v = (z - b.z) / (b.d / 2);
          if (Math.abs(u) >= 1 || Math.abs(v) >= 1 - 0.3 * Math.abs(u)) continue;
          const line = lineAt(b, x), y = line - tear(b, x);
          if (y > g.y) g = { y, kind: 'bent', b, top: line };
        }
        for (const m of lumps) {
          const u = (x - m.x) / (m.w / 2), d = Math.hypot(u, (z - m.z) / (m.w / 2));
          if (d < 1) { const y = m.h * Math.sqrt(1 - d * d) - 4; if (y > g.y) g = { y, kind: 'boulder', m, u }; }
        }
        for (const p of plants) {
          if (!p.ok) continue;
          const d = Math.hypot((x - p.x) / (p.w / 2), (z - p.z) / (p.w / 2));
          if (d >= 1) continue;
          const y = p.y + p.h * (p.big && !P.blocks ? Math.sqrt(1 - d * d) : 1 - d);
          if (y > g.y) g = { y, kind: 'plant', p, u: (x - p.x) / (p.w / 2) };
        }
        return g;
      },
      colour(p) {
        const { x, z, y, g, face } = p;
        if (g.kind === 'boulder') { if (y > g.m.h * 0.62) return g.u > 0.35 ? TURF : P.lit; return g.u < -0.3 ? light(rockK.base, 0.2) : g.u > 0.35 ? dim(rockK.base, 0.3) : rockK.base; }
        if (g.kind === 'plant' && P.blocks && y > g.p.y + g.p.h * 0.66) return P.lit;
        if (g.kind === 'plant') return g.u < -0.25 ? light(g.p.tone, 0.14) : g.u > 0.3 ? dim(g.p.tone, 0.3) : g.p.tone;
        if (g.kind === 'bent') {
          const down = g.top - y;
          if (!face) return g.b.turf ? TURF2 : light(rockK.base, 0.3);
          if (down > g.b.thick) return y < 0 ? dim(bedAt(x, y), 0.2) : dim(SOIL2, G.hash(Math.floor((x + y * 1.3) / 44), Math.floor((y - x * 0.4) / 30), 65) < 0.3 ? 0.22 : 0.3);
          if (P.blocks) return down < 22 ? (down < 14 ? P.lit : TURF) : broken(x + g.b.seed * 137, y + g.b.seed * 53);
          if (down > 8 && ((x - g.b.x + down * 0.5 + 900) % 92) < 5) return rockK.dark;
          return down < 8 ? (g.b.turf ? P.lit : rockK.light) : down < 16 ? (g.b.turf ? SOIL3 : rockK.light) : down < g.b.thick * 0.56 ? rockK.base : down < g.b.thick * 0.72 ? rockK.light : rockK.dark;
        }
        if (g.kind === 'heap') {
          if (!face) return P.blocks ? (g.fold > 0.85 ? TURF2 : g.fold > 0.6 ? rockK.base : SOIL2) : g.fold > 0.62 ? TURF2 : g.fold > 0.3 ? SOIL3 : SOIL2;
          const k = G.hash(Math.floor((x + z * 0.4) / 44), Math.floor((y + x * 0.3) / 30), 22);
          if (P.blocks) return k < 0.12 ? TURF2 : k < 0.56 ? SOIL2 : k < 0.68 ? SOIL3 : k < 0.86 ? rockK.base : dim(rockK.base, 0.24);   // soil torn up through the snow: the darkest thing at the end of the trench
          return g.fold > 0.8 && k < 0.5 ? P.heapTop : P.blocks && k > 0.72 ? TURF : dim(k < 0.2 ? rockK.base : k < 0.55 ? SOIL3 : SOIL2, 0.1);
        }
        if (g.kind === 'ground') return face && y < -7 ? dim(bedAt(x, y), 0.08) : flat(x, z);
        if (face) return y >= 0 ? dim(g.kind === 'lip' && g.q > 0.55 ? SOIL3 : rockAt(x, y), 0.1) : dim(bedAt(x, y), 0.08);
        if (g.kind === 'floor') { const lane = Math.floor(z / 22), run = Math.floor((x + G.hash(lane, 15) * 700) / 230); return G.hash(run, lane, 16) < 0.26 ? G.mix(rockK.base, rockK.light, 0.45) : dim(rockK.base, 0.2); }
        if (g.kind === 'side') return dim(bedAt(x, y), clamp(-y / (1.6 * BH)) * 0.22);
        if (g.kind === 'lip') return g.q > 0.5 ? SOIL3 : light(rockK.base, 0.2);
        return light(bedAt(x, y), 0.1);
      },
    };
    return world;
  };
  // grit still coming down behind him: solid chips, long in the way they fly, thrown up and forward
  const grit = (w, who, map, k) => {
    const r = G.rng(88), out = [], stop = w.x1;
    for (let i = 0; i < 150; i++) {
      const u = r(), back = u * u * (i < 100 ? 12 : 36) * BH, x = stop + 1.6 * BH - back, up = (0.15 + (0.5 + 2.4 * Math.sin(Math.PI * clamp(back / (13 * BH)))) * r()) * BH;
      if (Math.abs(x - who) < 1.3 * BH && up < 2.2 * BH) continue;
      const len = (8 + 46 * r() * r()) * k, ang = -0.34 + (back > 6 * BH ? -0.2 : 0.14) + (r() - 0.5) * 0.24, [px, py] = map(x, up), c = Math.cos(ang), sn = -Math.sin(ang), t = Math.min(len * 0.22, 7 * k);
      const Q = (a, b) => (px + c * a - sn * b).toFixed(1) + ' ' + (py + sn * a + c * b).toFixed(1);
      out.push(`<path d="M ${Q(len / 2, 0)} L ${Q(len * 0.18, t)} L ${Q(-len / 2, 0)} L ${Q(len * 0.1, -t * 0.8)} Z" fill="${P.grit[Math.floor(r() * 5)]}"/>`);
    }
    return out.join('');
  };
  const still = (id, x1, tall, cx) => {
    if (only && only !== id && only !== 'throw') return;
    const w = throwWorld(x1), feet = -w.floor * 0 - 1.12 * BH, scale = (H / 2 / TAN) / (tall / 2 / TAN), ey = feet + tall * (0.5 - 3.5 / 12), who = x1 - 1.9 * BH;
    writeFileSync(join(out, `fv-${id}.png`), render(w, { W, H, tall, cx, feet, face: 'band' }).png);
    const map = (x, y) => [W / 2 + (x - cx) * scale, H / 2 - (y - ey) * scale], [sx, sy] = map(who, w.h(who, 0).y);
    writeFileSync(join(out, `fv-${id}.html`), `<!doctype html><meta charset="utf-8"><body style="margin:0;width:${W}px;height:${H}px;position:relative;background:${P.sky.top}"><img src="fv-${id}.png" style="position:absolute;left:0;top:0">`
      + `<svg style="position:absolute;left:0;top:0" width="${W}" height="${H}">${grit(w, who, map, scale)}<ellipse cx="${sx.toFixed(1)}" cy="${sy.toFixed(1)}" rx="${(26 * scale).toFixed(1)}" ry="${(5 * scale).toFixed(1)}" fill="#0d0f18" fill-opacity="0.45"/>${G.figure(sx, sy, BH * scale, { main: '#ffb02e', second: '#fff6dc' })}</svg>`);
    console.log(`fightview ${id}: ${W}x${H}`);
  };
  still(prefix, 5.5 * BH, 14 * BH, 0);
  still(prefix + '-whole', 5.5 * BH, 23 * BH, -8 * BH);
}

// ---------- under soil, plants and snow: how the rock is mostly met ----------
// plants standing on the untouched ground round a hole, and a cap of whatever lies on the loose pieces
function covered(w, C, R) {
  const r = G.rng(C.seed), list = [];
  for (let i = 0; i < C.count; i++) {
    const big = i % C.every === 0, x = (r() - 0.5) * 2600, z = 40 + r() * r() * 1700;
    if (Math.hypot(x, z) < R * 1.16) continue;
    list.push({ x, z, big, w: big ? 70 + r() * 70 : 14 + r() * 14, h: big ? C.tall[0] + r() * C.tall[1] : 14 + r() * 22, tone: C.plants[i % C.plants.length], spike: !big || C.spiky, sit: w.h(x, z).y });
  }
  return { ...w,
    h(x, z) {
      let g = w.h(x, z);
      if (g.kind !== 'ground') return g;
      for (const p of list) {
        const d = Math.hypot((x - p.x) / (p.w / 2), (z - p.z) / (p.w / 2));
        if (d >= 1) continue;
        const y = p.sit + p.h * (p.spike ? 1 - d : Math.sqrt(1 - d * d));
        if (y > g.y) g = { y, kind: 'plant', p, u: (x - p.x) / (p.w / 2) };
      }
      return g;
    },
    colour(p) {
      if (p.g.kind === 'plant') { const t = C.cap && p.y > p.g.p.sit + p.g.p.h * 0.6 ? '#eef2f7' : p.g.p.tone; return p.g.u < -0.25 ? G.mix(t, G.RULES.litTo, 0.14) : p.g.u > 0.3 ? G.mix(t, G.RULES.shadeTo, 0.3) : t; }
      if (C.cap && !p.face && (p.g.kind === 'box' || p.g.kind === 'slab' || p.g.kind === 'rim')) return '#e8eef6';
      return w.colour(p);
    },
  };
}
const patchy = (tones, shares, seed) => (x, z) => { let h = G.hash(Math.floor((x + G.hash(Math.floor(z / 80), seed) * 130) / 120), Math.floor(z / 80), seed + 1); for (let i = 0; i < shares.length; i++) { if (h < shares[i]) return tones[i + 1]; h -= shares[i]; } return tones[0]; };
const wave = (x, a) => a * (Math.sin(x / 61) + 0.6 * Math.sin(x / 23 + 2)) / 1.6;
const COVERS = [
  { kind: 'folded', title: 'Folded range under turf, soil and young trees', note: 'Turf and a thin soil. The waves start under them, less than a body’s height down.', seed: 201, count: 240, every: 9, tall: [60, 70], spiky: true, plants: ['#3f5c33', '#56733b', '#2f4a30'], rim: '#4a3728',
    band: (x, d) => d < 12 + wave(x, 3) ? '#56733b' : d < 46 + wave(x, 8) ? '#4a3728' : d < 60 + wave(x, 10) ? '#62492f' : null, top: patchy(['#4f6a39', '#5d7a42', '#4a3728'], [0.3, 0.08], 71) },
  { kind: 'river', title: 'River and desert beds under dry ground and scrub', note: 'A pale crust and stony subsoil over the red cliffs.', seed: 207, count: 150, every: 7, tall: [24, 30], plants: ['#7d7a3e', '#5f6a3a', '#9a8a4a'], rim: '#b98d56',
    band: (x, d) => d < 16 + wave(x, 4) ? '#d9b36c' : d < 40 + wave(x, 9) ? '#a9794a' : d < 52 + wave(x * 1.7, 7) ? '#c29659' : null, top: patchy(['#d2aa66', '#dfbd7a', '#b98d56'], [0.25, 0.14], 73) },
  { kind: 'old', title: 'Old high ground under snow', note: 'Deep snow, a dark line of frozen soil, then the pink blocks. Boulders and shrubs keep their caps.', seed: 213, count: 90, every: 8, tall: [34, 34], plants: ['#3b4a45', '#54503f'], cap: true, rim: '#e8eef6',
    band: (x, d) => d < 44 + wave(x, 9) ? '#eef2f7' : d < 58 + wave(x, 10) ? '#b9c6da' : d < 76 + wave(x, 7) ? '#5d4a48' : null, top: patchy(['#e8eef6', '#f6f8fb', '#cdd8e8'], [0.25, 0.18], 75) },
];
if (!only || only.startsWith('cover')) {
  const tall = 12 * BH, feet = -3 * BH, scale = (H / 2 / TAN) / (tall / 2 / TAN), ey = feet + tall * (0.5 - 3.5 / 12), panels = [];
  let y = 96;
  for (const C of COVERS) {
    const id = 'cover-' + C.kind, world = kindWorld(KINDS.find((k) => k.short === C.kind), C);
    if (!only || only === id || only === 'cover') writeFileSync(join(out, `fv-${id}.png`), render(world, { W, H, tall, cx: 0, feet, face: 'band' }).png);
    const sx = W / 2, sy = H / 2 - (world.h(0, 0).y - ey) * scale;
    panels.push(`<div style="position:absolute;left:14px;top:${y}px;font:700 24px Segoe UI">${G.esc(C.title)}</div><div style="position:absolute;left:14px;top:${y + 34}px;font:17px Segoe UI">${G.esc(C.note)}</div><img src="fv-${id}.png" style="position:absolute;left:12px;top:${y + 64}px;width:${W}px;height:${H}px">`
      + `<svg style="position:absolute;left:12px;top:${y + 64}px" width="${W}" height="${H}">${G.figure(sx, sy, BH * scale, { main: '#ffb02e', second: '#fff6dc' })}</svg>`);
    y += H + 92;
  }
  writeFileSync(join(out, 'fv-cover.html'), `<!doctype html><meta charset="utf-8"><body style="margin:0;background:#e2e0da;color:#1d2026;width:1800px;height:${y}px;position:relative"><div style="position:absolute;left:14px;top:14px;font:700 32px Segoe UI">How the rock is mostly met: under soil, plants and snow</div><div style="position:absolute;left:14px;top:58px;font:18px Segoe UI">The same tier 3 full hit, 7.3 body heights in radius and 3 deep, from the fight’s own camera. A colour stand-in, not a fighter.</div>${panels.join('')}`);
  console.log(`fightview cover: 1800x${y}`);
}

// ---------- a town on the broken ground (towns.mjs) ----------
if (!only || only.startsWith('town')) (await import('./towns.mjs')).default({ render, kindWorld, out, only });
if (!only || only.startsWith('tiers')) (await import('./towns-tiers.mjs')).default({ render, kindWorld, out, only });
