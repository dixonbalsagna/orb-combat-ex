// Forest floor: leaf litter over dark loam, an ochre clay seam, then stone. It tears: litter is thrown back off the
// dark soil, roots snap and hang in the wall, and the trunks go down as spokes, pointing away from the blow.
// Tones: materials.json litter and the biome's subsoil and greens (data/art/biomes.json, forest).
const LITTER = '#7a5c38', LOAM = '#4e3a28', SOIL = '#5c4530', DARK = '#3d2e22', CLAY = '#a8842e';
const LEAF = ['#a8884a', '#b0713a', '#5a442a', '#8d7a3e'];
const DOWN = '#8b7254';   // fallen trunks, lighter than the soil they lie on
const BARK = '#5f4a34', WOOD = '#b79766', ROOT = '#8a6a44', ROOTEND = '#d3b684';
const HAZE = '#c0dce8';
const GREEN = ['#4a7a40', '#3a6838', '#2a5232'];

// ---------- litter: single leaves, gathered into one path per colour to keep the file small ----------
function leaves(G, cam, list) {
  const d = LEAF.map(() => '');
  for (const [x, z, a, len, c, y = 0] of list) {
    if (cam.scale([x, y, z]) * len < 2.2) continue;
    const ux = Math.cos(a) * len / 2, uz = Math.sin(a) * len / 2, nx = -uz * 0.55, nz = ux * 0.55;
    const pts = [[x - ux, y, z - uz], [x + nx, y, z + nz], [x + ux, y, z + uz], [x - nx, y, z - nz]].map(cam.proj);
    if (!G.offPanel(cam, pts)) d[c] += G.path(pts);
  }
  return d.map((p, i) => (p ? `<path d="${p}" fill="${LEAF[i]}"/>` : '')).join('');
}
// a tapered line lying on or hanging from the ground (roots)
function taper(G, cam, pts, w0, w1, tone) {
  const P = pts.map(cam.proj);
  if (G.offPanel(cam, P)) return '';
  const k = cam.scale(pts[0]), L = [], R = [];
  if (w0 * k < 0.9) return '';
  P.forEach((p, i) => {
    const a = P[Math.max(0, i - 1)], b = P[Math.min(P.length - 1, i + 1)], l = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1;
    const w = Math.max(0.6, (w0 + (w1 - w0) * i / (P.length - 1)) * k) / 2, nx = -(b[1] - a[1]) / l * w, ny = (b[0] - a[0]) / l * w;
    L.push([p[0] + nx, p[1] + ny]); R.push([p[0] - nx, p[1] - ny]);
  });
  const e = P[P.length - 1], er = Math.max(0.5, w1 * k * 0.5);
  return `<path d="${G.path([...L, ...R.reverse()])}" fill="${tone}"/><circle cx="${e[0].toFixed(1)}" cy="${e[1].toFixed(1)}" r="${er.toFixed(1)}" fill="${ROOTEND}"/>`;
}
// ---------- a trunk lying down: a six-sided log from A to B, lit by its facing, with cut or snapped ends ----------
function log(G, ax, az, bx, bz, r0, r1, o = {}) {
  const dx = bx - ax, dz = bz - az, len = Math.hypot(dx, dz) || 1, ux = dx / len, uz = dz / len, nx = -uz, nz = ux;
  const ring = (t, r, k = 1) => Array.from({ length: 6 }, (_, i) => {
    const th = i / 6 * Math.PI * 2, y0 = (o.y0 || 0) * (1 - t);
    return [ax + dx * t + nx * Math.cos(th) * r * k, y0 + r0 * 0.85 + Math.sin(th) * r * k, az + dz * t + nz * Math.cos(th) * r * k];
  });
  return { x: (ax + bx) / 2, y: 0, z: (az + bz) / 2 + (o.zBias || 0), draw: (cam) => {
    const A = ring(0, r0), B = ring(1, r1);
    const all = [...A, ...B].map(cam.proj);
    if (G.offPanel(cam, all)) return '';
    const bark = o.bark || BARK, px = r0 * 2 * cam.scale([ax, 0, az]), w = px > 22 ? 1.4 : px > 8 ? 0.8 : 0, ed = G.throat(bark);
    const stroke = w ? ` stroke="${ed}" stroke-width="${w}" stroke-linejoin="round"` : '';
    let s = G.poly(cam, [[ax + nx * r0, 0, az + nz * r0], [bx + nx * r1 + 16, 0, bz + nz * r1], [bx - nx * r1 + 16, 0, bz - nz * r1], [ax - nx * r0 + 16, 0, az - nz * r0]], '#3a2c20');
    const faces = [];
    for (let i = 0; i < 6; i++) {
      const j = (i + 1) % 6, th = (i + 0.5) / 6 * Math.PI * 2, n = [nx * Math.cos(th), Math.sin(th), nz * Math.cos(th)], f = [A[i], A[j], B[j], B[i]];
      if (G.dot(n, [cam.C[0] - f[0][0], cam.C[1] - f[0][1], cam.C[2] - f[0][2]]) <= 0) continue;
      faces.push({ f, d: f.reduce((v, p) => v + cam.depth(p), 0), tone: o.moss && Math.sin(th) > 0.7 ? o.moss : G.faceTone(bark, n) });
    }
    faces.sort((a, b) => b.d - a.d);
    s += faces.map((q) => `<path d="${G.path(q.f.map(cam.proj))}" fill="${q.tone}"${stroke}/>`).join('');
    for (const [pts, t, sg, r] of [[A, 0, -1, r0], [B, 1, 1, r1]]) {
      const c = [ax + dx * t, pts[0][1], az + dz * t];
      if (G.dot([ux * sg, 0, uz * sg], [cam.C[0] - c[0], cam.C[1] - c[1], cam.C[2] - c[2]]) <= 0) continue;
      s += `<path d="${G.path(pts.map(cam.proj))}" fill="${o.endTone || WOOD}"${stroke}/><path d="${G.path(ring(t, r, 0.5).map(cam.proj))}" fill="${ROOT}"/>`;
    }
    if (o.snapped) {   // splinters standing out of the broken end
      for (let i = 0; i < 4; i++) {
        const p = B[(i + 1) % 6], q = B[(i + 2) % 6], l = 16 + (i % 3) * 11;
        s += `<path d="${G.path([p, [(p[0] + q[0]) / 2 + ux * l, (p[1] + q[1]) / 2 + 3, (p[2] + q[2]) / 2 + uz * l], q].map(cam.proj))}" fill="${i % 2 ? ROOTEND : WOOD}"${stroke}/>`;
      }
    }
    return s;
  } };
}
// the torn-up root plate at the foot of a felled tree
function plate(G, x, z, a, r, seed) {
  return { x, y: 0, z: z + 1, draw: (cam) => {
    const k = G.rng(seed), nx = -Math.sin(a), nz = Math.cos(a);
    const rim = Array.from({ length: 11 }, (_, i) => { const th = i / 11 * Math.PI * 2, q = r * (0.75 + k() * 0.5); return [x + nx * Math.cos(th) * q, Math.max(0, r * 0.75 + Math.sin(th) * q), z + nz * Math.cos(th) * q]; });
    if (G.offPanel(cam, rim.map(cam.proj))) return '';
    let s = `<path d="${G.path(rim.map(cam.proj))}" fill="${DARK}" stroke="${G.throat(DARK)}" stroke-width="1"/>`;
    for (const i of [1, 2, 5, 9]) {   // a few torn roots, uneven and crooked
      const p = rim[i], e = 1.2 + k() * 0.55, bend = (k() - 0.5) * r * 0.9;
      const mid_ = [p[0] + nx * bend, p[1] + bend * 0.3, p[2] + nz * bend];
      const out = [x + (p[0] - x) * e - Math.cos(a) * 7, Math.max(0, r * 0.75 + (p[1] - r * 0.75) * e), z + (p[2] - z) * e - Math.sin(a) * 7];
      s += taper(G, cam, [[x, r * 0.75, z], mid_, out], 8.5, 1.6, ROOT);
    }
    return s;
  } };
}
// a broken crown lying at the far end of a felled tree: forked boughs with ragged bunches of leaves
function crown(G, x, z, a, r, seed) {
  return { x, y: 0, z, draw: (cam) => {
    let s = '';
    const k = G.rng(seed), at = (d, e, y) => [x + Math.cos(a) * d - Math.sin(a) * e, y, z + Math.sin(a) * d + Math.cos(a) * e];
    const boughs = [[0.9, -0.55], [1.15, 0.05], [0.8, 0.6], [0.35, -0.45], [0.4, 0.5]];
    for (const [d, e] of boughs) s += taper(G, cam, [at(-r * 0.4, 0, 14), at(d * r * 0.3, e * r * 0.4, 12), at(d * r, e * r, 7)], 11, 3, DOWN);
    for (const [i, [d, e]] of boughs.entries()) {
      for (let j = 0; j < 2; j++) {
        const c = at(d * r * (1 - j * 0.3), e * r * (1 - j * 0.3) + (k() - 0.5) * r * 0.2, 10 + j * 6), rr = r * (0.2 + k() * 0.12);
        const pts = Array.from({ length: 14 }, (_, q) => { const th = q / 14 * Math.PI * 2, m = q % 2 ? 0.5 : 0.85 + k() * 0.4; return [c[0] + Math.cos(th) * rr * m, c[1], c[2] + Math.sin(th) * rr * m * 0.75]; });
        s += G.poly(cam, pts, ['#2c5432', '#3a6a3a', '#4a823e'][(i + j) % 3]);
      }
    }
    return s;
  } };
}
const stump = (G, x, z, r, seed) => ({ x, y: 0, z, draw: (cam) => {
  const k = G.rng(seed), n = 9;
  const base = Array.from({ length: n }, (_, i) => { const a = i / n * Math.PI * 2; return [x + Math.cos(a) * r * 1.35, 0, z + Math.sin(a) * r * 1.1]; });
  const tall = Math.floor(k() * n);
  const top = base.map((p, i) => [x + (p[0] - x) * 0.72, r * (i === tall ? 1.7 : 0.75 + 0.2 * k()), z + (p[2] - z) * 0.72]);
  if (G.offPanel(cam, [...base, ...top].map(cam.proj))) return '';
  let s = '';
  const faces = base.map((p, i) => { const j = (i + 1) % n, a = (i + 0.5) / n * Math.PI * 2; return { f: [p, base[j], top[j], top[i]], nm: [Math.cos(a), 0.3, Math.sin(a)], d: cam.depth(p) + cam.depth(base[j]) }; });
  faces.sort((a, b) => b.d - a.d);
  for (const f of faces) s += `<path d="${G.path(f.f.map(cam.proj))}" fill="${G.faceTone(BARK, f.nm)}" stroke="${G.throat(BARK)}" stroke-width="0.8" stroke-linejoin="round"/>`;
  return s + `<path d="${G.path(top.map(cam.proj))}" fill="${WOOD}" stroke="${G.throat(BARK)}" stroke-width="0.8" stroke-linejoin="round"/>`;
} });
// ---------- a standing tree: quiet, flat, no keyline; distance takes it toward the sky in two flat steps ----------
function tree(G, x, z, h, w, fir, lean, seed) {
  return G.cover(x, z, (sx, sy, s) => {
    const H = h * s, W = w * s;
    if (H < 5 || sx < -H * 0.6 || sx > 1800 + H * 0.6 || sy < -4) return '';
    const t = z > 2200 ? 0.34 : z > 900 ? 0.18 : 0.06, fade = (c) => G.mix(c, HAZE, t);
    const trunk = fade('#5a5040'), side = fade('#453f34'), lit = fade('#6c6048');
    const dx = lean * H, H2 = H * Math.sqrt(Math.max(0.3, 1 - lean * lean));
    const at = (u, off) => `${(sx + dx * u + off).toFixed(1)} ${(sy - H2 * u).toFixed(1)}`;
    let out = `<path d="M ${at(0, -W * 0.95)} L ${at(0.07, -W * 0.5)} L ${at(1, -W * 0.28)} L ${at(1, W * 0.28)} L ${at(0.07, W * 0.5)} L ${at(0, W * 0.95)} Z" fill="${trunk}"/>`
      + `<path d="M ${at(0.04, W * 0.12)} L ${at(1, W * 0.04)} L ${at(1, W * 0.28)} L ${at(0.07, W * 0.5)} Z" fill="${side}"/>`;
    if (W > 5) out += `<path d="M ${at(0.06, -W * 0.5)} L ${at(0.9, -W * 0.3)} L ${at(0.9, -W * 0.12)} L ${at(0.06, -W * 0.22)} Z" fill="${lit}"/>`;
    const r = G.rng(seed);
    if (fir) {
      for (let i = 0; i < 3; i++) {
        const u = 0.42 + i * 0.22, wd = H * (0.27 - i * 0.06);
        out += `<path d="M ${at(u, -wd)} L ${at(u + 0.34, 0)} L ${at(u, wd)} L ${at(u + 0.05, wd * 0.3)} L ${at(u - 0.02, 0)} L ${at(u + 0.05, -wd * 0.3)} Z" fill="${fade(['#2b4c33', '#33573a', '#3d6440'][i])}"/>`;
      }
    } else {
      for (let i = 0; i < 3; i++) {
        const u = [0.9, 1.0, 1.12][i], cx = sx + dx * u + [-0.13, 0.14, -0.01][i] * H, cy = sy - H2 * u, rr = H * (0.2 - i * 0.015);
        const pts = Array.from({ length: 9 }, (_, j) => { const a = j / 9 * Math.PI * 2, k = 0.8 + r() * 0.4; return [cx + Math.cos(a) * rr * k, cy + Math.sin(a) * rr * k * 0.78]; });
        out += `<path d="${G.path(pts)}" fill="${fade(['#2f5836', '#3a683c', '#477842'][i])}"/>`;
      }
    }
    return out;
  });
}
function fern(G, x, z, h, seed) {
  return G.cover(x, z, (sx, sy, s) => {
    const px = h * s;
    if (px < 4.5 || sx < -px * 2 || sx > 1800 + px * 2 || sy < -px) return '';
    const r = G.rng(seed), d = ['', ''];
    for (let i = 0; i < 7; i++) {
      const side = (i - 3) / 3, ex = sx + side * px * (1.1 + r() * 0.3), ey = sy - px * (0.75 - Math.abs(side) * 0.55) - r() * px * 0.15;
      const mx = sx + side * px * 0.5, my = sy - px * (1.15 - Math.abs(side) * 0.3);
      d[i % 2] += `M ${sx.toFixed(1)} ${sy.toFixed(1)} Q ${mx.toFixed(1)} ${(my - px * 0.13).toFixed(1)} ${ex.toFixed(1)} ${ey.toFixed(1)} Q ${mx.toFixed(1)} ${(my + px * 0.2).toFixed(1)} ${sx.toFixed(1)} ${sy.toFixed(1)} Z `;
    }
    return `<path d="${d[0]}" fill="#3d7236"/><path d="${d[1]}" fill="#5a9242"/>`;
  });
}
// a torn outline: long ragged tongues of bare soil reaching out where litter was ripped away
function torn(G, x, z, r, seed, n, k0, k1) {
  const h = G.rng(seed);
  return Array.from({ length: n * 2 }, (_, i) => {
    const a = (i + (h() - 0.5) * 0.7) / (n * 2) * Math.PI * 2, k = i % 2 ? k0 * (0.9 + h() * 0.2) : k1 * (0.82 + h() * 0.36);
    return [x + Math.cos(a) * r * k, 0, z + Math.sin(a) * r * k * 0.92];
  });
}
const inHole = (world, x, z, k) => world.craters.some((c) => Math.hypot(x - c.x, (z - c.z) / 0.92) < c.r * k);

