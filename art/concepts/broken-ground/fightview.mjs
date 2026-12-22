// The fight's own camera on broken ground (docs/camera/broken-ground.md): level, the eye a little above the feet, everything
// in front of the fighters' line pressed down under the sight line, so each hole is seen cut open along the fight.
// Sizes: docs/design/ground-that-breaks.md sections 1.4, 1.5 and 1.9. A column by column draw of a height field, no browser needed.
// Usage: node fightview.mjs <out-dir> [only-view]   writes <out-dir>/fv-<view>.png and fv.html (the sheet, for one capture)
import * as G from './lib.mjs';
import ROCK from './kinds/rock.mjs';
import SOIL from './kinds/soil.mjs';
import { writeFileSync } from 'node:fs';
import { deflateSync } from 'node:zlib';
import { join, resolve } from 'node:path';

if (!process.argv[2]) throw new Error('usage: node fightview.mjs <out-dir> [only-view]');
const BH = 75, out = resolve(process.argv[2]), only = process.argv[3];
const TAN = 0.2679491924;                 // the game's lens: 30 degrees
const DROP = 0.08;                        // how fast the near ground is held under the sight line
const rad = Math.PI / 180;

// ---------- the ground's beds ----------
const rock = { ...ROCK, layers: [...ROCK.layers.slice(0, 8), { to: 214, label: 'sandstone', tones: ['#94836d'] }, { to: 268, label: 'granite', tones: ['#a39a8b'] },
  { to: 286, label: 'shale', tones: ['#655d55'] }, { to: 345, label: 'limestone', tones: ['#a79d88'] }, { to: 400, tones: ['#a39a8b'] }, { to: 420, tones: ['#655d55'] }, { to: 488, tones: ['#857663'] }, { to: 512, tones: ['#a79d88'] }, { to: 580, tones: ['#94836d'] }, { to: 600, tones: ['#655d55'] }, { to: 9999, label: 'granite', tones: ['#a39a8b'] }] };
const soil = { ...SOIL, crest: '#47702f', rubble: ['#8a6d4a', '#5e4a31'], piece: { ...SOIL.piece, top: G.mix(SOIL.piece.top, G.RULES.shadeTo, 0.18), top2: SOIL.piece.top2 && G.mix(SOIL.piece.top2, G.RULES.shadeTo, 0.18) }, layers: [{ to: 24, tones: ['#4e7c36'] }, { to: 58, tones: ['#55402a'] }, { to: 112, tones: ['#74593b'] }, { to: 126, tones: ['#9a8663'] }, { to: 150, tones: ['#6b5338'] }, { to: 9999, every: 60, tones: ['#7e7a6e', '#5a574e'] }] };
const bed = (K, d) => G.layerTone(K, Math.max(1, d));

// ---------- holes: many cornered, a ledge on each hard bed, some ledges running out ----------
function hole({ x, r, depth, sides, rough, seed, ledges, slumps = [], rim, floorU = 0.45, scarp = 0 }) {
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
      if (scarp) {
        if (q.rho > 0.9 - 0.05 * G.hash(q.facet, seed, 71)) return scarp * (0.75 + 0.5 * G.hash(q.facet, seed, 72));
        return Math.min(depth, scarp + (depth - scarp) * Math.max(0, (0.9 - q.rho) / (0.9 - floorU)) + (G.hash(q.facet, seed, 73) - 0.5) * 34);
      }
      if (!ledges) return depth * Math.min(1, Math.pow((1 - q.rho) / (1 - floorU), 0.8));
      for (let k = 1; k <= steps; k++) if (q.rho > q.v(k)) return ledges[k - 1];
      return depth;
    },
    rimAt(q) {
      if (!rim || q.rho > 1.28) return 0;
      const u = q.ang * 11, i = Math.floor(u), w = u - i, jag = 0.45 + 1.1 * (G.hash(i, seed, 12) * (1 - w) + G.hash(i + 1, seed, 12) * w);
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
function craterWorld({ K, holes, floorBlocks }) {
  const inBox = boxes(floorBlocks || []);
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
      const g = base(x, z), hit = inBox(x, z);
      if (!hit) return g;
      const sit = base(hit.b.x, hit.b.z).y, tip = (G.hash(hit.b.seed, 61) - 0.5) * 1.3, top = sit + hit.b.h * (0.75 + tip * hit.u / hit.b.w);
      return top > g.y && g.y > sit - 14 ? { y: top, kind: 'box', box: hit, sit } : g;
    },
    colour(p) {
      const { x, z, y, g, face } = p;
      if (g.kind === 'box' && !(face && y < g.sit - 3)) {
        const T = K.piece, b = g.box.b;
        if (face) { const n = Math.abs(g.box.u) / b.w > Math.abs(g.box.v) / b.d ? [Math.sign(g.box.u) * g.box.c, 0, Math.sign(g.box.u) * g.box.s] : [0, 0, -1]; return G.faceTone(b.seed % 3 ? T.side : T.side2 || T.side, n); }
        return b.seed % 3 ? T.top : T.top2 || T.top;
      }
      if (g.kind === 'rubble') { const t = rubbleSides(K)[g.side < 0 ? 0 : 1], c = G.hash(Math.floor((x + y * 0.8) / 60), Math.floor((y - x * 0.3) / 44), 7); return c < 0.16 ? G.mix(t, G.RULES.litTo, 0.12) : c > 0.84 ? G.mix(t, G.RULES.shadeTo, 0.14) : t; }
      if (g.kind === 'ground' && !face) return ground(K, x, z);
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
      if (hl && -y >= hl.depth - 2) { const t = G.floorL(G.mix(bed(K, hl.depth - 1), G.RULES.shadeTo, G.RULES.floorMix), G.RULES.minDugL), c = G.hash(Math.floor((x + z * 0.6) / 90), Math.floor(z / 64), 5); return c < 0.2 ? G.mix(t, G.RULES.litTo, 0.07) : c > 0.82 ? G.mix(t, G.RULES.shadeTo, 0.12) : t; }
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
      if (g.kind === 'ground') return ground(K, x, z);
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
    const r1 = far(1, 0.11, 0.1), r2 = far(2, 0.05, 0.07);
    for (let Y = 0; Y < h; Y++) { const c = Y > r2 ? col('#7d8b9c') : Y > r1 ? col('#98a9bb') : Y > h * 0.22 ? skyH : skyT, o = (Y * w + X) * 3; img[o] = c[0]; img[o + 1] = c[1]; img[o + 2] = c[2]; }
    // behind the fighters' line: march away, filling upward what each step shows above the last
    const g0 = world.h(lx, 0), lineY = Math.round(cy - f * (g0.y - ey) / D);
    let top = Math.min(h, Math.max(0, lineY)), prev = g0.y, crest = false;
    for (let z = 2; z < 30 * BH; z += 2 + z * 0.0016) {
      const x = ex + sx * (z + D), g = world.h(x, z), Y = Math.round(cy - f * (g.y - ey) / (z + D));
      if (Y < top) {
        const rise = g.y - prev, isFace = rise > 3.4;
        const sm = isFace ? null : world.colour({ x, z, y: g.y, g, face: false });
        for (let p = Math.max(0, Y); p < top; p++) put(X, p, isFace ? world.colour({ x, z, y: ey - (p + 0.5 - cy) * (z + D) / f, g, face: true, slope: 2 / Math.max(rise, 0.5) }) : sm);
        // a thin lit edge where a tread's front corner catches the light
        if (isFace && rise > 16 && Y >= 0 && Y + 3 < top && g.kind === 'wall') { const c = G.floorL(G.mix(bed(K, Math.max(1, -g.y)), G.RULES.litTo, 0.34), G.RULES.minDugL); for (let p = Y; p < Y + 3; p++) put(X, p, c); }
        top = Math.max(0, Y);
        crest = g.kind === 'rim';
      }
      prev = g.y;
    }
    if (crest && K.crest) for (let p = top; p < Math.min(h, top + 7 * S); p++) put(X, p, p < top + 2 * S ? G.mix(K.crest, G.RULES.litTo, 0.25) : K.crest);
    // in front of the line: nothing stands above the sight line to the line's own ground; each point keeps its own colour
    for (let Y = Math.max(0, lineY); Y < h; Y++) {
      if (face === 'cut' && (g0.y < -6 || g0.kind === 'heap' || g0.kind === 'box')) {   // the fix: the near side painted as the cut face, beds level by height
        const y = ey - (Y + 0.5 - cy) * D / f;
        let c = y > 0 ? K.rim.tone || bed(K, 1) : bed(K, -y);
        if (g0.kind === 'rubble' || g0.kind === 'box') c = y > g0.y - 22 ? world.colour({ x: lx, z: 0, y, g: g0, face: true }) : c;
        put(X, Y, G.floorL(Y - lineY < 6 ? G.mix(c, G.RULES.litTo, 0.5) : G.mix(c, G.RULES.shadeTo, y > world.floor - 40 ? 0.18 : y > world.floor - 170 ? 0.32 : 0.44), G.RULES.minDugL));
        continue;
      }
      const k = (Y + 0.5 - lineY) / (f * DROP), z = D * k / (1 + k), t = z / D, x = ex + (lx - ex) * (1 - t), g = world.h(x, -z);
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

const W = 1776, H = 999;
const CUT = 'Under the hole, below the fighters’ line, each bed is drawn level at its true height, with a lit edge along the line.';
const base4 = [
  { id: 'near', title: 'Rock: the newer crater at the fight’s usual size', world: rockWorld, tall: 12 * BH, cx: 0, feet: -4.3 * BH, who: 0, note: '10.2 body heights in radius, 4.3 deep: wider than the picture.' },
  { id: 'both', title: 'Rock: both craters, zoomed out', world: rockWorld, tall: 18 * BH, cx: -4.4 * BH, feet: -4.3 * BH, who: 0, note: 'The older one, 5.3 by 2.2, on the left. The same rust seam sits at the same height in both.' },
  { id: 'soil', title: 'Soil: its own full crater at the fight’s usual size', world: soilWorld, tall: 12 * BH, cx: 0, feet: -3.2 * BH, who: 0, note: '14.6 in radius, 3.2 deep, a round bowl with sloped walls.' },
  { id: 'trench', title: 'Rock: the trench a skidding body leaves (he came from the left)', world: trench, tall: 14 * BH, cx: 0.5 * BH, feet: -1.5 * BH, who: 1.5 * BH, note: '4.6 wide, 2.2 deep: scoop, raised edges, the heap where he stopped.' },
];
const SHEETS = {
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