export default {
  title: 'Forest floor',
  line: 'Leaf litter, ferns, roots and logs over dark loam. Litter from materials.json; greens and loam from the forest row of biomes.json.',
  breaks: 'It tears. Litter is thrown back off the dark soil, roots snap and hang in the wall, and trees go down like spokes.',
  states: { healthy: 'litter, ferns, logs, trunks', scuffed: 'litter ploughed to dark soil', broken: 'torn soil, roots showing', wrecked: 'trunks down, pointing away' },
  sky: { top: '#2f7cc4', horizon: HAZE },
  surface: { base: LITTER, cellW: 100, jitter: 0.38, patches: [['#86683e', 0.18], ['#6c5232', 0.18], ['#6f6334', 0.08]] },
  scuffTone: LOAM,
  // browns close in hue, told apart by light and dark, uneven; the ochre seam is the one strong colour
  layers: [
    { to: 10, label: 'leaf litter', tones: [LITTER] },
    { to: 30, label: 'humus', tones: [DARK] },
    { to: 52, label: 'loam', tones: [LOAM] },
    { to: 70, label: 'ochre clay', key: true, tones: [CLAY] },
    { to: 82, label: 'stony loam', tones: ['#6e5c47'] },
    { to: 134, label: 'dark loam', tones: ['#45352a'] },
    { to: 148, label: 'gravel', tones: ['#766c5c'] },
    { to: 9999, label: 'shale', tones: ['#57514a'] },
  ],
  crack: { src: LOAM, style: 'none' },
  piece: { style: 'clod', top: SOIL, side: LOAM, style2: 'flap', top2: '#8a6c40', side2: LOAM },
  testTones: [SOIL, DARK, CLAY],
  // a torn, many-toothed hole: the root mat holds a near-straight lip, the soil under it falls away
  crater: { radius: 1, depth: 1, steep: 1, cracks: 0, sides: 21, rough: 0.34, rim: 1,
    profile: [[1, 0], [0.95, 0.15], [0.81, 0.25], [0.76, 0.42], [0.6, 0.5], [0.52, 0.72], [0.38, 0.92], [0.24, 1], [0, 1]],
    shallow: { profile: [[1, 0], [0.93, 0.42], [0.72, 0.62], [0.45, 0.92], [0.24, 1], [0, 1]] } },
  rim: { style: 'collar', tone: SOIL, tones: [SOIL, '#4f3a29', '#664c33'], top: '#8a6c40', side: LOAM, width: 1.34, gaps: 0.55, max: 0.62 },
  closeView: { span: 540, deg: 31, at: [-60, -40, 0], dist: 740, cy: 0.5 },
  firstLine: 'The forest floor tears: ragged holes in thrown loam, roots hanging in the wall, trunks down like spokes. The ochre clay seam sits at one height in both.',
  cutNote: 'One ochre clay seam, 52 to 70 units down, level under the loam, so both holes show it. Roots hang from the torn lip.',

  paint(G, cam, K, { x0, x1, state, world }) {
    let s = '';
    for (let i = 0; i < 46; i++) {   // moss
      const x = -1300 + G.hash(i, 1, 71) * 2600, z = -500 + G.hash(i, 2, 71) * 1600, r = 24 + G.hash(i, 3, 71) * 60;
      s += G.patch(cam, G.blotch(x, z, r, r * 0.55, 800 + i, 15, 0.7), i % 3 ? '#5c6e36' : '#526432');
    }
    // the fallen leaves, fixed to the planet; far views use only the near ground
    if (x1 < 5000) {
      const list = [], cell = 74;
      for (let i = -12; i < 12; i++) for (let j = -7; j < 12; j++) {
        const x = (i + G.hash(i, j, 21)) * cell, z = (j + G.hash(i, j, 22)) * cell;
        list.push([x, z, G.hash(i, j, 23) * 6.3, 9 + G.hash(i, j, 24) * 9, Math.floor(G.hash(i, j, 25) * 4)]);
      }
      s += leaves(G, cam, list);
    }
    // old fallen logs, healthy ground's own; the blow splinters the ones it reaches
    const old = [[-430, 235, -205, 285, 17], [250, 250, 445, 190, 20], [-640, -10, -500, 95, 14], [520, -120, 640, 10, 13], [-120, 480, 140, 455, 16], [-800, 420, -600, 380, 15]];
    for (const [ax, az, bx, bz, r] of old) {
      const hit = world.craters.some((c) => [0, 0.25, 0.5, 0.75, 1].some((t) => Math.hypot(ax + (bx - ax) * t - c.x, az + (bz - az) * t - c.z) < c.r * 1.45));
      if (!hit && !(state === 'wrecked' && Math.hypot((ax + bx) / 2 - 40, (az + bz) / 2 - 10) < 560)) world.pieces.push(log(G, ax, az, bx, bz, r, r * 0.85, { moss: '#5e7a36' }));
    }
    return s;
  },

  ground(G, cam, K, { world, state }) {
    let s = '';
    if (state === 'scuffed') {
      for (const [i, [x, z, len]] of [[-10, -30, 200], [24, 8, 230], [0, 44, 160]].entries()) {
        s += G.patch(cam, [[x, 0, z], [x + len * 0.3, 0, z - 10], [x + len * 0.55, 0, z - 6], [x + len * 0.8, 0, z - 15], [x + len, 0, z - 4], [x + len * 0.9, 0, z + 12], [x + len * 0.6, 0, z + 9], [x + len * 0.35, 0, z + 13]], DARK);
        const list = [];
        for (let k = 0; k < 34; k++) list.push([x + len * (0.82 + G.hash(k, i, 2) * 0.36), z + (G.hash(k, i, 3) - 0.5) * 46, G.hash(k, i, 4) * 6, 12 + G.hash(k, i, 5) * 8, k % 3 ? 0 : 1]);
        s += leaves(G, cam, list);
      }
      return s + taper(G, cam, [[30, 0, -52], [70, 0, -40], [104, 0, -46]], 8, 3, ROOT) + taper(G, cam, [[120, 0, 62], [150, 0, 50], [196, 0, 56]], 7, 3, ROOT);
    }
    for (const [n, c] of world.craters.entries()) {
      s += G.patch(cam, torn(G, c.x, c.z, c.r, 80 + n, 12, 1.36, 1.86), SOIL) + G.patch(cam, torn(G, c.x, c.z, c.r, 90 + n, 9, 1.24, 1.56), DARK);
      // the litter that was there, flung outward in rays
      const list = [], rays = Math.round(c.r / 8);
      for (let i = 0; i < rays; i++) {
        const a = (i + G.hash(i, n, 31) * 0.6) / rays * Math.PI * 2;
        for (let k = 0; k < 6; k++) {
          const d = c.r * (1.56 + k * 0.13 + G.hash(i, k, 32) * 0.1), x = c.x + Math.cos(a) * d, z = c.z + Math.sin(a) * d * 0.92;
          if (!inHole(world, x, z, 1.3)) list.push([x + (G.hash(k, i, 33) - 0.5) * 16, z + (G.hash(k, i, 34) - 0.5) * 16, a, 22 - k * 2, (i + k) % 2]);
        }
      }
      s += leaves(G, cam, list);
    }
    return s;
  },

  after(G, cam, K, { world, state }) {
    let s = '';
    for (const [n, c] of world.craters.entries()) {
      const N = c.sides, pro = G.profileOf(c), h = G.rimHeight(c);
      const uAt = (d) => { for (let i = 1; i < pro.length; i++) if (pro[i][1] >= d) return pro[i - 1][0] + (pro[i][0] - pro[i - 1][0]) * (d - pro[i - 1][1]) / (pro[i][1] - pro[i - 1][1] || 1); return 0.24; };
      const P = (a, rr, y) => [c.x + Math.cos(a) * rr, y, c.z + Math.sin(a) * rr * (c.oval || 0.92)];
      // roots out of the torn wall: a few short crooked clumps under the lip, each broken off pale
      for (let i = 0; i < N; i++) {
        const cr = G.crest(c, i), nx = G.crest(c, i + 1);
        if (Math.sin(cr.a) < 0.05 || G.hash(i, c.seed, 41) > 0.55) continue;
        if (world.craters.some((o) => o !== c && o.r > c.r && Math.hypot(P(cr.a, cr.rr, 0)[0] - o.x, (P(cr.a, cr.rr, 0)[2] - o.z) / 0.92) < o.r)) continue;
        const n_ = 1 + Math.floor(G.hash(i, c.seed, 45) * 3);
        for (let j = 0; j < n_; j++) {
          const t = 0.18 + j * 0.2, a = cr.a + (nx.a - cr.a) * t, rr = cr.rr + (nx.rr - cr.rr) * t;
          const len = 16 + G.hash(i, j, 42) * (j === 0 ? 46 : 26), kink = (G.hash(i, j, 43) - 0.5) * 0.2;
          const q = (d, out, turn) => P(a + turn * 0.55, rr * uAt(d) - out, -d);
          s += taper(G, cam, [q(2, 0, 0), q(6 + len * 0.3, 11, kink * 0.8), q(8 + len * 0.6, 9, -kink * 0.3), q(8 + len, 12, kink * 0.5)], j ? 4.6 : 7, 1.8, j % 2 ? ROOT : '#72553a');
        }
      }
      // snapped surface roots lying out over the thrown loam
      const k = Math.round(c.r / 30);
      for (let i = 0; i < k; i++) {
        const a = (i + G.hash(i, n, 51) * 0.7) / k * Math.PI * 2, bend = (G.hash(i, n, 52) - 0.5) * 0.34, far = 1.44 + G.hash(i, n, 53) * 0.34;
        if (world.craters.some((o) => o !== c && Math.hypot(P(a, c.r * 1.2, 0)[0] - o.x, (P(a, c.r * 1.2, 0)[2] - o.z) / 0.92) < o.r * 1.1)) continue;
        const y = (m) => Math.max(0, h * Math.min(1, (1.34 - m) / 0.3));
        s += taper(G, cam, [[1.1, 0], [1.2, bend * 0.7], [1.3, bend * 0.1], [far, bend]].map(([m, b]) => P(a + b, c.r * m, y(m) + 1)), 9, 3, ROOT);
      }
    }
    return s;
  },

  cover(G, K, { x0, x1, state }) {
    const list = [], far = x1 > 5000;
    const craters = state === 'broken' ? [[0, 0, 190]] : [];
    const clearOf = (x, z) => craters.every(([cx, cz, r]) => Math.hypot(x - cx, z - cz) > r);
    // trees lean away from a blow, hardest close in (craters.json "litter": treesLean)
    const lean = (x, z) => {
      if (state !== 'wrecked' && state !== 'broken') return 0;
      const bx = state === 'wrecked' ? 40 : 0, d = Math.hypot(x - bx, z) || 1, k = Math.max(0, 1 - (d - 300) / 900);
      return (x - bx) / d * k * (state === 'wrecked' ? 0.55 : 0.22);
    };
    // the wood: one tree at most per square of planet, the fight's own ground left open
    const cell = far ? 390 : 310;
    for (let j = Math.floor(-2200 / cell); j * cell < (far ? 7000 : 3300); j++) {
      for (let i = Math.floor((far ? -4600 : -2300) / cell); i * cell < (far ? 4600 : 2300); i++) {
        const x = (i + 0.15 + G.hash(i, j, 61) * 0.7) * cell, z = (j + 0.15 + G.hash(i, j, 62) * 0.7) * cell;
        if (G.hash(i, j, 63) > 0.66 || !(z > 500 || Math.abs(x - 40) > 850 || z < -760) || (!far && z < -460)) continue;
        const fir = G.hash(i, j, 64) < 0.42, h = 200 + G.hash(i, j, 65) * 150;
        list.push(tree(G, x, z, h, 22 + G.hash(i, j, 66) * 14, fir, lean(x, z), 100 + i * 37 + j));
      }
    }
    // a few trunks close by: these are the ones the big blow takes
    for (const [i, [x, z, h, w, fir]] of [[-450, 290, 300, 34, false], [330, 330, 330, 38, false], [470, 170, 260, 26, true], [-370, 400, 270, 28, true], [130, 430, 290, 30, false], [-150, 390, 250, 24, false]].entries()) {
      if (clearOf(x, z)) list.push(tree(G, x, z, h, w, fir, lean(x, z), 40 + i));
    }
    const r = G.rng(29);
    const free = (x, z) => !(x > -345 && x < -195 && z < 10 && z > -200) && !(x > 120 && x < 235 && z < -90 && z > -260) && !(state === 'scuffed' && x > -40 && x < 300 && z > -75 && z < 85) && clearOf(x, z);
    for (let g = 0; g < 52; g++) {
      const cx = -1300 + r() * 2600, cz = -430 + r() * 1500;
      for (let i = 0; i < 3; i++) { const x = cx + (r() - 0.5) * 90, z = cz + (r() - 0.5) * 60; if (free(x, z) && x > x0 && x < x1) list.push(fern(G, x, z, 15 + r() * 17, g * 5 + i)); }
    }
    for (let i = 0; i < 9; i++) { const x = -900 + r() * 1800, z = -300 + r() * 900; if (free(x, z)) list.push(stump(G, x, z, 13 + r() * 9, 200 + i)); }
    for (let i = 0; i < 9; i++) { const x = -900 + r() * 1800, z = -350 + r() * 1100; if (free(x, z)) list.push(G.piece({ x, z, size: 12 + r() * 16, seed: 300 + i, style: 'block', top: '#848072', side: '#6e6a5e' })); }
    return list;
  },

  back(G, cam, K, { state, world }) {
    // the felled trunks go into the sorted list here, so they lie over the wood behind and under the fighters in front
    if (state === 'broken') {
      world.pieces.push(log(G, 196, 40, 372, 96, 14, 11, { snapped: true }), stump(G, 166, 30, 16, 3), log(G, -130, 190, -268, 300, 13, 10, { snapped: true }));
    }
    if (state !== 'wrecked') return '';
    const main = world.craters[1], old = world.craters[0];
    const spoke = (cx, cz, deg, d0, len, r, i, y0 = 0) => {
      const a = deg * Math.PI / 180, ux = Math.cos(a), uz = Math.sin(a) * 0.92;
      const ax = cx + ux * d0, az = cz + uz * d0, bx = cx + ux * (d0 + len), bz = cz + uz * (d0 + len), ang = Math.atan2(bz - az, bx - ax);
      world.pieces.push(log(G, ax, az, bx, bz, r, r * 0.62, { y0, bark: DOWN }), plate(G, ax - ux * 4, az - uz * 4, ang, r * 1.4, 500 + i), crown(G, bx + ux * 30, bz + uz * 30, ang, r * 4.6, 600 + i));
    };
    for (const [i, [deg, d0, len, r]] of [[8, 300, 300, 24], [40, 310, 270, 22], [72, 275, 260, 21], [106, 270, 290, 23], [134, 300, 240, 19], [252, 330, 240, 21], [281, 345, 260, 22], [342, 290, 320, 25]].entries()) spoke(main.x, main.z, deg, d0, len, r, i, 10);
    for (const [i, [deg, d0, len, r]] of [[152, 158, 230, 18], [205, 165, 215, 17]].entries()) spoke(old.x, old.z, deg, d0, len, r, 20 + i, 6);
    // stumps and splinters where the near trees stood
    for (const [i, [x, z]] of [[-430, 300], [340, 320], [465, 185], [-190, 385], [120, 405]].entries()) world.pieces.push(stump(G, x, z, 17 + (i % 3) * 4, 700 + i));
    return '';
  },

  cut(G, K, { X, Y, craters }) {
    let s = '';
    const path = (pts) => G.path(pts.map(([u, d]) => [X(u), Y(d)]));
    const [a, b] = craters;
    // the litter skin on the old surface, torn back at each hole
    for (const [u0, u1] of [[-10, a.cx - a.r * 1.34], [a.cx + a.r * 1.34, b.cx - b.r * 1.34], [b.cx + b.r * 1.34, 900]]) {
      if (u1 <= u0) continue;
      s += `<path d="${path([[u0, 0], [u0 + 6, -6], [(u0 + u1) / 2, -4], [u1 - 8, -7], [u1, 0], [u1, 6], [u0, 6]])}" fill="${LITTER}"/>`;
    }
    const line = (pts, w, tone = ROOT) => `<path d="M ${pts.map(([u, d]) => `${X(u).toFixed(1)} ${Y(d).toFixed(1)}`).join(' L ')}" fill="none" stroke="${tone}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
    for (const c of craters) {
      const pro = G.profileOf(c);
      const uAt = (d) => { for (let i = 1; i < pro.length; i++) if (pro[i][1] >= d) return pro[i - 1][0] + (pro[i][0] - pro[i - 1][0]) * (d - pro[i - 1][1]) / (pro[i][1] - pro[i - 1][1] || 1); return 0.24; };
      for (const side of [-1, 1]) {
        const at = (d, inset) => [c.cx + side * (c.r * uAt(d) - inset), d];
        // roots hanging from the lip into the hole
        for (const [d0, len, inset, w] of [[5, 54, 14, 3.4], [22, 30, 9, 2.4]]) {
          const e = at(d0 + len, inset * 0.8);
          s += line([at(d0, 0), at(d0 + len * 0.3, inset), at(d0 + len * 0.65, inset * 1.15), e], w) + `<circle cx="${X(e[0])}" cy="${Y(e[1])}" r="${w * 0.65}" fill="${ROOTEND}"/>`;
        }
        // and running back into the soil
        for (const [d, run, w] of [[9, 56, 3], [36, 34, 2]]) {
          const u = c.cx + side * c.r * uAt(d);
          s += line([[u, d], [u + side * run * 0.3, d + 7], [u + side * run * 0.62, d + 3], [u + side * run, d + 12]], w);
        }
      }
    }
    // a young fir at the edge, and ferns
    s += `<path d="${path([[832, 0], [836, -30], [844, -30], [850, 0]])}" fill="#5a5040"/>`;
    for (const [i, [top, half_, base]] of [[-70, 30, -24], [-92, 24, -52], [-112, 17, -78]].entries()) s += `<path d="${path([[840 - half_, base], [840, top], [840 + half_, base], [840 + half_ * 0.3, base - 4], [840, base + 3], [840 - half_ * 0.3, base - 4]])}" fill="${['#2b4c33', '#33573a', '#3d6440'][i]}"/>`;
    const fernAt = (u, k) => { let d = ''; for (let i = 0; i < 5; i++) { const side = (i - 2) / 2, x = X(u), y = Y(0) - 3; d += `M ${x} ${y} Q ${x + side * 9 * k} ${y - 28 * k + Math.abs(side) * 6} ${x + side * 24 * k} ${y - 14 * k + Math.abs(side) * 10} Q ${x + side * 9 * k} ${y - 16 * k} ${x} ${y} Z `; } return `<path d="${d}" fill="#4a823a"/>`; };
    return s + fernAt(14, 1) + fernAt(b.cx + b.r * 1.34 + 34, 0.8) + fernAt(872, 0.9);
  },
  rules: [
    'No cracks in litter: it tears. Ragged dark soil in two flat tones, litter flung outward in rays.',
    'Torn, many-toothed hole; a collar of thrown loam and turned-over litter mats (craters.json "litter", rim 1.0).',
    'Roots hang in the far wall and lie snapped over the collar, pale at the broken end.',
    'Trees fall with their floor: trunks point away from the blow, root plate inward, crown outward; others lean.',
    'Pieces: dark clods and litter mats, three sizes. Standing trunks: no keyline, muted, behind the fight.',
    'Crater: 1.0 wide, 1.0 deep. The ochre clay seam lies level 52 to 70 units down under every hole.',
  ],
};
